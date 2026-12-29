# --- Provider SSE stream request and parser adapters ---

sub _stream_str {
    my ($val) = @_;
    return defined $val ? $val : '';
}

sub get_stream_api_url {
    my ($provider, $api_url) = @_;
    $provider = $PROVIDER unless defined $provider;
    $api_url  = $API_URL  unless defined $api_url;
    return $api_url unless defined $api_url;
    return $api_url unless defined $provider && $provider eq 'gemini';

    $api_url =~ s/:generateContent\b/:streamGenerateContent/;
    return $api_url if $api_url =~ /[?&]alt=sse(?:&|\z)/;
    my $sep = index($api_url, '?') >= 0 ? '&' : '?';
    return $api_url . $sep . 'alt=sse';
}

sub build_stream_request {
    my ($messages, $tools, $system, $max_tokens) = @_;
    my $req = build_request($messages, $tools, $system, $max_tokens);
    return $req if defined $PROVIDER && $PROVIDER eq 'gemini';

    $req->{stream} = \1;
    if (defined $PROVIDER && $PROVIDER eq 'openai') {
        $req->{stream_options} = { include_usage => \1 };
    }
    return $req;
}

sub create_stream_parser {
    my ($provider, $callbacks) = @_;
    $provider = (defined $provider && $provider ne '') ? $provider : ($PROVIDER || 'anthropic');
    $callbacks = {} unless ref($callbacks) eq 'HASH';

    return {
        provider          => $provider,
        on_text           => (ref($callbacks->{on_text}) eq 'CODE' ? $callbacks->{on_text} : undef),
        on_thinking       => (ref($callbacks->{on_thinking}) eq 'CODE' ? $callbacks->{on_thinking} : undef),
        blocks_by_index   => {},
        block_order       => [],
        stop_reason       => undef,
        usage             => {},
        gemini_blocks     => [],
        finish_reason     => undef,
        usage_metadata    => undef,
        openai_thinking   => '',
        openai_text       => '',
        openai_tool_calls => {},
        openai_tool_order => [],
        openai_usage      => undef,
        done              => 0,
    };
}

sub _emit_stream_callback {
    my ($cb, $text) = @_;
    return unless defined $cb && defined $text && length($text);
    $cb->($text);
}

sub _merge_hash_defined {
    my ($dst, $src) = @_;
    return unless ref($dst) eq 'HASH' && ref($src) eq 'HASH';
    for my $k (keys %$src) {
        $dst->{$k} = $src->{$k} if defined $src->{$k};
    }
}

sub _anthropic_init_block {
    my ($parser, $cb) = @_;
    my $type = _stream_str($cb->{type});
    if ($type eq 'text') {
        my $t = _stream_str($cb->{text});
        _emit_stream_callback($parser->{on_text}, $t);
        return { type => 'text', text => $t };
    }
    if ($type eq 'thinking') {
        my $t = _stream_str($cb->{thinking});
        my $block = { type => 'thinking', thinking => $t };
        $block->{signature} = $cb->{signature} if length(_stream_str($cb->{signature}));
        _emit_stream_callback($parser->{on_thinking}, $t);
        return $block;
    }
    if ($type eq 'tool_use') {
        my $in = ref($cb->{input}) eq 'HASH' ? { %{$cb->{input}} } : {};
        return {
            type          => 'tool_use',
            id            => $cb->{id},
            name          => $cb->{name},
            input         => $in,
            _partial_json => '',
        };
    }
    return { %$cb };
}

sub _anthropic_start_block {
    my ($parser, $payload) = @_;
    my $cb = $payload->{content_block};
    return unless ref($cb) eq 'HASH';

    my $idx = defined $payload->{index} ? $payload->{index} : scalar(@{$parser->{block_order}});
    push @{$parser->{block_order}}, $idx unless exists $parser->{blocks_by_index}{$idx};
    $parser->{blocks_by_index}{$idx} = _anthropic_init_block($parser, $cb);
}

my %ANTHROPIC_DELTA_HANDLERS = (
    text_delta => sub {
        my ($parser, $block, $delta) = @_;
        my $t = _stream_str($delta->{text});
        $block->{text} .= $t;
        _emit_stream_callback($parser->{on_text}, $t);
    },
    thinking_delta => sub {
        my ($parser, $block, $delta) = @_;
        my $t = _stream_str($delta->{thinking});
        $block->{thinking} .= $t;
        _emit_stream_callback($parser->{on_thinking}, $t);
    },
    signature_delta => sub {
        my ($parser, $block, $delta) = @_;
        $block->{signature} = _stream_str($block->{signature}) . _stream_str($delta->{signature});
    },
    input_json_delta => sub {
        my ($parser, $block, $delta) = @_;
        $block->{_partial_json} .= _stream_str($delta->{partial_json});
    },
);

sub _anthropic_apply_delta {
    my ($parser, $payload) = @_;
    my $idx   = $payload->{index};
    my $delta = $payload->{delta};
    return unless defined $idx && ref($delta) eq 'HASH';

    my $block = $parser->{blocks_by_index}{$idx};
    my $handler = $ANTHROPIC_DELTA_HANDLERS{ _stream_str($delta->{type}) };
    return unless ref($block) eq 'HASH' && defined $handler;
    $handler->($parser, $block, $delta);
}

sub _anthropic_message_delta {
    my ($parser, $payload) = @_;
    my $delta = $payload->{delta};
    if (ref($delta) eq 'HASH' && defined $delta->{stop_reason}) {
        $parser->{stop_reason} = $delta->{stop_reason};
    }
    _merge_hash_defined($parser->{usage}, $payload->{usage});
}

sub _feed_stream_anthropic {
    my ($parser, $event_type, $payload) = @_;
    my $ptype = length(_stream_str($payload->{type})) ? $payload->{type} : _stream_str($event_type);

    if ($ptype eq 'error' || _stream_str($event_type) eq 'error') {
        die "API error: " . MiniJSON::encode($payload) . "\n";
    }
    if ($ptype eq 'message_start') {
        my $msg = $payload->{message};
        _merge_hash_defined($parser->{usage}, $msg->{usage}) if ref($msg) eq 'HASH';
    } elsif ($ptype eq 'content_block_start') {
        _anthropic_start_block($parser, $payload);
    } elsif ($ptype eq 'content_block_delta') {
        _anthropic_apply_delta($parser, $payload);
    } elsif ($ptype eq 'message_delta') {
        _anthropic_message_delta($parser, $payload);
    }
}

sub _finalize_stream_anthropic {
    my ($parser) = @_;
    my @blocks;
    for my $idx (@{$parser->{block_order}}) {
        my $block = $parser->{blocks_by_index}{$idx};
        next unless ref($block) eq 'HASH';
        if (_stream_str($block->{type}) eq 'tool_use') {
            my $raw = delete $block->{_partial_json};
            if (defined $raw && $raw =~ /\S/) {
                $block->{input} = _decode_openai_tool_args($raw);
            } elsif (ref($block->{input}) ne 'HASH') {
                $block->{input} = {};
            }
        }
        push @blocks, $block;
    }

    my $resp = {
        content     => \@blocks,
        stop_reason => $parser->{stop_reason},
        usage       => { %{$parser->{usage}} },
    };
    return (\@blocks, $resp);
}

my $gemini_stream_call_seq = 0;

sub _gemini_apply_part {
    my ($parser, $part) = @_;
    return unless ref($part) eq 'HASH';

    my $sig = _extract_thought_signature($part);
    if ($part->{thought}) {
        my $text = _stream_str($part->{text});
        _append_gemini_text_block($parser->{gemini_blocks}, 'thinking', $text, $sig);
        _emit_stream_callback($parser->{on_thinking}, $text);
    } elsif (defined $part->{text}) {
        _append_gemini_text_block($parser->{gemini_blocks}, 'text', $part->{text}, $sig);
        _emit_stream_callback($parser->{on_text}, $part->{text});
    } elsif (ref($part->{functionCall}) eq 'HASH') {
        $gemini_stream_call_seq++;
        my $block = {
            type  => 'tool_use',
            id    => "gemini-stream-call-$gemini_stream_call_seq",
            name  => $part->{functionCall}{name},
            input => $part->{functionCall}{args} || {},
        };
        $block->{thought_signature} = $sig if defined $sig;
        push @{$parser->{gemini_blocks}}, $block;
    }
}

sub _feed_stream_gemini {
    my ($parser, $payload) = @_;
    if ($payload->{error}) {
        die "API error: " . MiniJSON::encode($payload->{error}) . "\n";
    }
    if (ref($payload->{usageMetadata}) eq 'HASH') {
        $parser->{usage_metadata} = { %{$payload->{usageMetadata}} };
    }
    return unless ref($payload->{candidates}) eq 'ARRAY';
    my $cand = $payload->{candidates}[0];
    return unless ref($cand) eq 'HASH';

    $parser->{finish_reason} = $cand->{finishReason} if length(_stream_str($cand->{finishReason}));
    return unless ref($cand->{content}) eq 'HASH' && ref($cand->{content}{parts}) eq 'ARRAY';
    for my $part (@{$cand->{content}{parts}}) {
        _gemini_apply_part($parser, $part);
    }
}

sub _finalize_stream_gemini {
    my ($parser) = @_;
    my @blocks = _merge_consecutive_blocks(@{$parser->{gemini_blocks}});
    my $cand = {};
    $cand->{finishReason} = $parser->{finish_reason} if defined $parser->{finish_reason};
    my $resp = { candidates => [$cand] };
    $resp->{usageMetadata} = $parser->{usage_metadata} if ref($parser->{usage_metadata}) eq 'HASH';
    return (\@blocks, $resp);
}

sub _openai_apply_single_tool_call {
    my ($parser, $tc) = @_;
    return unless ref($tc) eq 'HASH';

    my $idx = defined $tc->{index} ? $tc->{index} : scalar(@{$parser->{openai_tool_order}});
    if (!exists $parser->{openai_tool_calls}{$idx}) {
        $parser->{openai_tool_calls}{$idx} = { id => '', name => '', arguments => '' };
        push @{$parser->{openai_tool_order}}, $idx;
    }
    my $acc = $parser->{openai_tool_calls}{$idx};
    $acc->{id} = $tc->{id} if length(_stream_str($tc->{id})) && $acc->{id} eq '';

    my $fn = $tc->{function};
    return unless ref($fn) eq 'HASH';
    $acc->{name}      .= _stream_str($fn->{name});
    $acc->{arguments} .= _stream_str($fn->{arguments});
}

sub _openai_apply_delta {
    my ($parser, $delta) = @_;
    return unless ref($delta) eq 'HASH';

    my $reason = defined $delta->{reasoning_content} ? $delta->{reasoning_content} : $delta->{reasoning};
    if (length(_stream_str($reason))) {
        $parser->{openai_thinking} .= $reason;
        _emit_stream_callback($parser->{on_thinking}, $reason);
    }
    if (length(_stream_str($delta->{content}))) {
        $parser->{openai_text} .= $delta->{content};
        _emit_stream_callback($parser->{on_text}, $delta->{content});
    }
    return unless ref($delta->{tool_calls}) eq 'ARRAY';
    for my $tc (@{$delta->{tool_calls}}) {
        _openai_apply_single_tool_call($parser, $tc);
    }
}

sub _feed_stream_openai {
    my ($parser, $payload) = @_;
    if ($payload->{error}) {
        my $e = $payload->{error};
        die "API error: " . (ref $e ? MiniJSON::encode($e) : $e) . "\n";
    }
    if (ref($payload->{usage}) eq 'HASH') {
        $parser->{openai_usage} = { %{$payload->{usage}} };
    }
    return unless ref($payload->{choices}) eq 'ARRAY';
    my $choice = $payload->{choices}[0];
    return unless ref($choice) eq 'HASH';

    $parser->{finish_reason} = $choice->{finish_reason} if length(_stream_str($choice->{finish_reason}));
    _openai_apply_delta($parser, $choice->{delta});
}

sub _finalize_stream_openai {
    my ($parser) = @_;
    my @blocks;
    if (length($parser->{openai_thinking})) {
        push @blocks, { type => 'thinking', text => $parser->{openai_thinking} };
    }
    if (length($parser->{openai_text})) {
        push @blocks, { type => 'text', text => $parser->{openai_text} };
    }
    for my $idx (@{$parser->{openai_tool_order}}) {
        my $acc = $parser->{openai_tool_calls}{$idx};
        push @blocks, {
            type  => 'tool_use',
            id    => (length($acc->{id}) ? $acc->{id} : 'call-' . scalar(@blocks)),
            name  => $acc->{name},
            input => _decode_openai_tool_args($acc->{arguments}),
        };
    }

    my $choice = {};
    $choice->{finish_reason} = $parser->{finish_reason} if defined $parser->{finish_reason};
    my $resp = { choices => [$choice] };
    $resp->{usage} = $parser->{openai_usage} if ref($parser->{openai_usage}) eq 'HASH';
    return (\@blocks, $resp);
}

my %STREAM_FEED_DISPATCH = (
    anthropic => sub { _feed_stream_anthropic(@_) },
    gemini    => sub { _feed_stream_gemini($_[0], $_[2]) },
    openai    => sub { _feed_stream_openai($_[0], $_[2]) },
);

my %STREAM_FINALIZE_DISPATCH = (
    anthropic => \&_finalize_stream_anthropic,
    gemini    => \&_finalize_stream_gemini,
    openai    => \&_finalize_stream_openai,
);

sub feed_stream_event {
    my ($parser, $event_type, $data_str) = @_;
    return unless ref($parser) eq 'HASH';
    return unless defined $data_str && $data_str =~ /\S/;
    if ($data_str eq '[DONE]') {
        $parser->{done} = 1;
        return;
    }

    my $payload = MiniJSON::decode($data_str);
    return unless ref($payload) eq 'HASH';

    my $handler = $STREAM_FEED_DISPATCH{ $parser->{provider} || 'anthropic' };
    $handler->($parser, $event_type, $payload) if defined $handler;
}

sub finalize_stream_parser {
    my ($parser) = @_;
    return ([], {}) unless ref($parser) eq 'HASH';
    my $handler = $STREAM_FINALIZE_DISPATCH{ $parser->{provider} || 'anthropic' };
    return defined $handler ? $handler->($parser) : ([], {});
}

sub _finish_thinking_line {
    my ($has_thinking, $elapsed) = @_;
    return unless _is_tty_active();
    print($has_thinking ? finalize_thinking_line($elapsed) : clear_thinking_line());
}

sub _stream_elapsed_secs {
    my ($start_time) = @_;
    my $elapsed = int(time() - $start_time);
    return $elapsed < 1 ? 1 : $elapsed;
}

sub _run_buffered_turn {
    my ($session, $body) = @_;
    my $resp = call_api($API_URL, build_headers(), MiniJSON::encode($body));
    record_session_api_usage($resp, $session);
    my @cb = parse_response($resp);
    my $has_thinking = has_thinking_block(\@cb);
    _finish_thinking_line($has_thinking, $LAST_API_ELAPSED);
    my $prev_kind = (_is_tty_active() && $has_thinking) ? 'thinking' : 'prompt';
    return (\@cb, $prev_kind);
}

sub _run_streaming_turn {
    my ($session, $tools_ref, $started_ref) = @_;
    my ($saw_thinking, $text_started) = (0, 0);
    my $held_ws = '';
    my $start_time = time();
    my $md_stream  = create_markdown_stream(sub {
        # Hold trailing whitespace so it never produces stray blank lines.
        my $out = $held_ws . $_[0];
        $held_ws = ($out =~ s/(\s+)\z//) ? $1 : '';
        print $out;
    });

    my $parser = create_stream_parser($PROVIDER, {
        on_thinking => sub { $saw_thinking = 1; },
        on_text     => sub {
            my ($delta) = @_;
            if (!$text_started) {
                return if $delta !~ /\S/;
                $delta =~ s/\A\s+//;
                $text_started = 1;
                $$started_ref = 1 if ref($started_ref) eq 'SCALAR';
                _finish_thinking_line($saw_thinking, _stream_elapsed_secs($start_time));
                print "\n";
            }
            markdown_stream_push($md_stream, $delta);
        },
    });

    my $body = build_stream_request($session->{messages}, $tools_ref, get_effective_system_prompt());
    call_api_stream(
        get_stream_api_url($PROVIDER, $API_URL),
        build_headers(),
        MiniJSON::encode($body),
        sub { feed_stream_event($parser, $_[0], $_[1]); },
        { is_output_started => sub { return $text_started; } },
    );

    if ($text_started) {
        markdown_stream_flush($md_stream);
        print "\n$COLOR_RESET";
    } else {
        _finish_thinking_line($saw_thinking, $LAST_API_ELAPSED);
    }

    my ($blocks_ref, $resp) = finalize_stream_parser($parser);
    record_session_api_usage($resp, $session);
    my $prev_kind = $text_started ? 'text'
        : ($saw_thinking || has_thinking_block($blocks_ref)) ? 'thinking'
        : 'prompt';
    return ($blocks_ref, $prev_kind);
}

1;
