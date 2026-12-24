# --- Local MCP Stdio Transport Client ---
# Spawns local MCP server processes and communicates via newline-delimited
# JSON-RPC 2.0 over STDIN/STDOUT with bounded STDERR capture.
# 100% pure Perl 5.8.6 with zero CPAN dependencies.

sub _mcp_stdio_resolve_server {
    my ($server_info) = @_;
    return $server_info if ref($server_info) eq 'HASH';
    if (defined $server_info && !ref($server_info) && exists $MCP_SERVERS{$server_info}) {
        return $MCP_SERVERS{$server_info};
    }
    return undef;
}

sub _mcp_stdio_close_handle {
    my ($server, $key) = @_;
    if (defined $server->{$key}) {
        eval { close $server->{$key} };
        $server->{$key} = undef;
    }
}

sub _mcp_stdio_reap_pid {
    my ($pid) = @_;
    return unless defined $pid && $pid > 0;

    # Allow brief graceful exit after STDIN EOF before sending signals
    for (1 .. 15) {
        my $res = waitpid($pid, WNOHANG);
        return if $res == $pid || $res == -1;
        select(undef, undef, undef, 0.02);
    }

    eval { kill('TERM', -$pid) };
    eval { kill('TERM', $pid) } if kill(0, $pid);
    for (1 .. 5) {
        my $res = waitpid($pid, WNOHANG);
        return if $res == $pid || $res == -1;
        select(undef, undef, undef, 0.02);
    }

    eval { kill('KILL', -$pid) };
    eval { kill('KILL', $pid) } if kill(0, $pid);
    waitpid($pid, 0);
}

sub mcp_stdio_close {
    my ($server_info) = @_;
    my $server = _mcp_stdio_resolve_server($server_info);
    return unless defined $server;

    _mcp_stdio_close_handle($server, '_stdio_in');
    if (defined $server->{pid} && $server->{pid} > 0) {
        _mcp_stdio_reap_pid($server->{pid});
    }
    _mcp_stdio_close_handle($server, '_stdio_out');
    _mcp_stdio_close_handle($server, '_stdio_err');

    $server->{pid}              = undef;
    $server->{_stdio_buf}       = '';
    $server->{_stdio_owner_pid} = undef;
    return 1;
}

sub _mcp_stdio_exec_child {
    my ($server, $c_in_r, $c_out_w, $c_err_w, $p_in_w, $p_out_r, $p_err_r) = @_;
    eval { POSIX::setsid() } || eval { setpgrp(0, 0) };

    close $p_in_w;
    close $p_out_r;
    close $p_err_r;

    open(STDIN,  '<&', $c_in_r)  or POSIX::_exit(126);
    open(STDOUT, '>&', $c_out_w) or POSIX::_exit(126);
    open(STDERR, '>&', $c_err_w) or POSIX::_exit(126);
    close $c_in_r;
    close $c_out_w;
    close $c_err_w;

    if (defined $server->{env} && ref($server->{env}) eq 'HASH') {
        for my $k (keys %{$server->{env}}) {
            next unless defined $k && length $k;
            my $v = $server->{env}{$k};
            $ENV{$k} = defined $v ? "$v" : '';
        }
    }

    if (defined $server->{cwd} && length $server->{cwd}) {
        if (!chdir($server->{cwd})) {
            print STDERR "MCP stdio chdir '$server->{cwd}' failed: $!\n";
            POSIX::_exit(126);
        }
    }

    my $cmd  = $server->{command};
    my @args = (defined $server->{args} && ref($server->{args}) eq 'ARRAY')
        ? @{$server->{args}}
        : ();

    exec { $cmd } ($cmd, @args) or do {
        print STDERR "MCP stdio exec '$cmd' failed: $!\n";
        POSIX::_exit(127);
    };
}

sub _mcp_stdio_close_fhs {
    for my $fh (@_) {
        eval { close $fh } if defined $fh;
    }
}

sub mcp_stdio_spawn {
    my ($server_info) = @_;
    my $server = _mcp_stdio_resolve_server($server_info);
    return (0, "MCP error: missing or invalid server info") unless defined $server;

    my $cmd = $server->{command};
    return (0, "MCP error: server command is required")
        unless defined $cmd && length $cmd;

    if (defined $server->{pid} && $server->{pid} > 0 && kill(0, $server->{pid})) {
        return (1, undef);
    }

    my ($c_in_r, $p_in_w, $p_out_r, $c_out_w, $p_err_r, $c_err_w);
    if (!pipe($c_in_r, $p_in_w) || !pipe($p_out_r, $c_out_w) || !pipe($p_err_r, $c_err_w)) {
        _mcp_stdio_close_fhs($c_in_r, $p_in_w, $p_out_r, $c_out_w, $p_err_r, $c_err_w);
        return (0, "MCP error: failed to create stdio pipes: $!");
    }

    for my $fh ($c_in_r, $p_in_w, $p_out_r, $c_out_w, $p_err_r, $c_err_w) {
        binmode $fh;
    }

    my $pid = fork();
    if (!defined $pid) {
        _mcp_stdio_close_fhs($c_in_r, $p_in_w, $p_out_r, $c_out_w, $p_err_r, $c_err_w);
        return (0, "MCP error: failed to fork stdio server: $!");
    }

    if ($pid == 0) {
        _mcp_stdio_exec_child($server, $c_in_r, $c_out_w, $c_err_w, $p_in_w, $p_out_r, $p_err_r);
    }

    close $c_in_r;
    close $c_out_w;
    close $c_err_w;

    $server->{pid}              = $pid;
    $server->{_stdio_in}        = $p_in_w;
    $server->{_stdio_out}       = $p_out_r;
    $server->{_stdio_err}       = $p_err_r;
    $server->{_stdio_buf}       = '';
    $server->{_stdio_stderr_buf} = '';
    $server->{_stdio_owner_pid} = $$;

    return (1, undef);
}

my $_has_mcp_stdio_hires = eval { require Time::HiRes; 1 };
sub _mcp_stdio_now {
    return $_has_mcp_stdio_hires ? Time::HiRes::time() : time();
}

sub _mcp_stdio_make_error {
    my ($code, $msg) = @_;
    return {
        jsonrpc  => '2.0',
        error    => { code => $code, message => $msg },
        _success => 0,
    };
}

sub _mcp_stdio_return_error {
    my ($server, $code, $msg) = @_;
    my $err = _mcp_stdio_make_error($code, $msg);
    $server->{last_error} = $msg if ref($server) eq 'HASH';
    return wantarray ? ($err, $msg) : $err;
}

sub _mcp_stdio_encode_payload {
    my ($payload) = @_;
    my ($json_str, $req_obj);
    if (ref($payload) eq 'HASH') {
        $req_obj = $payload;
        eval { $json_str = MiniJSON::encode($payload); };
        return (undef, undef, "MCP error: failed to encode payload: $@") if $@;
    } elsif (defined $payload) {
        $json_str = "$payload";
        $json_str =~ s/[\r\n]+$//;
        eval { $req_obj = MiniJSON::decode($json_str); };
    } else {
        return (undef, undef, "MCP error: empty payload");
    }
    $json_str =~ s/[\r\n]+/ /g;
    return ($json_str, $req_obj, undef);
}

sub _mcp_stdio_write_line {
    my ($fh, $json_str) = @_;
    return (0, "MCP stdio stdin handle is closed") unless defined $fh;

    my $bytes = $json_str . "\n";
    if (utf8::is_utf8($bytes)) {
        $bytes = Encode::encode('UTF-8', $bytes);
    }

    local $SIG{PIPE} = 'IGNORE';
    my $len    = length($bytes);
    my $offset = 0;
    while ($offset < $len) {
        my $written = syswrite($fh, $bytes, $len - $offset, $offset);
        if (!defined $written || $written <= 0) {
            my $err = defined $! ? "$!" : 'broken pipe';
            return (0, "MCP stdio write failed: $err");
        }
        $offset += $written;
    }
    return (1, undef);
}

sub _mcp_stdio_drain_stderr {
    my ($server) = @_;
    my $err_fh = $server->{_stdio_err};
    return 0 unless defined $err_fh;
    my $chunk = '';
    my $n = sysread($err_fh, $chunk, 4096);
    if (!defined $n || $n == 0) {
        _mcp_stdio_close_handle($server, '_stdio_err');
        return 0;
    }
    my $buf = (defined $server->{_stdio_stderr_buf} ? $server->{_stdio_stderr_buf} : '') . $chunk;
    if (length($buf) > 4096) {
        $buf = substr($buf, -4096);
    }
    $server->{_stdio_stderr_buf} = $buf;
    return 1;
}

sub _mcp_stdio_drain_available_stderr {
    my ($server) = @_;
    my $wait = 0.02;
    for (1 .. 16) {
        my $err_fh = $server->{_stdio_err};
        last unless defined $err_fh;
        my $err_fn = fileno($err_fh);
        last unless defined $err_fn;
        my $rin = '';
        vec($rin, $err_fn, 1) = 1;
        my $nfound = select(my $rout = $rin, undef, undef, $wait);
        last unless defined $nfound && $nfound > 0 && vec($rout, $err_fn, 1);
        last unless _mcp_stdio_drain_stderr($server);
        $wait = 0;
    }
}

sub _mcp_stdio_stderr_suffix {
    my ($server) = @_;
    my $raw = $server->{_stdio_stderr_buf};
    return '' unless defined $raw && length $raw;
    my $txt = $raw;
    eval { $txt = Encode::decode('UTF-8', $raw, Encode::FB_DEFAULT); };
    $txt =~ s/^\s+|\s+$//g;
    $txt =~ s/\s+/ /g;
    return '' unless length $txt;
    $txt = substr($txt, -240) if length($txt) > 240;
    return " (stderr: $txt)";
}

sub _mcp_stdio_extract_line {
    my ($server) = @_;
    my $buf = defined $server->{_stdio_buf} ? $server->{_stdio_buf} : '';
    my $nl = index($buf, "\n");
    return undef if $nl < 0;
    my $line = substr($buf, 0, $nl);
    $server->{_stdio_buf} = substr($buf, $nl + 1);
    $line =~ s/\r$//;
    eval { $line = Encode::decode('UTF-8', $line, Encode::FB_DEFAULT); } if length $line;
    return $line;
}

sub _mcp_stdio_handle_server_request {
    my ($server, $msg) = @_;
    my $method = $msg->{method};
    my $reply;

    if ($method eq 'ping') {
        $reply = { jsonrpc => '2.0', id => $msg->{id}, result => {} };
    } elsif ($method eq 'elicitation/create') {
        my $elicit_resp = (defined &mcp_handle_elicitation)
            ? mcp_handle_elicitation($msg->{params})
            : { action => 'decline' };
        $reply = { jsonrpc => '2.0', id => $msg->{id}, result => $elicit_resp };
    } else {
        $reply = {
            jsonrpc => '2.0',
            id      => $msg->{id},
            error   => { code => -32601, message => "Method not found: $method" },
        };
    }

    my ($json_str, undef, $enc_err) = _mcp_stdio_encode_payload($reply);
    return if defined $enc_err;
    _mcp_stdio_write_line($server->{_stdio_in}, $json_str);
}

sub _mcp_stdio_process_buffered_lines {
    my ($server, $req_id) = @_;
    while (defined(my $line = _mcp_stdio_extract_line($server))) {
        next unless length $line;
        my $msg = eval { MiniJSON::decode($line) };
        next unless defined $msg && ref($msg) eq 'HASH';
        next unless exists $msg->{id} && defined $msg->{id};

        if (exists $msg->{method} && defined $msg->{method}) {
            _mcp_stdio_handle_server_request($server, $msg);
        } elsif ("$msg->{id}" eq "$req_id") {
            my $has_err = (exists $msg->{error} && defined $msg->{error}) ? 1 : 0;
            $msg->{_success} = $has_err ? 0 : 1;
            return $msg;
        }
    }
    return undef;
}

sub _mcp_stdio_poll_once {
    my ($server, $slice) = @_;
    my $out_fh = $server->{_stdio_out};
    return _mcp_stdio_make_error(
        -32000,
        "MCP stdio server closed stdout unexpectedly" . _mcp_stdio_stderr_suffix($server)
    ) unless defined $out_fh;

    my $rin    = '';
    my $out_fn = fileno($out_fh);
    my $err_fn = defined $server->{_stdio_err} ? fileno($server->{_stdio_err}) : undef;
    vec($rin, $out_fn, 1) = 1 if defined $out_fn;
    vec($rin, $err_fn, 1) = 1 if defined $err_fn;

    my $nfound = select(my $rout = $rin, undef, undef, $slice);
    return undef unless defined $nfound && $nfound > 0;

    _mcp_stdio_drain_stderr($server) if defined $err_fn && vec($rout, $err_fn, 1);

    if (defined $out_fn && vec($rout, $out_fn, 1)) {
        my $chunk = '';
        my $n = sysread($out_fh, $chunk, 8192);
        if (!defined $n || $n == 0) {
            _mcp_stdio_drain_available_stderr($server);
            mcp_stdio_close($server);
            return _mcp_stdio_make_error(
                -32000,
                "MCP stdio server exited (EOF)" . _mcp_stdio_stderr_suffix($server)
            );
        }
        $server->{_stdio_buf} .= $chunk;
    }
    return undef;
}

sub _mcp_stdio_wait_response {
    my ($server, $req_id, $timeout) = @_;
    my $deadline = _mcp_stdio_now() + $timeout;

    while (1) {
        my $matched = _mcp_stdio_process_buffered_lines($server, $req_id);
        return $matched if defined $matched;

        if (defined &check_interrupt && check_interrupt()) {
            mcp_stdio_close($server);
            die_if_interrupted() if defined &die_if_interrupted;
            return _mcp_stdio_make_error(-32000, "MCP stdio request interrupted");
        }

        my $remaining = $deadline - _mcp_stdio_now();
        if ($remaining <= 0) {
            return _mcp_stdio_make_error(
                -32000,
                "MCP stdio timeout after ${timeout}s" . _mcp_stdio_stderr_suffix($server)
            );
        }

        my $slice = $remaining < 0.1 ? $remaining : 0.1;
        my $poll_err = _mcp_stdio_poll_once($server, $slice);
        return $poll_err if defined $poll_err;
    }
}

sub mcp_stdio_send {
    my ($server_info, $payload) = @_;
    my $server = _mcp_stdio_resolve_server($server_info);
    return _mcp_stdio_return_error(undef, -32602, "MCP error: missing or invalid server info")
        unless defined $server;

    my ($spawn_ok, $spawn_err) = mcp_stdio_spawn($server);
    return _mcp_stdio_return_error($server, -32000, $spawn_err) unless $spawn_ok;

    my ($json_str, $req_obj, $enc_err) = _mcp_stdio_encode_payload($payload);
    return _mcp_stdio_return_error($server, -32700, $enc_err) if defined $enc_err;

    my ($write_ok, $write_err) = _mcp_stdio_write_line($server->{_stdio_in}, $json_str);
    if (!$write_ok) {
        _mcp_stdio_drain_available_stderr($server);
        my $suffix = _mcp_stdio_stderr_suffix($server);
        mcp_stdio_close($server);
        return _mcp_stdio_return_error($server, -32000, $write_err . $suffix);
    }

    # Notifications (no id) do not expect a JSON-RPC response
    my $has_id = (ref($req_obj) eq 'HASH' && exists $req_obj->{id} && defined $req_obj->{id}) ? 1 : 0;
    if (!$has_id) {
        my $notif_res = { jsonrpc => '2.0', result => {}, _success => 1 };
        $server->{last_error} = undef;
        return wantarray ? ($notif_res, undef) : $notif_res;
    }

    my $timeout = $MCP_TIMEOUT || 20;
    my $res = _mcp_stdio_wait_response($server, $req_obj->{id}, $timeout);

    my $err_str = undef;
    if (!$res->{_success}) {
        my $ev = $res->{error};
        $err_str = ref($ev) eq 'HASH'
            ? ($ev->{message} || (eval { MiniJSON::encode($ev) } || 'Unknown error'))
            : (defined $ev ? "$ev" : 'Unknown error');
    }
    $server->{last_error} = $err_str;
    return wantarray ? ($res, $err_str) : $res;
}

END {
    local $?;
    for my $name (keys %MCP_SERVERS) {
        my $srv = $MCP_SERVERS{$name};
        next unless ref($srv) eq 'HASH';
        next unless defined $srv->{pid} && $srv->{pid} > 0;
        next unless defined $srv->{_stdio_owner_pid} && $srv->{_stdio_owner_pid} == $$;
        mcp_stdio_close($srv);
    }
}

1;
