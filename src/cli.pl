#!/usr/bin/perl
# CLI argument parsing and startup session resolution

sub _decode_cli_utf8 {
    my ($val) = @_;
    return '' unless defined $val;
    return $val if Encode::is_utf8($val);
    my $decoded = eval { decode('UTF-8', $val, FB_DEFAULT) };
    return defined $decoded ? $decoded : $val;
}

sub _consume_cli_value {
    my ($args, $idx_ref, $stop_re) = @_;
    my $next_idx = $$idx_ref + 1;
    if ($next_idx < @$args && defined $args->[$next_idx] && $args->[$next_idx] !~ $stop_re) {
        $$idx_ref = $next_idx;
        return $args->[$next_idx];
    }
    return '';
}

sub parse_cli_args {
    my ($args) = @_;
    $args = \@ARGV unless defined $args;
    my %opts;
    my $i = 0;
    while ($i < @$args) {
        my $arg = $args->[$i];
        if (!defined $arg) {
            $i++;
            next;
        }
        if ($arg eq '-c' || $arg eq '--continue') {
            $opts{continue} = 1;
        }
        elsif ($arg =~ /^--session=(.*)$/) {
            $opts{session} = $1;
        }
        elsif ($arg eq '--session') {
            $opts{session} = _consume_cli_value($args, \$i, qr/^--/);
        }
        elsif ($arg =~ /^(?:-p|--print)=(.*)$/) {
            $opts{prompt} = _decode_cli_utf8($1);
        }
        elsif ($arg eq '-p' || $arg eq '--print') {
            $opts{prompt} = _decode_cli_utf8(_consume_cli_value($args, \$i, qr/^-/));
        }
        elsif ($arg eq '--list-agents') {
            $opts{list_agents} = 1;
        }
        elsif ($arg =~ /^--send=(.*)$/) {
            $opts{send_target}  = $1;
            $opts{send_message} = _decode_cli_utf8(_consume_cli_value($args, \$i, qr/^--/));
        }
        elsif ($arg eq '--send') {
            $opts{send_target}  = _consume_cli_value($args, \$i, qr/^--/);
            $opts{send_message} = _decode_cli_utf8(_consume_cli_value($args, \$i, qr/^--/));
        }
        $i++;
    }
    return \%opts;
}

sub _activate_resumed_session {
    my ($session_id, $opts) = @_;
    return 0 unless defined $session_id && length($session_id) > 0;
    my $loaded = load_session($session_id);
    return 0 unless defined $loaded && ref($loaded) eq 'HASH';

    $CURRENT_SESSION = $loaded;
    get_session_stats($CURRENT_SESSION);
    $opts->{_resumed} = 1 if defined $opts && ref($opts) eq 'HASH';
    return 1;
}

sub _find_latest_cwd_session_id {
    my $cwd = eval { cwd() };
    return undef unless defined $cwd && length($cwd) > 0;
    my $matches = list_sessions({ cwd => $cwd, limit => 1 });
    return undef unless ref($matches) eq 'ARRAY' && @$matches;
    my $id = $matches->[0]{id};
    return (defined $id && length($id) > 0) ? $id : undef;
}

sub init_startup_session {
    my ($opts, $err_fh, $out_fh) = @_;
    $err_fh ||= \*STDERR;
    $out_fh ||= \*STDOUT;

    if (defined $opts && exists $opts->{session} && $opts->{continue}) {
        print $err_fh "--session and -c/--continue cannot be used together.\n";
        return 0;
    }

    if (defined $opts && exists $opts->{session}) {
        my $target_id = $opts->{session};
        if (!defined $target_id || length($target_id) == 0) {
            print $err_fh "No session ID provided.\n";
            return 0;
        }

        my $res = resolve_session_id($target_id);
        if (!$res->{ok}) {
            print $err_fh "$res->{error}\n";
            return 0;
        }

        if (!_activate_resumed_session($res->{id}, $opts)) {
            print $err_fh "Failed to load session '$res->{id}'.\n";
            return 0;
        }
        return 1;
    }

    if (defined $opts && $opts->{continue}) {
        my $latest_id = _find_latest_cwd_session_id();
        return 1 if defined $latest_id && _activate_resumed_session($latest_id, $opts);
    }

    $opts->{_resumed} = 0 if defined $opts && ref($opts) eq 'HASH';
    get_current_session();
    return 1;
}

sub run_prompt_mode {
    my ($prompt, $err_fh) = @_;
    $err_fh ||= \*STDERR;

    if (!defined $prompt || $prompt !~ /\S/) {
        print $err_fh "No prompt provided for -p/--print.\n";
        return 0;
    }

    my $session = get_current_session();
    return execute_user_turn($session, $prompt);
}

1;
