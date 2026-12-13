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
