
# --- Provider-specific request building and response parsing ---
# Conversation history (@messages) is kept internally in Anthropic content blocks format
# (role => user/assistant, content => string or [{type=>...}]). Gemini and OpenAI formats
# are converted on the wire, keeping the loop and run_tool provider-agnostic.

sub build_headers {
    if ($PROVIDER eq 'gemini') {
        return [ "x-goog-api-key: $API_KEY", "content-type: application/json" ];
    }
    if ($PROVIDER eq 'openai') {
        return [ "authorization: Bearer $API_KEY", "content-type: application/json" ];
    }
    return [
        "x-api-key: $API_KEY",
        "anthropic-version: $ANTHROPIC_VERSION",
        "content-type: application/json",
    ];
}

sub build_request {
    my ($messages, $tools, $system, $max_tokens) = @_;
    $system = get_effective_system_prompt() unless defined $system;
    $max_tokens = $MAX_TOKENS unless defined $max_tokens;
    return build_request_gemini($messages, $tools, $system, $max_tokens)   if $PROVIDER eq 'gemini';
    return build_request_openai($messages, $tools, $system, $max_tokens)   if $PROVIDER eq 'openai';
    return build_request_anthropic($messages, $tools, $system, $max_tokens);
}

sub _merge_consecutive_anthropic_messages {
    my ($messages) = @_;
    my @merged;
    for my $msg (@$messages) {
        if (@merged && $merged[-1]->{role} eq $msg->{role}) {
            my $prev = { %{ $merged[-1] } };
            $merged[-1] = $prev;
            if (!ref $prev->{content} && !ref $msg->{content}) {
                $prev->{content} = $prev->{content} . "\n\n" . $msg->{content};
            }
            elsif (ref $prev->{content} eq 'ARRAY' && !ref $msg->{content}) {
                $prev->{content} = [ @{ $prev->{content} }, { type => 'text', text => $msg->{content} } ];
            }
            elsif (!ref $prev->{content} && ref $msg->{content} eq 'ARRAY') {
                $prev->{content} = [ { type => 'text', text => $prev->{content} }, @{ $msg->{content} } ];
            }
            elsif (ref $prev->{content} eq 'ARRAY' && ref $msg->{content} eq 'ARRAY') {
                $prev->{content} = [ @{ $prev->{content} }, @{ $msg->{content} } ];
            }
        }
        else {
            push @merged, { %$msg };
        }
    }
    return \@merged;
}

sub build_request_anthropic {
    my ($messages, $tools, $system, $max_tokens) = @_;
    $max_tokens = $MAX_TOKENS unless defined $max_tokens;

    my @sanitized;
    for my $msg (@$messages) {
        if (!ref $msg->{content}) {
            push @sanitized, { %$msg };
            next;
        }
        my @filtered_blocks;
        for my $block (@{ $msg->{content} }) {
            if (ref $block eq 'HASH' && defined $block->{type} && $block->{type} eq 'thinking') {
                # Anthropic API requires a cryptographic signature for thinking blocks.
                # Omit unsigned thinking blocks (e.g. from Gemini or OpenAI).
                next unless defined $block->{signature} && $block->{signature} ne '';
            }
            push @filtered_blocks, $block;
        }
        push @sanitized, { %$msg, content => \@filtered_blocks };
    }

    my $merged = _merge_consecutive_anthropic_messages(\@sanitized);

    return {
        model      => $MODEL,
        max_tokens => $max_tokens,
        system     => $system,
        messages   => $merged,
        tools      => $tools,
    };
}

sub build_request_gemini {
    my ($messages, $tools, $system, $max_tokens) = @_;
    $max_tokens = $MAX_TOKENS unless defined $max_tokens;

    my @contents;
    for my $msg (@$messages) {
        my $role = $msg->{role} eq 'assistant' ? 'model' : 'user';
        my @parts;
        if (!ref $msg->{content}) {
            push @parts, { text => $msg->{content} };
        }
        else {
            for my $block (@{ $msg->{content} }) {
                if ($block->{type} eq 'text') {
                    my $part = { text => $block->{text} };
                    $part->{thoughtSignature} = $block->{thought_signature} if defined $block->{thought_signature};
                    push @parts, $part;
                }
                elsif ($block->{type} eq 'tool_use') {
                    my $part = { functionCall => { name => $block->{name}, args => $block->{input} } };
                    # Gemini 3.x returns a 400 error unless the same thoughtSignature
                    # received with functionCall is reattached when sending it back
                    # (it worked without it up to Gemini 2.5, but became mandatory in 3.x).
                    $part->{thoughtSignature} = $block->{thought_signature} if defined $block->{thought_signature};
                    push @parts, $part;
                }
                elsif ($block->{type} eq 'tool_result') {
                    # Gemini correlates tool results by name rather than tool_use_id
                    push @parts, {
                        functionResponse => {
                            name     => $block->{name},
                            response => { output => $block->{content} },
                        },
                    };
                }
            }
        }
        if (@contents && $contents[-1]->{role} eq $role) {
            $contents[-1] = {
                role  => $role,
                parts => [ @{ $contents[-1]->{parts} }, @parts ],
            };
        }
        else {
            push @contents, { role => $role, parts => \@parts };
        }
    }

# Sanitizes OpenAPI/JSON Schema for Google Gemini FunctionDeclaration parameters.
# Gemini uses a strict protobuf-mapped schema subset that rejects unknown fields
# (such as 'additionalProperties', '$schema', 'title') and does not support 'anyOf'/'oneOf'.
sub _clean_gemini_schema {
    my ($schema) = @_;
    return { type => 'object', properties => {} } unless defined $schema && ref($schema) eq 'HASH';

    my %cleaned;

    # Handle anyOf / oneOf: extract primary variant and nullable status
    for my $union_key (qw(anyOf oneOf)) {
        if (exists $schema->{$union_key} && ref($schema->{$union_key}) eq 'ARRAY') {
            my $primary;
            for my $variant (@{ $schema->{$union_key} }) {
                if (ref($variant) eq 'HASH') {
                    if (defined $variant->{type} && $variant->{type} eq 'null') {
                        $cleaned{nullable} = \1;
                    } elsif (!defined $primary) {
                        $primary = $variant;
                    }
                }
            }
            $primary ||= $schema->{$union_key}[0];
            if (ref($primary) eq 'HASH') {
                my $clean_primary = _clean_gemini_schema($primary);
                for my $k (keys %$clean_primary) {
                    $cleaned{$k} = $clean_primary->{$k} unless exists $cleaned{$k};
                }
            }
        }
    }

    # Core allowed Gemini fields
    for my $k (qw(type format description nullable enum maxItems minItems required)) {
        if (exists $schema->{$k} && defined $schema->{$k}) {
            $cleaned{$k} = $schema->{$k};
        }
    }

    # Unwrap JSON Schema array `type` (e.g. ["string", "null"]):
    # Gemini's protobuf Schema.type is a scalar enum, not a repeated field.
    if (exists $cleaned{type} && ref($cleaned{type}) eq 'ARRAY') {
        my $primary_type;
        for my $t (@{ $cleaned{type} }) {
            next unless defined $t && !ref($t);
            if ($t eq 'null') {
                $cleaned{nullable} = \1;
            }
            elsif (!defined $primary_type) {
                $primary_type = $t;
            }
        }
        if (defined $primary_type) {
            $cleaned{type} = $primary_type;
        }
        else {
            delete $cleaned{type};
        }
    }

    # Restore real JSON boolean for nullable if decoded as 0/1 by MiniJSON
    if (exists $cleaned{nullable} && !ref($cleaned{nullable}) && ($cleaned{nullable} eq '0' || $cleaned{nullable} eq '1')) {
        $cleaned{nullable} = $cleaned{nullable} ? \1 : \0;
    }

    # Default type to object if properties exist and type is missing
    if (!exists $cleaned{type} && exists $schema->{properties}) {
        $cleaned{type} = 'object';
    }

    # Recursively clean properties
    if (exists $schema->{properties} && ref($schema->{properties}) eq 'HASH') {
        my %props;
        for my $prop_name (sort keys %{ $schema->{properties} }) {
            my $prop_schema = $schema->{properties}{$prop_name};
            $props{$prop_name} = _clean_gemini_schema($prop_schema);
        }
        $cleaned{properties} = \%props;
    }

    # Recursively clean items (for arrays)
    if (exists $schema->{items} && ref($schema->{items}) eq 'HASH') {
        $cleaned{items} = _clean_gemini_schema($schema->{items});
    }

    # Ensure required is an ARRAY
    if (exists $cleaned{required} && ref($cleaned{required}) ne 'ARRAY') {
        delete $cleaned{required};
    }

    return \%cleaned;
}

    my @function_declarations = map {
        +{ name => $_->{name}, description => $_->{description}, parameters => _clean_gemini_schema($_->{input_schema}) }
    } @$tools;

    return {
        contents          => \@contents,
        systemInstruction => { parts => [ { text => $system } ] },
        tools             => [ { functionDeclarations => \@function_declarations } ],
        generationConfig  => {
            maxOutputTokens => $max_tokens,
            thinkingConfig  => _gemini_thinking_config(),
        },
    };
}

# In Gemini 3.x, omitting thinkingLevel defaults to "HIGH" (think as deeply as possible),
# which can take dozens of seconds before the first character appears even for simple questions
# (verified on hardware). For interactive use on this low-powered iBook, we default to LOW
# for speed, and allow GEMINI_THINKING=high (or CODE_GEMINI_THINKING / CLAUDE_GEMINI_THINKING)
# to restore original behavior.
# Gemini 2.5 uses thinkingBudget (0..24576, -1 for dynamic) rather than thinkingLevel,
# so we branch on the model name.
sub _gemini_thinking_config {
    my $thinking_val = env_lookup('GEMINI_THINKING', 'CODE_GEMINI_THINKING', 'CLAUDE_GEMINI_THINKING');
    my $want_high = lc($thinking_val || 'low') eq 'high';
    if (defined $MODEL && $MODEL =~ /^gemini-3/) {
        return { thinkingLevel => $want_high ? 'HIGH' : 'LOW' };
    }
    return { thinkingBudget => $want_high ? -1 : 0 };
}

# MiniJSON decodes JSON true/false to 1/0, so MCP schemas such as
# "additionalProperties": false would be re-encoded as 0. Strict OpenAI-compatible
# APIs (e.g. Z.ai GLM, error 1210) reject that, so restore real booleans for the
# JSON Schema keywords that must be boolean. Returns a copy; input is untouched.
my %SCHEMA_BOOL_KEYS = map { $_ => 1 } qw(additionalProperties unevaluatedProperties
    uniqueItems nullable readOnly writeOnly deprecated);
my %SCHEMA_RAW_KEYS  = map { $_ => 1 } qw(default enum const examples);
sub _schema_fix_booleans {
    my ($v) = @_;
    if (ref $v eq 'HASH') {
        my %out;
        for my $k (keys %$v) {
            my $x = $v->{$k};
            if ($SCHEMA_RAW_KEYS{$k}) { $out{$k} = $x; }
            elsif ($SCHEMA_BOOL_KEYS{$k} && defined $x && !ref $x && ($x eq '0' || $x eq '1')) {
                $out{$k} = $x ? \1 : \0;
            }
            else { $out{$k} = _schema_fix_booleans($x); }
        }
        return \%out;
    }
    if (ref $v eq 'ARRAY') { return [ map { _schema_fix_booleans($_) } @$v ]; }
    return $v;
}

# OpenAI compatible (chat/completions). Converts internal format (Anthropic content blocks)
# to OpenAI messages array. system is not a separate field but a leading role=system message.
# assistant tool_use becomes tool_calls[].function with arguments as a JSON string
# (OpenAI spec). tool_result becomes an independent role=tool message (linked by tool_call_id).
sub build_request_openai {
    my ($messages, $tools, $system, $max_tokens) = @_;
    $max_tokens = $MAX_TOKENS unless defined $max_tokens;

    my @out = ({ role => 'system', content => $system });
    for my $msg (@$messages) {
        if (!ref $msg->{content}) {
            push @out, { role => $msg->{role}, content => $msg->{content} };
            next;
        }
        if ($msg->{role} eq 'assistant') {
            my $text = '';
            my @tool_calls;
            for my $block (@{ $msg->{content} }) {
                if ($block->{type} eq 'text') {
                    $text .= $block->{text};
                }
                elsif ($block->{type} eq 'tool_use') {
                    push @tool_calls, {
                        id       => $block->{id},
                        type     => 'function',
                        function => {
                            name      => $block->{name},
                            arguments => MiniJSON::encode($block->{input} || {}),
                        },
                    };
                }
            }
            my $m = { role => 'assistant', content => $text };
            $m->{tool_calls} = \@tool_calls if @tool_calls;
            push @out, $m;
        }
        else {
            # User-side blocks = run_tool results (tool_result).
            # In OpenAI, each becomes an independent role=tool message.
            for my $block (@{ $msg->{content} }) {
                if ($block->{type} eq 'tool_result') {
                    push @out, {
                        role         => 'tool',
                        tool_call_id => $block->{tool_use_id},
                        content      => $block->{content},
                    };
                }
                elsif ($block->{type} eq 'text') {
                    push @out, { role => 'user', content => $block->{text} };
                }
            }
        }
    }

    my @tool_defs = map {
        +{ type => 'function', function => {
            name        => $_->{name},
            description => $_->{description},
            parameters  => _schema_fix_booleans($_->{input_schema}),
        } }
    } @$tools;

    my $req = {
        model      => $MODEL,
        messages   => \@out,
        max_tokens => $max_tokens,
    };
    $req->{tools} = \@tool_defs if @tool_defs;
    return $req;
}

sub _merge_consecutive_blocks {
    my (@blocks) = @_;
    my @merged;
    for my $b (@blocks) {
        if (@merged && ref($b) eq 'HASH' && ref($merged[-1]) eq 'HASH'
            && defined $b->{type} && defined $merged[-1]{type}
            && $b->{type} eq $merged[-1]{type}
            && ($b->{type} eq 'text' || $b->{type} eq 'thinking'))
        {
            $merged[-1]{text} = (defined $merged[-1]{text} ? $merged[-1]{text} : '')
                              . (defined $b->{text} ? $b->{text} : '');
            $merged[-1]{thought_signature} = $b->{thought_signature}
                if defined $b->{thought_signature} && !defined $merged[-1]{thought_signature};
        }
        else {
            push @merged, $b;
        }
    }
    return @merged;
}

sub parse_response {
    my ($resp) = @_;
    my @blocks;
    if ($PROVIDER eq 'gemini') {
        @blocks = parse_response_gemini($resp);
    }
    elsif ($PROVIDER eq 'openai') {
        @blocks = parse_response_openai($resp);
    }
    else {
        @blocks = parse_response_anthropic($resp);
    }
    return _merge_consecutive_blocks(@blocks);
}

sub _decode_openai_tool_args {
    my ($args) = @_;
    return {} if !defined $args || (!ref($args) && $args =~ /^\s*$/);
    return $args if ref($args) eq 'HASH';

    my $decoded = eval { MiniJSON::decode($args) };
    return $decoded if !$@ && ref($decoded) eq 'HASH';

    my $err = $@ ? "$@" : "Decoded arguments did not produce a JSON object";
    $err =~ s/\s+$//;
    return {
        _arg_parse_error => $err,
        _raw_arguments   => $args,
    };
}

sub parse_response_openai {
    my ($resp) = @_;
    if ($resp->{error}) {
        my $e = $resp->{error};
        die "API error: " . (ref $e ? MiniJSON::encode($e) : $e) . "\n";
    }
    my $msg = $resp->{choices} && $resp->{choices}[0] && $resp->{choices}[0]{message};
    die "API error: no choices in response: " . MiniJSON::encode($resp) . "\n" unless $msg;

    my @blocks;
    if (defined $msg->{reasoning_content} && $msg->{reasoning_content} ne '') {
        push @blocks, { type => 'thinking', text => $msg->{reasoning_content} };
    }
    elsif (defined $msg->{reasoning} && $msg->{reasoning} ne '') {
        push @blocks, { type => 'thinking', text => $msg->{reasoning} };
    }
    if (defined $msg->{content} && $msg->{content} ne '') {
        push @blocks, { type => 'text', text => $msg->{content} };
    }
    for my $tc (@{ $msg->{tool_calls} || [] }) {
        my $input = _decode_openai_tool_args($tc->{function}{arguments});
        push @blocks, {
            type  => 'tool_use',
            id    => $tc->{id} || ('call-' . scalar(@blocks)),
            name  => $tc->{function}{name},
            input => $input,
        };
    }
    return @blocks;
}

sub parse_response_anthropic {
    my ($resp) = @_;
    if ($resp->{type} && $resp->{type} eq 'error') {
        die "API error: " . MiniJSON::encode($resp) . "\n";
    }
    return @{ $resp->{content} || [] };
}

my $gemini_call_seq = 0;

sub parse_response_gemini {
    my ($resp) = @_;
    if ($resp->{error}) {
        die "API error: " . MiniJSON::encode($resp->{error}) . "\n";
    }
    my $candidate = $resp->{candidates} && $resp->{candidates}[0];
    my @blocks;
    for my $part (@{ ($candidate && $candidate->{content}{parts}) || [] }) {
        # When Gemini uses thinking, parts representing intermediate thought processes
        # are flagged with thought: true. We normalize them to thinking blocks
        # so live thinking visuals can report elapsed time without spewing raw drafts.
        if ($part->{thought}) {
            if (@blocks && $blocks[-1]{type} eq 'thinking') {
                $blocks[-1]{text} .= (defined $part->{text} ? $part->{text} : '');
                $blocks[-1]{thought_signature} = $part->{thoughtSignature}
                    if defined $part->{thoughtSignature} && !defined $blocks[-1]{thought_signature};
            }
            else {
                my $block = { type => 'thinking', text => (defined $part->{text} ? $part->{text} : '') };
                $block->{thought_signature} = $part->{thoughtSignature} if defined $part->{thoughtSignature};
                push @blocks, $block;
            }
            next;
        }
        if (defined $part->{text}) {
            if (@blocks && $blocks[-1]{type} eq 'text') {
                $blocks[-1]{text} .= $part->{text};
                $blocks[-1]{thought_signature} = $part->{thoughtSignature}
                    if defined $part->{thoughtSignature} && !defined $blocks[-1]{thought_signature};
            }
            else {
                my $block = { type => 'text', text => $part->{text} };
                $block->{thought_signature} = $part->{thoughtSignature} if defined $part->{thoughtSignature};
                push @blocks, $block;
            }
        }
        elsif ($part->{functionCall}) {
            $gemini_call_seq++;
            my $block = {
                type  => 'tool_use',
                # Gemini functionCall has no native id, so generate a substitute ID
                # to align with Anthropic format internal representation when sending tool_result
                id    => "gemini-call-$gemini_call_seq",
                name  => $part->{functionCall}{name},
                input => $part->{functionCall}{args} || {},
            };
            # Reattached as-is when returning functionCall in the next turn
            # (see corresponding elsif in build_request_gemini)
            $block->{thought_signature} = $part->{thoughtSignature} if defined $part->{thoughtSignature};
            push @blocks, $block;
        }
    }
    return @blocks;
}

sub has_thinking_block {
    my ($blocks) = @_;
    return 0 unless ref $blocks eq 'ARRAY';
    for my $b (@$blocks) {
        return 1 if ref $b eq 'HASH' && defined $b->{type} && $b->{type} eq 'thinking';
    }
    return 0;
}

sub is_response_truncated {
    my ($resp, $provider) = @_;
    return 0 unless defined $resp && ref($resp) eq 'HASH';
    $provider = $PROVIDER unless defined $provider;

    if (defined $provider && $provider eq 'gemini') {
        my $cand = (ref($resp->{candidates}) eq 'ARRAY' && $resp->{candidates}[0])
            ? $resp->{candidates}[0] : undef;
        return 1 if ref($cand) eq 'HASH'
            && defined $cand->{finishReason}
            && $cand->{finishReason} eq 'MAX_TOKENS';
        return 0;
    }
    if (defined $provider && $provider eq 'openai') {
        my $choice = (ref($resp->{choices}) eq 'ARRAY' && $resp->{choices}[0])
            ? $resp->{choices}[0] : undef;
        return 1 if ref($choice) eq 'HASH'
            && defined $choice->{finish_reason}
            && ($choice->{finish_reason} eq 'length' || $choice->{finish_reason} eq 'max_tokens');
        return 0;
    }
    return 1 if defined $resp->{stop_reason} && $resp->{stop_reason} eq 'max_tokens';
    return 0;
}

sub extract_api_usage_anthropic {
    my ($resp) = @_;
    my $usage = (defined $resp && ref($resp) eq 'HASH' && ref($resp->{usage}) eq 'HASH')
        ? $resp->{usage} : {};
    return {
        input_tokens       => int($usage->{input_tokens} || 0),
        output_tokens      => int($usage->{output_tokens} || 0),
        cache_read_tokens  => int($usage->{cache_read_input_tokens} || $usage->{cache_read_tokens} || 0),
        cache_write_tokens => int($usage->{cache_creation_input_tokens} || $usage->{cache_write_tokens} || 0),
    };
}

sub extract_api_usage_gemini {
    my ($resp) = @_;
    my $usage = {};
    if (defined $resp && ref($resp) eq 'HASH') {
        if (ref($resp->{usageMetadata}) eq 'HASH') {
            $usage = $resp->{usageMetadata};
        } elsif (ref($resp->{usage}) eq 'HASH') {
            $usage = $resp->{usage};
        }
    }
    return {
        input_tokens       => int($usage->{promptTokenCount} || $usage->{prompt_token_count} || $usage->{input_tokens} || 0),
        output_tokens      => int($usage->{candidatesTokenCount} || $usage->{candidates_token_count} || $usage->{output_tokens} || 0),
        cache_read_tokens  => int($usage->{cachedContentTokenCount} || $usage->{cached_content_token_count} || $usage->{cache_read_tokens} || 0),
        cache_write_tokens => 0,
    };
}

sub extract_api_usage_openai {
    my ($resp) = @_;
    my $usage = (defined $resp && ref($resp) eq 'HASH' && ref($resp->{usage}) eq 'HASH')
        ? $resp->{usage} : {};
    my $prompt_details = (ref($usage->{prompt_tokens_details}) eq 'HASH')
        ? $usage->{prompt_tokens_details} : {};
    my $cached = $prompt_details->{cached_tokens}
              || $usage->{cache_read_tokens}
              || 0;
    return {
        input_tokens       => int($usage->{prompt_tokens} || $usage->{input_tokens} || 0),
        output_tokens      => int($usage->{completion_tokens} || $usage->{output_tokens} || 0),
        cache_read_tokens  => int($cached),
        cache_write_tokens => int($usage->{cache_write_tokens} || 0),
    };
}

sub extract_api_usage {
    my ($resp, $provider) = @_;
    return {
        input_tokens       => 0,
        output_tokens      => 0,
        cache_read_tokens  => 0,
        cache_write_tokens => 0,
    } unless defined $resp && ref($resp) eq 'HASH';

    $provider = $PROVIDER unless defined $provider;

    if ($provider eq 'gemini') {
        return extract_api_usage_gemini($resp);
    }
    elsif ($provider eq 'openai') {
        return extract_api_usage_openai($resp);
    }
    return extract_api_usage_anthropic($resp);
}

# --- Provider model discovery & schema adapters ---
sub fetch_models {
    my ($provider) = @_;
    $provider = (defined $provider && $provider ne '') ? $provider : $PROVIDER;
    if (!defined $provider || $provider eq '') {
        return wantarray ? (undef, "No provider configured") : undef;
    }

    my ($models, $err);
    eval {
        if ($provider eq 'anthropic') {
            $models = _fetch_models_anthropic();
        }
        elsif ($provider eq 'gemini') {
            $models = _fetch_models_gemini();
        }
        elsif ($provider eq 'openai') {
            $models = _fetch_models_openai();
        }
        else {
            die "Unknown provider '$provider'\n";
        }
    };
    if ($@) {
        $err = $@;
        $err =~ s/ at \S+ line \d+.*//s;
        $err =~ s/^\s+|\s+$//g;
        return wantarray ? (undef, $err) : undef;
    }

    return wantarray ? ($models, undef) : $models;
}

sub _fetch_models_anthropic {
    my $key = ($PROVIDER && $PROVIDER eq 'anthropic' && defined $API_KEY && $API_KEY ne '')
        ? $API_KEY
        : $ENV{ANTHROPIC_API_KEY};
    die "ANTHROPIC_API_KEY is not set.\n" unless defined $key && $key ne '';

    my $url = 'https://api.anthropic.com/v1/models?limit=100';
    my $ver = (defined $ANTHROPIC_VERSION && $ANTHROPIC_VERSION ne '')
        ? $ANTHROPIC_VERSION
        : '2023-06-01';
    my $headers = [ "x-api-key: $key", "anthropic-version: $ver" ];

    my $resp = call_api($url, $headers, undef, 'GET');
    die "Invalid response: expected JSON object\n" unless ref $resp eq 'HASH';
    if ($resp->{error}) {
        my $e = $resp->{error};
        die "API error: " . (ref $e ? MiniJSON::encode($e) : $e) . "\n";
    }
    my $data = $resp->{data};
    die "Invalid response from Anthropic: missing data array\n" unless ref $data eq 'ARRAY';

    my @models;
    for my $item (@$data) {
        next unless ref $item eq 'HASH' && defined $item->{id};
        my $display = (defined $item->{display_name} && $item->{display_name} ne '')
            ? $item->{display_name}
            : $item->{id};
        push @models, { id => $item->{id}, display => $display };
    }
    return \@models;
}

sub _fetch_models_gemini {
    my $key = ($PROVIDER && $PROVIDER eq 'gemini' && defined $API_KEY && $API_KEY ne '')
        ? $API_KEY
        : $ENV{GEMINI_API_KEY};
    die "GEMINI_API_KEY is not set.\n" unless defined $key && $key ne '';

    my $url = 'https://generativelanguage.googleapis.com/v1beta/models?pageSize=100';
    my $headers = [ "x-goog-api-key: $key" ];

    my $resp = call_api($url, $headers, undef, 'GET');
    die "Invalid response: expected JSON object\n" unless ref $resp eq 'HASH';
    if ($resp->{error}) {
        my $e = $resp->{error};
        die "API error: " . (ref $e ? MiniJSON::encode($e) : $e) . "\n";
    }
    my $list = $resp->{models};
    die "Invalid response from Gemini: missing models array\n" unless ref $list eq 'ARRAY';

    my @models;
    for my $item (@$list) {
        next unless ref $item eq 'HASH' && defined $item->{name};
        my $methods = $item->{supportedGenerationMethods};
        my $can_generate = 0;
        if (ref $methods eq 'ARRAY') {
            for my $m (@$methods) {
                if (defined $m && $m eq 'generateContent') {
                    $can_generate = 1;
                    last;
                }
            }
        }
        next unless $can_generate;

        my $id = $item->{name};
        $id =~ s{^models/}{};
        my $display = (defined $item->{displayName} && $item->{displayName} ne '')
            ? $item->{displayName}
            : $id;
        push @models, { id => $id, display => $display };
    }
    return \@models;
}

sub _fetch_models_openai {
    my $base;
    if (defined $API_URL && $API_URL =~ m{^(.*)/chat/completions$}) {
        $base = $1;
    }
    if (!defined $base || $base eq '') {
        $base = $ENV{OPENAI_BASE_URL};
    }
    die "OPENAI_BASE_URL is not set.\n" unless defined $base && $base ne '';
    $base =~ s{/+$}{};

    my $key = ($PROVIDER && $PROVIDER eq 'openai' && defined $API_KEY && $API_KEY ne '')
        ? $API_KEY
        : (defined $ENV{OPENAI_API_KEY} ? $ENV{OPENAI_API_KEY} : 'not-needed');

    my $url = "$base/models";
    my $headers = [];
    if (defined $key && $key ne '' && $key ne 'not-needed') {
        push @$headers, "authorization: Bearer $key";
    }

    my $resp = call_api($url, $headers, undef, 'GET');
    die "Invalid response: expected JSON object\n" unless ref $resp eq 'HASH';
    if ($resp->{error}) {
        my $e = $resp->{error};
        die "API error: " . (ref $e ? MiniJSON::encode($e) : $e) . "\n";
    }
    my $data = $resp->{data};
    die "Invalid response from OpenAI: missing data array\n" unless ref $data eq 'ARRAY';

    my @models;
    for my $item (@$data) {
        next unless ref $item eq 'HASH' && defined $item->{id};
        my $display = (defined $item->{display_name} && $item->{display_name} ne '')
            ? $item->{display_name}
            : (defined $item->{name} && $item->{name} ne '')
                ? $item->{name}
                : $item->{id};
        push @models, { id => $item->{id}, display => $display };
    }
    return \@models;
}

# --- Gemini API key setup helper ---
# Displays numbered steps, optionally opens the page in a browser, and validates
# the pasted key by calling the API live. Returns the key string on success
# (caller sets $ENV{GEMINI_API_KEY} and calls configure_provider).
# Returns undef on cancel/failure.
sub gemini_key_setup {
    my $url = 'https://ai.google.dev/gemini-api/docs/api-key';
    print <<"GUIDE";

──────────────────────────────────────────────
 Get a Gemini API key
   (free tier, no credit card)
──────────────────────────────────────────────
 GEMINI_API_KEY is not set yet. Here is how to get a free key:

  1. Open this page in a browser:
       $url
  2. Sign in with a Google account (top right)
  3. Click the blue "Get a Gemini API key" button
     -> it takes you to Google AI Studio, "API keys"
  4. Click "Create API key" (top right)
  5. In the "Create API key" dialog, leave the defaults
     (key name as-is, project "Default Gemini Project")
     and click "Create API key" / "Create key"
  6. Copy the string it shows (starts with AIza...)



GUIDE

    if (-x '/usr/bin/open') {
        print "  Open this page in your browser now? [Y/n] ";
        my $a = read_line_interactive('', 0);
        return undef unless defined $a;
        if ($a !~ /^\s*n/i) {
            my $rc = system('open', $url);
            print $rc == 0
                ? "  -> opened.\n"
                : "  -> could not open it automatically; open the URL above by hand.\n";
        }
    }

    for my $attempt (1 .. 3) {
        my $key = read_secret_or_cancel(
            "\n  Paste the key and press Enter (Esc or Ctrl+C to cancel)\n"
          . "  key> ");
        return undef unless defined $key;
        $key =~ s/\A[\s"']+//;
        $key =~ s/[\s"']+\z//;
        if ($key eq '') {
            print "  Nothing entered.\n";
            next;
        }
        if ($key !~ /\AAIza[0-9A-Za-z_\-]{20,}\z/) {
            print "  * That does not look like a Gemini key (starts with AIza, ~39 chars).\n";
            print "    Try it anyway? [y/N] ";
            my $a = read_line_interactive('', 0);
            next unless defined $a && $a =~ /^\s*y/i;
        }

        print "  Checking the key...\n";
        my ($status, $detail) = _validate_gemini_key($key);
        if ($status eq 'ok') {
            print "  OK - the key works.\n";
            _maybe_save_gemini_key($key);
            return $key;
        }
        elsif ($status eq 'skip') {
            print "  (verification skipped: $detail)\n";
            _maybe_save_gemini_key($key);
            return $key;
        }
        elsif ($status eq 'bad_key') {
            print "  X - the key was rejected ($detail).\n";
            print "      Check for a copy/paste slip and that the whole key is there.\n";
        }
        elsif ($status eq 'api_disabled') {
            print "  X - the key is valid but the Generative Language API is not enabled ($detail).\n";
            print "      Recreate the key in AI Studio, or wait a bit and retry.\n";
        }
        else {
            print "  X - could not reach the API ($detail).\n";
            print "      Check that you are online.\n";
        }
        print "  (" . (3 - $attempt) . " left)\n" if $attempt < 3;
    }
    print "\n  Could not set up a key.\n";
    return undef;
}

# Send pasted key to Generative Language API models list endpoint to verify validity.
# Return value: ('ok'|'bad_key'|'api_disabled'|'network'|'skip', detail)
sub _validate_gemini_key {
    my ($key) = @_;
    return ('skip', 'curl not found')   unless -x $CURL;
    return ('skip', 'cacert not found') unless -f $CACERT;

    my $tmp_resp   = "/tmp/code-agent-keychk-resp-$$.json";
    my $tmp_config = "/tmp/code-agent-keychk-cfg-$$.txt";
    open(my $cf, '>', $tmp_config) or return ('network', "cannot create temp file: $!");
    chmod 0600, $tmp_config;
    print $cf qq(url = "https://generativelanguage.googleapis.com/v1beta/models"\n);
    print $cf qq(header = "x-goog-api-key: $key"\n);
    print $cf qq(cacert = "$CACERT"\n);
    print $cf qq(output = "$tmp_resp"\n);
    print $cf qq(write-out = "%{http_code}"\n);
    print $cf qq(max-time = "20"\n);
    print $cf qq(silent\n);
    print $cf qq(show-error\n);
    close $cf;

    my $http = `@{[quote($CURL)]} -K @{[quote($tmp_config)]} 2>/dev/null`;
    unlink $tmp_config;
    my $body = '';
    if (open(my $rf, '<', $tmp_resp)) { local $/; $body = <$rf>; close $rf; }
    unlink $tmp_resp;
    $body = '' unless defined $body;
    $http = '' unless defined $http;

    return ('ok', "HTTP $http")            if $http =~ /^2\d\d$/;
    return ('network', 'no response from curl') if $http eq '' || $http eq '000';
    return ('bad_key', "HTTP $http")       if $body =~ /API_KEY_INVALID/ || $http eq '400';
    return ('api_disabled', "HTTP $http")  if $body =~ /SERVICE_DISABLED|PERMISSION_DENIED|has not been used|is disabled/;
    return ('bad_key', "HTTP $http");
}

# Prompt whether to save key to ~/.code-agent/env; if confirmed,
# strip existing GEMINI_API_KEY line and append new one.
sub _maybe_save_gemini_key {
    my ($key) = @_;
    my $target_file = get_env_file_path();
    print "\n  Save this key to $target_file so future runs pick it up automatically? [Y/n] ";
    my $a = read_line_interactive('', 0);
    return unless defined $a;
    return if $a =~ /^\s*n/i;

    (my $dir = $target_file) =~ s{/[^/]+$}{};
    if (length $dir && !-d $dir) {
        mkdir $dir, 0700;
        chmod 0700, $dir;
    }

    my @keep;
    if (open(my $rf, '<', $target_file)) {
        while (my $l = <$rf>) {
            next if $l =~ /^\s*export\s+GEMINI_API_KEY=/;
            push @keep, $l;
        }
        close $rf;
    }
    push @keep, "export GEMINI_API_KEY=$key\n";
    if (open(my $wf, '>', $target_file)) {
        print $wf @keep;
        close $wf;
        chmod 0600, $target_file;
        print "  -> saved. It will be loaded automatically from now on.\n";
    }
    else {
        print "  -> could not save (cannot write $target_file).\n";
        print "     Please add the following line manually:\n";
        print "       export GEMINI_API_KEY=$key\n";
    }
}


