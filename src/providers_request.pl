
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

sub _gemini_content_part {
    my ($block, $is_gemini3_plus, $has_fc_sig_ref) = @_;
    my $type = $block->{type};
    my $sig = (defined $block->{thought_signature} && length $block->{thought_signature})
        ? $block->{thought_signature}
        : undef;

    if ($type eq 'text') {
        my $part = { text => $block->{text} };
        $part->{thoughtSignature} = $sig if defined $sig;
        return $part;
    }
    if ($type eq 'thinking') {
        return undef unless defined $sig;
        my $text = defined $block->{text}     ? $block->{text}
                 : defined $block->{thinking} ? $block->{thinking}
                 : '';
        return { thought => \1, text => $text, thoughtSignature => $sig };
    }
    if ($type eq 'tool_use') {
        my $part = { functionCall => { name => $block->{name}, args => $block->{input} } };
        # Gemini 3.x returns a 400 error unless the same thoughtSignature
        # received with functionCall is reattached when sending it back
        # (it worked without it up to Gemini 2.5, but became mandatory in 3.x).
        if (defined $sig) {
            $part->{thoughtSignature} = $sig;
            $$has_fc_sig_ref = 1;
        }
        elsif ($is_gemini3_plus && !$$has_fc_sig_ref) {
            $part->{thoughtSignature} = 'skip_thought_signature_validator';
        }
        return $part;
    }
    if ($type eq 'tool_result') {
        # Gemini correlates tool results by name rather than tool_use_id
        return {
            functionResponse => {
                name     => $block->{name},
                response => { output => $block->{content} },
            },
        };
    }
    return undef;
}

sub _gemini_message_parts {
    my ($msg, $is_gemini3_plus) = @_;
    return ({ text => $msg->{content} }) unless ref $msg->{content};

    my @parts;
    my $has_fc_sig = 0;
    for my $block (@{ $msg->{content} }) {
        my $part = _gemini_content_part($block, $is_gemini3_plus, \$has_fc_sig);
        push @parts, $part if defined $part;
    }
    return @parts;
}

sub build_request_gemini {
    my ($messages, $tools, $system, $max_tokens) = @_;
    $max_tokens = $MAX_TOKENS unless defined $max_tokens;
    my $is_gemini3_plus = defined $MODEL && $MODEL =~ /^gemini-(?:[3-9]|\d{2,})/;

    my @contents;
    for my $msg (@$messages) {
        my $role  = $msg->{role} eq 'assistant' ? 'model' : 'user';
        my @parts = _gemini_message_parts($msg, $is_gemini3_plus);
        next unless @parts;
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
