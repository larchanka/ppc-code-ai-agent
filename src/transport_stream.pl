# --- Non-blocking curl SSE streaming transport ---

sub _stream_nonempty {
    my ($val, $fallback) = @_;
    return (defined $val && length $val) ? $val : $fallback;
}

sub _write_stream_curl_config {
    my ($tmp_config, $tmp_req, $url, $method, $headers, $body_json, $has_body) = @_;
    if ($has_body) {
        open(my $fh, '>:encoding(UTF-8)', $tmp_req) or die "cannot write $tmp_req: $!\n";
        chmod 0600, $tmp_req;
        print $fh $body_json;
        close $fh;
    }

    open(my $cf, '>', $tmp_config) or die "cannot write $tmp_config: $!\n";
    chmod 0600, $tmp_config;
    print $cf qq(url = "$url"\n);
    print $cf qq(request = "$method"\n);
    if ($url =~ m{^https://}i && _stream_nonempty($CACERT, '') ne '') {
        print $cf qq(cacert = "$CACERT"\n);
    }
    for my $h (ref($headers) eq 'ARRAY' ? @$headers : ()) {
        print $cf qq(header = "$h"\n);
    }
    print $cf qq(data-binary = "\@$tmp_req"\n) if $has_body;
    print $cf "no-buffer\ninclude\nsilent\nshow-error\n";
    close $cf;
}

sub _exec_stream_curl_child {
    my ($r_fh, $w_fh, $tmp_config, $tmp_stderr) = @_;
    close($r_fh);
    open(STDOUT, '>&', $w_fh) or POSIX::_exit(1);
    open(STDERR, '>', $tmp_stderr) if defined $tmp_stderr;
    close($w_fh);
    if (-x $CURL) {
        exec($CURL, '-K', $tmp_config);
    } else {
        exec('/bin/sh', '-c', _build_curl_cmd($tmp_config));
    }
    POSIX::_exit(127);
}

sub _terminate_stream_child {
    my ($pid) = @_;
    return unless defined $pid && $pid > 0;
    kill('TERM', $pid);
    for (1 .. 10) {
        my $kid = waitpid($pid, WNOHANG);
        return if $kid == $pid || $kid == -1;
        select(undef, undef, undef, 0.01);
    }
    kill('KILL', $pid);
    waitpid($pid, 0);
}

sub _create_stream_state {
    my ($on_event, $opts) = @_;
    $opts = {} unless ref($opts) eq 'HASH';
    return {
        in_headers        => 1,
        header_buf        => '',
        http_code         => '',
        is_error          => 0,
        error_body        => '',
        raw_buf           => '',
        event_type        => undef,
        data_lines        => [],
        events_dispatched => 0,
        first_notified    => 0,
        on_event          => $on_event,
        on_first_output   => $opts->{on_first_output},
        is_output_started => $opts->{is_output_started},
    };
}

sub _is_stream_output_started {
    my ($state) = @_;
    if (ref($state->{is_output_started}) eq 'CODE') {
        return $state->{is_output_started}->() ? 1 : 0;
    }
    return $state->{events_dispatched} > 0 ? 1 : 0;
}

sub _sse_dispatch_event {
    my ($state) = @_;
    if (!@{$state->{data_lines}}) {
        $state->{event_type} = undef;
        return;
    }
    my $ev   = _stream_nonempty($state->{event_type}, 'message');
    my $data = join("\n", @{$state->{data_lines}});
    $state->{event_type} = undef;
    $state->{data_lines} = [];
    $state->{events_dispatched}++;

    if (!$state->{first_notified}) {
        $state->{first_notified} = 1;
        $state->{on_first_output}->() if ref($state->{on_first_output}) eq 'CODE';
    }
    $state->{on_event}->($ev, $data) if ref($state->{on_event}) eq 'CODE';
}

sub _sse_process_line {
    my ($state, $line) = @_;
    if ($line eq '') {
        _sse_dispatch_event($state);
        return;
    }
    return if substr($line, 0, 1) eq ':';

    my ($field, $value) = ($line =~ /\A([^:]+): ?(.*)\z/s) ? ($1, $2) : ($line, '');
    if ($field eq 'event') {
        $state->{event_type} = $value;
    } elsif ($field eq 'data') {
        push @{$state->{data_lines}}, $value;
    }
}

sub _stream_consume_sse_bytes {
    my ($state, $bytes) = @_;
    return unless defined $bytes && length $bytes;
    $state->{raw_buf} .= $bytes;
    while ((my $nl = index($state->{raw_buf}, "\n")) >= 0) {
        my $raw_line = substr($state->{raw_buf}, 0, $nl, '');
        substr($state->{raw_buf}, 0, 1, '');
        $raw_line =~ s/\r\z//;
        _sse_process_line($state, decode('UTF-8', $raw_line, FB_DEFAULT));
    }
}

sub _parse_http_status_line {
    my ($header_block) = @_;
    for my $line (split /\r?\n/, $header_block) {
        next unless length $line;
        if ($line =~ m{\AHTTP/\d+(?:\.\d+)?\s+(\d{3})(?:\s+(.*))?\z}i) {
            return ($1, defined $2 ? $2 : '');
        }
        last;
    }
    return ('', '');
}

sub _is_intermediate_http_status {
    my ($code, $reason) = @_;
    return 1 if $code =~ /^1\d\d$/;
    return ($code eq '200' && defined $reason && $reason =~ /connection\s+established/i) ? 1 : 0;
}

sub _stream_parse_headers {
    my ($state) = @_;
    while ($state->{in_headers}) {
        return unless $state->{header_buf} =~ /\A(.*?)(?:\r\n\r\n|\n\n)(.*)\z/s;
        my ($block, $rest) = ($1, $2);
        my ($code, $reason) = _parse_http_status_line($block);
        if (_is_intermediate_http_status($code, $reason)) {
            $state->{header_buf} = $rest;
            next;
        }
        $state->{http_code}  = $code;
        $state->{in_headers} = 0;
        $state->{header_buf} = '';
        if ($code =~ /^2/) {
            _stream_consume_sse_bytes($state, $rest);
        } else {
            $state->{is_error} = 1;
            $state->{error_body} .= $rest;
        }
    }
}

sub _stream_feed_bytes {
    my ($state, $chunk) = @_;
    return unless defined $chunk && length $chunk;
    if ($state->{in_headers}) {
        $state->{header_buf} .= $chunk;
        _stream_parse_headers($state);
    } elsif ($state->{is_error}) {
        $state->{error_body} .= $chunk;
    } else {
        _stream_consume_sse_bytes($state, $chunk);
    }
}

sub _stream_check_http_error {
    my ($state, $stderr_text) = @_;
    if ($state->{in_headers}) {
        my ($code) = _parse_http_status_line($state->{header_buf});
        $code = _stream_nonempty($code, '000');
        my $msg = _stream_nonempty($stderr_text, '(connection failed / no response from server)');
        $msg =~ s/^\s+|\s+$//g;
        die "API error (HTTP $code): $msg\n" unless $code =~ /^2/;
    }
    if ($state->{is_error}) {
        my $code = _stream_nonempty($state->{http_code}, '000');
        my $body = decode('UTF-8', $state->{error_body}, FB_DEFAULT);
        $body = _stream_nonempty($body, '(connection failed / no response from server)');
        die "API error (HTTP $code): $body\n";
    }
}

sub _stream_check_child_exit {
    my ($state, $stderr_text, $child_exit) = @_;
    return unless defined $child_exit && $child_exit != 0;
    my $err = _stream_nonempty($stderr_text, "curl exited with status $child_exit");
    $err =~ s/^\s+|\s+$//g;
    if ($state->{events_dispatched} == 0) {
        my $code = _stream_nonempty($state->{http_code}, '000');
        die "API error (HTTP $code): $err\n";
    }
    die "Stream error (curl exit $child_exit): $err\n";
}

sub _stream_finish {
    my ($state, $stderr_text, $child_exit) = @_;
    _stream_check_http_error($state, $stderr_text);
    if (length $state->{raw_buf}) {
        my $raw_line = $state->{raw_buf};
        $state->{raw_buf} = '';
        $raw_line =~ s/\r\z//;
        _sse_process_line($state, decode('UTF-8', $raw_line, FB_DEFAULT));
    }
    _sse_dispatch_event($state);
    _stream_check_child_exit($state, $stderr_text, $child_exit);
}

sub _maybe_update_stream_timer {
    my ($state, $use_live_timer, $start_time, $last_sec_ref) = @_;
    return unless $use_live_timer;
    return if _is_stream_output_started($state);
    my $elapsed = int(time() - $start_time);
    $elapsed = 1 if $elapsed < 1;
    if ($elapsed != $$last_sec_ref) {
        print "\r\033[K" . format_thinking_status($elapsed);
        $$last_sec_ref = $elapsed;
    }
}

sub _normalize_stream_opts {
    my ($opts, $body_json) = @_;
    $opts = {} unless ref($opts) eq 'HASH';
    my $method   = defined $opts->{method} ? uc($opts->{method}) : 'POST';
    my $has_body = _has_request_body($method, $body_json);
    my $silent   = $opts->{silent} ? 1 : 0;
    my $tty_body = (!$silent && _is_tty_active() && $has_body) ? 1 : 0;
    return {
        method            => $method,
        has_body          => $has_body,
        silent            => $silent,
        no_retry          => $opts->{no_retry} ? 1 : 0,
        use_live_timer    => $tty_body,
        show_retry        => $tty_body,
        on_first_output   => $opts->{on_first_output},
        is_output_started => $opts->{is_output_started},
    };
}

sub _read_pipe_chunk {
    my ($r_fh) = @_;
    my $chunk = '';
    my $n = sysread($r_fh, $chunk, 4096);
    if (!defined $n) {
        return (1, undef) if $! == POSIX::EINTR();
        die "Stream read error: $!\n";
    }
    return ($n > 0 ? 1 : 0, $chunk);
}

sub _normalize_wait_status {
    my ($st) = @_;
    return 0 unless defined $st;
    my $sig = $st & 127;
    return $sig ? (128 + $sig) : ($st >> 8);
}

sub _read_stream_pipe {
    my ($r_fh, $state, $use_live_timer, $start_time) = @_;
    local $| = 1 if $use_live_timer;
    my $fn = fileno($r_fh);
    my $last_sec = -1;

    while (1) {
        die_if_interrupted() if defined &die_if_interrupted;
        _maybe_update_stream_timer($state, $use_live_timer, $start_time, \$last_sec);

        my $rin = '';
        vec($rin, $fn, 1) = 1;
        my $nfound = select(my $rout = $rin, undef, undef, 0.05);
        next if !defined $nfound || $nfound <= 0;

        my ($alive, $chunk) = _read_pipe_chunk($r_fh);
        last unless $alive;
        _stream_feed_bytes($state, $chunk) if defined $chunk;
    }
}

sub _run_stream_curl {
    my ($tmp_config, $tmp_stderr, $state, $use_live_timer, $silent, $start_time, $res) = @_;
    pipe(my $r_fh, my $w_fh) or die "cannot create stream pipe: $!\n";
    binmode($r_fh);
    $res->{r_fh} = $r_fh;
    $res->{w_fh} = $w_fh;

    my $test_fork_fail = env_lookup('CODE_TEST_FORK_FAIL', 'CLAUDE_TEST_FORK_FAIL');
    my $pid = $test_fork_fail ? undef : fork();

    if (defined $pid) {
        _exec_stream_curl_child($r_fh, $w_fh, $tmp_config, $tmp_stderr) if $pid == 0;
        $res->{pid} = $pid;
        close(delete $res->{w_fh});
        _read_stream_pipe($r_fh, $state, $use_live_timer, $start_time);
        close(delete $res->{r_fh});
        waitpid(delete $res->{pid}, 0);
        return _normalize_wait_status($?);
    }

    close(delete $res->{r_fh});
    close(delete $res->{w_fh});
    if (!$silent && _is_tty_active()) {
        print "\r\033[K* Process fork unavailable ($!), running curl synchronously...\n";
    }
    my $cmd = _build_curl_cmd($tmp_config) . ' 2>' . quote($tmp_stderr);
    my $raw = `$cmd`;
    my $exit_code = _normalize_wait_status($?);
    _stream_feed_bytes($state, defined $raw ? $raw : '');
    return $exit_code;
}

sub _cleanup_stream_resources {
    my ($res) = @_;
    my $pid = delete $res->{pid};
    _terminate_stream_child($pid) if defined $pid;
    close(delete $res->{r_fh}) if defined $res->{r_fh};
    close(delete $res->{w_fh}) if defined $res->{w_fh};
    for my $path (@{$res->{files}}) {
        unlink $path if defined $path && -e $path;
    }
}

sub _record_stream_elapsed {
    my ($silent, $start_time) = @_;
    return if $silent;
    $LAST_API_ELAPSED = int(time() - $start_time);
    $LAST_API_ELAPSED = 1 if $LAST_API_ELAPSED < 1;
}

sub _call_api_stream_once {
    my ($url, $headers, $body_json, $on_event, $cfg, $started_ref) = @_;
    my $tmp_req    = _create_secure_tempfile('req', '.json');
    my $tmp_config = _create_secure_tempfile('curlcfg', '.txt');
    my $tmp_stderr = _create_secure_tempfile('stderr', '.txt');
    my $res        = { files => [$tmp_req, $tmp_config, $tmp_stderr] };
    my $state      = _create_stream_state($on_event, $cfg);

    eval {
        _write_stream_curl_config(
            $tmp_config, $tmp_req, $url, $cfg->{method}, $headers, $body_json, $cfg->{has_body}
        );
        my $start_time = time();
        my $child_exit = _run_stream_curl(
            $tmp_config, $tmp_stderr, $state, $cfg->{use_live_timer}, $cfg->{silent}, $start_time, $res
        );
        _record_stream_elapsed($cfg->{silent}, $start_time);
        _stream_finish($state, _read_and_unlink($tmp_stderr), $child_exit);
    };
    my $call_err = $@;

    if (ref($started_ref) eq 'SCALAR') {
        $$started_ref = ($state->{events_dispatched} > 0 || _is_stream_output_started($state)) ? 1 : 0;
    }
    _cleanup_stream_resources($res);
    die $call_err if $call_err;
    return 1;
}

sub _stream_retry_wait {
    my ($attempt, $max_retries, $show_retry) = @_;
    my $delay = get_retry_delay($attempt);
    if ($show_retry) {
        print "\r\033[K" . format_retry_status($attempt, $max_retries, $delay);
    }
    return unless $delay > 0;
    if (defined &interruptible_sleep) {
        interruptible_sleep($delay);
    } else {
        select(undef, undef, undef, $delay);
    }
}

sub call_api_stream {
    my ($url, $headers, $body_json, $on_event, $opts) = @_;
    my $cfg         = _normalize_stream_opts($opts, $body_json);
    my $max_retries = $cfg->{no_retry} ? 0 : get_max_retries();

    my $last_err = '';
    for (my $attempt = 0; $attempt <= $max_retries; $attempt++) {
        my $output_started = 0;
        my $ok = eval {
            _call_api_stream_once($url, $headers, $body_json, $on_event, $cfg, \$output_started);
        };
        return 1 if $ok && !$@;

        $last_err = $@;
        last if $output_started || !_is_retryable_error($last_err);
        _stream_retry_wait($attempt + 1, $max_retries, $cfg->{show_retry}) if $attempt < $max_retries;
    }
    die $last_err;
}
