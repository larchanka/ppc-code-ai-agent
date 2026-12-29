# src/triggers.pl — External Programmatic Triggers & Agent Runtime Discovery
# Provides /tmp/.code-agent/ runtime registration, inbox messaging, and SIGUSR1 self-pipe.

use strict;
use warnings;
use File::Spec;
use File::Path qw(mkpath);
use Fcntl qw(F_GETFL F_SETFL O_NONBLOCK);
use POSIX ();

my ($TRIG_PIPE_R, $TRIG_PIPE_W);
my $_TRIG_SEQ = 0;
my $_REGISTERED_SID;
my $_REGISTERED_PID;

sub get_runtime_dir {
    my $dir = env_lookup('CODE_RUNTIME_DIR', 'CLAUDE_RUNTIME_DIR');
    return $dir if defined $dir && length($dir);
    return '/tmp/.code-agent';
}

sub _ensure_dir_0700 {
    my ($dir) = @_;
    return 0 unless defined $dir && length($dir);
    unless (-d $dir) {
        eval { File::Path::mkpath($dir, 0, 0700) };
        return 0 if $@ || !-d $dir;
    }
    chmod(0700, $dir);
    return 1;
}

sub get_runtime_run_dir {
    return File::Spec->catdir(get_runtime_dir(), 'run');
}

sub get_runtime_inbox_dir {
    my ($session_id) = @_;
    my $base = File::Spec->catdir(get_runtime_dir(), 'inbox');
    return $base unless defined $session_id && length($session_id);
    return File::Spec->catdir($base, $session_id);
}

sub _is_pid_alive {
    my ($pid) = @_;
    return 0 unless defined $pid && $pid =~ /^\d+$/ && $pid > 0;
    return 1 if kill(0, $pid);
    return ($! == POSIX::ESRCH()) ? 0 : 1;
}

sub register_agent {
    my ($session, $pid) = @_;
    return 0 unless defined $session && ref($session) eq 'HASH';
    my $sid = $session->{id};
    return 0 unless is_valid_session_id($sid);
    $pid = $$ unless defined $pid;

    my $rt_dir    = get_runtime_dir();
    my $run_dir   = get_runtime_run_dir();
    my $inbox_dir = get_runtime_inbox_dir($sid);

    return 0 unless _ensure_dir_0700($rt_dir);
    return 0 unless _ensure_dir_0700($run_dir);
    return 0 unless _ensure_dir_0700(get_runtime_inbox_dir());
    return 0 unless _ensure_dir_0700($inbox_dir);

    my $record = {
        session_id => $sid,
        pid        => int($pid),
        cwd        => defined $session->{cwd} ? $session->{cwd} : '',
        title      => defined $session->{title} ? $session->{title} : '',
        provider   => defined $session->{provider} ? $session->{provider} : '',
        model      => defined $session->{model} ? $session->{model} : '',
        started_at => time(),
    };
    my $path = File::Spec->catfile($run_dir, "$sid.json");
    my $ok = atomic_write_file($path, MiniJSON::encode($record) . "\n", 0600);
    if ($ok && int($pid) == int($$)) {
        $_REGISTERED_SID = $sid;
        $_REGISTERED_PID = int($$);
    }
    return $ok;
}

sub unregister_agent {
    my ($session_id, $pid) = @_;
    return 0 unless is_valid_session_id($session_id);
    $pid = $$ unless defined $pid;

    my $path = File::Spec->catfile(get_runtime_run_dir(), "$session_id.json");
    return 0 unless -f $path;

    my $raw  = _read_file_utf8($path);
    my $data = defined $raw ? eval { MiniJSON::decode($raw) } : undef;
    if (ref($data) eq 'HASH' && defined $data->{pid} && int($data->{pid}) != int($pid)) {
        return 0;
    }
    return unlink($path) ? 1 : 0;
}

sub list_running_agents {
    my $run_dir = get_runtime_run_dir();
    return [] unless -d $run_dir;

    opendir(my $dh, $run_dir) or return [];
    my @files = sort grep { /\.json$/ && -f File::Spec->catfile($run_dir, $_) } readdir($dh);
    closedir($dh);

    my @agents;
    for my $f (@files) {
        (my $sid = $f) =~ s/\.json$//;
        my $data = _load_live_agent_record($sid);
        push @agents, $data if $data;
    }
    return \@agents;
}

sub _set_nonblock {
    my ($fh) = @_;
    return 0 unless defined $fh;
    my $flags = fcntl($fh, F_GETFL, 0);
    return 0 unless defined $flags;
    return fcntl($fh, F_SETFL, $flags | O_NONBLOCK) ? 1 : 0;
}

sub init_trigger_signal {
    if (!defined $TRIG_PIPE_R || !defined $TRIG_PIPE_W) {
        pipe($TRIG_PIPE_R, $TRIG_PIPE_W) or return 0;
        _set_nonblock($TRIG_PIPE_R);
        _set_nonblock($TRIG_PIPE_W);
    }
    if (exists $SIG{USR1}) {
        $SIG{USR1} = sub {
            local $!;
            syswrite($TRIG_PIPE_W, '1', 1) if defined $TRIG_PIPE_W;
        };
    }
    return 1;
}

sub trigger_pipe_read_fh {
    return $TRIG_PIPE_R;
}

sub drain_trigger_pipe {
    return unless defined $TRIG_PIPE_R;
    my $buf;
    while (1) {
        my $n = sysread($TRIG_PIPE_R, $buf, 256);
        last unless defined $n && $n > 0;
    }
}

sub _load_live_agent_record {
    my ($session_id) = @_;
    return undef unless is_valid_session_id($session_id);
    my $path = File::Spec->catfile(get_runtime_run_dir(), "$session_id.json");
    return undef unless -f $path;
    my $raw  = _read_file_utf8($path);
    my $data = defined $raw ? eval { MiniJSON::decode($raw) } : undef;
    if (ref($data) ne 'HASH' || !_is_pid_alive($data->{pid})) {
        unlink($path);
        return undef;
    }
    return $data;
}

sub send_agent_trigger {
    my ($target_session_id, $message, $sender_id) = @_;
    return (0, 'Invalid target session ID.') unless is_valid_session_id($target_session_id);
    return (0, 'Trigger message cannot be empty.') unless defined $message && $message =~ /\S/;

    my $target = _load_live_agent_record($target_session_id);
    return (0, "Agent '$target_session_id' is not running or not found.") unless $target;

    my $inbox_dir = get_runtime_inbox_dir($target_session_id);
    return (0, "Cannot create inbox directory '$inbox_dir'.") unless _ensure_dir_0700($inbox_dir);

    $sender_id = $ENV{CODE_AGENT_ID} unless defined $sender_id && length($sender_id);
    $sender_id = '' unless defined $sender_id;

    $_TRIG_SEQ = ($_TRIG_SEQ + 1) % 1000000;
    my $now  = time();
    my $name = sprintf("%012d-%06d-%06d.json", $now, $$, $_TRIG_SEQ);
    my $path = File::Spec->catfile($inbox_dir, $name);

    my $payload = {
        from       => $sender_id,
        from_pid   => int($$),
        prompt     => $message,
        created_at => $now,
    };
    unless (atomic_write_file($path, MiniJSON::encode($payload) . "\n", 0600)) {
        return (0, "Failed to write trigger message to '$path'.");
    }

    my $target_pid = int($target->{pid});
    if (!kill('USR1', $target_pid)) {
        return wantarray ? (0, "Delivered to inbox, but failed to signal PID $target_pid: $!") : 0;
    }
    return wantarray ? (1, undef) : 1;
}

sub dequeue_next_trigger {
    my ($session_id) = @_;
    return undef unless is_valid_session_id($session_id);
    my $inbox_dir = get_runtime_inbox_dir($session_id);
    return undef unless -d $inbox_dir;

    opendir(my $dh, $inbox_dir) or return undef;
    my @files = sort grep { /\.json$/ && -f File::Spec->catfile($inbox_dir, $_) } readdir($dh);
    closedir($dh);

    for my $f (@files) {
        my $path = File::Spec->catfile($inbox_dir, $f);
        my $raw  = _read_file_utf8($path);
        unlink($path);
        my $data = defined $raw ? eval { MiniJSON::decode($raw) } : undef;
        next unless ref($data) eq 'HASH' && defined $data->{prompt} && $data->{prompt} =~ /\S/;
        return $data;
    }
    return undef;
}

sub get_active_trigger_session_id {
    return (defined $CURRENT_SESSION && ref($CURRENT_SESSION) eq 'HASH')
        ? $CURRENT_SESSION->{id}
        : undef;
}

sub _try_accept_editor_trigger {
    my ($st) = @_;
    drain_trigger_pipe();
    return 0 unless defined $st && $st->{buf} eq '';
    my $sid = get_active_trigger_session_id();
    return 0 unless defined $sid;
    my $trig = dequeue_next_trigger($sid);
    return 0 unless defined $trig;
    $st->{triggered_prompt} = $trig->{prompt};
    return 1;
}

sub sync_agent_identity {
    my ($session, $interactive) = @_;
    return unless defined $session && ref($session) eq 'HASH' && defined $session->{id};
    $ENV{CODE_AGENT_ID} = $session->{id};
    $interactive = (defined $_REGISTERED_PID && $$ == $_REGISTERED_PID) ? 1 : 0 unless defined $interactive;
    if ($interactive) {
        if (defined $_REGISTERED_SID && $_REGISTERED_SID ne $session->{id}) {
            cleanup_agent_registration();
        }
        init_trigger_signal();
        register_agent($session, $$);
    }
}

sub cleanup_agent_registration {
    return unless defined $_REGISTERED_SID && defined $_REGISTERED_PID && $$ == $_REGISTERED_PID;
    unregister_agent($_REGISTERED_SID, $_REGISTERED_PID);
    $_REGISTERED_SID = undef;
    $_REGISTERED_PID = undef;
}

END { cleanup_agent_registration(); }

sub drain_pending_trigger_for_repl {
    drain_trigger_pipe();
    my $sid = get_active_trigger_session_id();
    return undef unless defined $sid;
    my $trig = dequeue_next_trigger($sid);
    return undef unless defined $trig;
    print "\n", $COLOR_MODEL, "> [trigger] ", $trig->{prompt}, $COLOR_RESET, "\n";
    return $trig->{prompt};
}

sub read_repl_input {
    my $queued = drain_pending_trigger_for_repl();
    return ($queued, 1) if defined $queued;
    return read_line_interactive("\n> ", 1, $COLOR_MODEL, 1);
}

sub run_list_agents_cli {
    my ($out_fh) = @_;
    $out_fh ||= \*STDOUT;
    my $agents = list_running_agents();
    if (!@$agents) {
        print $out_fh "No running agents.\n";
        return 1;
    }
    for my $a (@$agents) {
        my $title = (defined $a->{title} && length($a->{title})) ? $a->{title} : '-';
        my $cwd   = defined $a->{cwd} ? $a->{cwd} : '';
        print $out_fh sprintf("%s\tpid=%s\tcwd=%s\ttitle=%s\n", $a->{session_id}, $a->{pid}, $cwd, $title);
    }
    return 1;
}

sub run_send_agent_cli {
    my ($target_id, $message, $out_fh, $err_fh) = @_;
    $out_fh ||= \*STDOUT;
    $err_fh ||= \*STDERR;
    my ($ok, $err) = send_agent_trigger($target_id, $message);
    if (!$ok) {
        print $err_fh "$err\n";
        return 0;
    }
    print $out_fh "Sent trigger to $target_id.\n";
    return 1;
}

sub handle_trigger_cli_if_requested {
    my ($argv) = @_;
    my $opts = parse_cli_args($argv);
    if ($opts->{list_agents}) {
        exit(run_list_agents_cli() ? 0 : 1);
    }
    if (exists $opts->{send_target}) {
        exit(run_send_agent_cli($opts->{send_target}, $opts->{send_message}) ? 0 : 1);
    }
}

1;
