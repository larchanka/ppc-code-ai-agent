# --- Shell execution and web fetch tool implementations ---
my $_has_tools_hires = eval { require Time::HiRes; 1 };
sub _shell_hires_time {
    return $_has_tools_hires ? Time::HiRes::time() : time();
}

sub _kill_process_tree {
    my ($pid) = @_;
    return unless defined $pid && $pid > 0;
    eval { kill('TERM', -$pid) };
    select(undef, undef, undef, 0.05);
    eval { kill('KILL', -$pid) };
    if (kill(0, $pid)) {
        eval { kill('KILL', $pid) };
    }
    waitpid($pid, 0);
}

sub _truncate_output {
    my ($raw, $max_output) = @_;
    return '' unless defined $raw && length($raw);
    my $content;
    if (defined $max_output && $max_output > 0 && length($raw) > $max_output) {
        my $truncated = substr($raw, 0, $max_output);
        eval { $content = decode('UTF-8', $truncated, FB_DEFAULT) };
        $content = $truncated if !defined $content || $@;
        $content .= "\n\n[Output truncated: exceeded $max_output bytes limit. Use specific filters, grep, or head/tail.]";
    } else {
        eval { $content = decode('UTF-8', $raw, FB_DEFAULT) };
        $content = $raw if !defined $content || $@;
    }
    return $content;
}

sub _slurp_temp_output {
    my ($path, $max_output) = @_;
    return '' unless defined $path && -f $path;
    my $raw = '';
    if (open(my $fh, '<', $path)) {
        binmode($fh);
        if (defined $max_output && $max_output > 0) {
            read($fh, $raw, $max_output + 1);
        } else {
            local $/ = undef;
            $raw = <$fh>;
        }
        close $fh;
    }
    unlink $path;
    return _truncate_output($raw, $max_output);
}

sub _execute_shell_fallback {
    my ($command, $timeout, $tmp_out, $max_output) = @_;
    unlink $tmp_out if defined $tmp_out && -f $tmp_out;
    my $output;
    my $timed_out = 0;
    eval {
        local $SIG{ALRM} = sub { $timed_out = 1; die "alarm\n" };
        alarm($timeout);
        $output = `(\n$command\n) 2>&1`;
        alarm(0);
    };
    alarm(0);
    if ($timed_out || ($@ && $@ =~ /alarm/)) {
        my $msg = "Error: command timed out after ${timeout}s.";
        if (defined $output && length($output)) {
            my $truncated = _truncate_output($output, $max_output);
            $msg .= "\nPartial output:\n$truncated";
        }
        return $msg;
    }
    $output = _truncate_output($output, $max_output) if defined $output && length($output);
    return (!defined $output || $output eq '') ? '(no output)' : $output;
}

sub _should_show_shell_timer {
    my ($timer_label) = @_;
    return 0 unless defined $timer_label && $timer_label ne '';
    return 0 unless defined &_is_tty_active && _is_tty_active();
    return (defined &format_running_status) ? 1 : 0;
}

sub _clear_shell_timer {
    my ($printed_timer) = @_;
    return unless $printed_timer && defined &clear_thinking_line;
    print clear_thinking_line();
}

sub _update_shell_timer {
    my ($timer_label, $elapsed, $last_sec, $printed_timer) = @_;
    $elapsed = 1 if $elapsed < 1;
    return ($last_sec, $printed_timer) if $elapsed == $last_sec;
    print "\r\033[K" . format_running_status($timer_label, $elapsed);
    return ($elapsed, 1);
}

sub _wait_forked_child {
    my $opts = (ref($_[0]) eq 'HASH') ? shift @_ : {};
    my ($pid, $timeout_sec, @cleanup_paths) = @_;
    my $start_time  = _shell_hires_time();
    my $timer_label = $opts->{timer_label};
    my $show_timer  = _should_show_shell_timer($timer_label);
    my ($last_sec, $printed_timer) = (-1, 0);
    local $| = $show_timer ? 1 : $|;

    while (1) {
        if (defined &check_interrupt && check_interrupt()) {
            _kill_process_tree($pid);
            unlink $_ for grep { defined $_ && -f $_ } @cleanup_paths;
            _clear_shell_timer($printed_timer);
            die_if_interrupted();
        }
        my $res = waitpid($pid, WNOHANG);
        if ($res == $pid || $res == -1) {
            _clear_shell_timer($printed_timer);
            return (0, $?);
        }
        my $now = _shell_hires_time();
        if ($now - $start_time >= $timeout_sec) {
            _kill_process_tree($pid);
            _clear_shell_timer($printed_timer);
            return (1, -1);
        }
        if ($show_timer) {
            ($last_sec, $printed_timer) = _update_shell_timer(
                $timer_label, int($now - $start_time), $last_sec, $printed_timer
            );
        }
        select(undef, undef, undef, 0.05);
    }
}

sub _execute_shell_command {
    my ($command, $timeout, $max_output) = @_;
    my $tmp_out = _create_secure_tempfile('shell', '.txt');
    my $pid = fork();

    if (!defined $pid) {
        return _execute_shell_fallback($command, $timeout, $tmp_out, $max_output);
    }

    if ($pid == 0) {
        eval { POSIX::setsid() } || eval { setpgrp(0, 0) };
        open(STDIN, '<', '/dev/null');
        open(STDOUT, '>', $tmp_out) or POSIX::_exit(1);
        open(STDERR, '>&STDOUT')    or POSIX::_exit(1);
        exec('/bin/sh', '-c', "(\n$command\n)") or POSIX::_exit(127);
    }

    my ($timed_out) = _wait_forked_child({ timer_label => 'run_shell' }, $pid, $timeout, $tmp_out);

    my $output = _slurp_temp_output($tmp_out, $max_output);

    if ($timed_out) {
        my $msg = "Error: command timed out after ${timeout}s.";
        if (defined $output && length($output)) {
            $msg .= "\nPartial output:\n$output";
        }
        return $msg;
    }

    return (!defined $output || $output eq '') ? '(no output)' : $output;
}

sub _tool_run_shell {
    my ($input) = @_;
    my $command = resolve_command_param($input);
    return "Error: missing required 'command' parameter" unless defined $command;
    return "Cancelled by user." unless confirm_tool("Run this command: $command");
    return '(no output)' if index($command, "\0") >= 0;

    my $env_timeout = env_lookup('CODE_SHELL_TIMEOUT', 'CLAUDE_SHELL_TIMEOUT', 'SHELL_TIMEOUT');
    my $timeout = resolve_timeout_param($input)
        || ($env_timeout ? int($env_timeout) : undef)
        || $SHELL_TIMEOUT;

    my $env_max = env_lookup('CODE_SHELL_MAX_OUTPUT', 'CLAUDE_SHELL_MAX_OUTPUT', 'SHELL_MAX_OUTPUT');
    my $max_output = resolve_max_output_param($input)
        || ($env_max ? int($env_max) : undef)
        || $SHELL_MAX_OUTPUT;

    return _execute_shell_command($command, $timeout, $max_output);
}

sub _tool_fetch_url {
    my ($input) = @_;
    my $url = _first_nonempty_param($input, 'url', 'uri');
    return "Error: missing required 'url' parameter" unless defined $url && length $url;
    return "Error: invalid URL scheme in '$url' (only http:// and https:// are supported)"
        unless $url =~ m{^https?://}i;
    return "Cancelled by user." unless confirm_tool("Fetch URL '$url'?");

    my $timeout = resolve_timeout_param($input) || 15;
    my $env_fetch_max = env_lookup('CODE_FETCH_MAX_OUTPUT', 'CLAUDE_FETCH_MAX_OUTPUT', 'FETCH_MAX_OUTPUT');
    my $max_bytes = resolve_max_output_param($input)
        || ($env_fetch_max ? int($env_fetch_max) : undef)
        || $FETCH_MAX_OUTPUT;

    my $env_curl = env_lookup('CODE_CURL', 'CLAUDE_CURL');
    my $curl_bin = defined $env_curl ? $env_curl : ($CURL || 'curl');
    my $env_cacert = env_lookup('CODE_CACERT', 'CLAUDE_CACERT');
    my $cacert = defined $env_cacert ? $env_cacert
               : ((exists $ENV{CODE_CACERT} || exists $ENV{CLAUDE_CACERT}) ? '' : ($CACERT || ''));

    my $tmp_out = _create_secure_tempfile('fetch-out', '.txt');
    my $tmp_err = _create_secure_tempfile('fetch-err', '.txt');

    my @cmd = (
        quote($curl_bin), '-s', '-S', '--location',
        '--max-redirs', '5',
        '--max-time', int($timeout),
        '-A', quote('ppc-code-agent/1.0'),
    );
    push @cmd, ('--cacert', quote($cacert)) if length($cacert) && -f $cacert;
    push @cmd, quote($url);

    my $cmd_body = join(' ', @cmd);
    my $ret = 0;
    my $pid = fork();
    if (!defined $pid) {
        my $cmd_str = $cmd_body . ' > ' . quote($tmp_out) . ' 2> ' . quote($tmp_err);
        $ret = system($cmd_str);
    } elsif ($pid == 0) {
        eval { POSIX::setsid() } || eval { setpgrp(0, 0) };
        open(STDIN, '<', '/dev/null');
        open(STDOUT, '>', $tmp_out) or POSIX::_exit(1);
        open(STDERR, '>', $tmp_err) or POSIX::_exit(1);
        exec('/bin/sh', '-c', $cmd_body) or POSIX::_exit(127);
    } else {
        (my $timed_out, $ret) = _wait_forked_child($pid, $timeout + 2, $tmp_out, $tmp_err);
        if ($timed_out) {
            unlink $tmp_out if -f $tmp_out;
            unlink $tmp_err if -f $tmp_err;
            return "Error: fetch_url timed out after ${timeout}s.";
        }
    }

    if ($ret != 0) {
        my $stderr = _read_and_unlink($tmp_err);
        _read_and_unlink($tmp_out);
        $stderr =~ s/^\s+|\s+$//g;
        my $code = ($ret == -1) ? 127 : ($ret >> 8);
        return "Error: curl failed (exit code $code): $stderr";
    }

    unlink $tmp_err if -f $tmp_err;

    my $raw = '';
    my $file_size = (-f $tmp_out) ? (-s $tmp_out || 0) : 0;
    my $is_bin = (-f $tmp_out && -B $tmp_out) ? 1 : 0;

    if (open(my $fh, '<', $tmp_out)) {
        binmode($fh);
        read($fh, $raw, $max_bytes + 1);
        close $fh;
    }
    unlink $tmp_out if -f $tmp_out;

    if ($is_bin || index($raw, "\0") >= 0) {
        return "[Binary data received: $file_size bytes. Cannot display in terminal.]";
    }

    my $truncated = 0;
    if (length($raw) > $max_bytes) {
        $raw = substr($raw, 0, $max_bytes);
        $truncated = 1;
    }

    my $content;
    eval { $content = decode('UTF-8', $raw, FB_DEFAULT) };
    $content = $raw if !defined $content || $@;

    if ($truncated) {
        $content .= "\n\n[Output truncated: exceeded $max_bytes bytes limit. Fetch smaller chunks or specific endpoints.]";
    }

    return $content;
}
