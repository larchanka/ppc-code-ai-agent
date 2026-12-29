#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use File::Spec;
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL}   = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

our $CURRENT_SESSION;

# Slice 1: Runtime directory (0700), agent registration, stale PID pruning, unregister
subtest 'runtime discovery, registration, and stale pruning' => sub {
    my $rt_dir = tempdir(CLEANUP => 1);
    my $custom_rt = File::Spec->catdir($rt_dir, 'runtime');
    local $ENV{CODE_RUNTIME_DIR} = $custom_rt;

    is(get_runtime_dir(), $custom_rt, 'get_runtime_dir respects CODE_RUNTIME_DIR');

    my $sess = {
        id    => '0409-a1b2',
        cwd   => '/tmp/proj',
        title => 'Test Agent',
    };
    my $ok = register_agent($sess, $$);
    ok($ok, 'register_agent succeeds');

    my $mode = (stat($custom_rt))[2] & 0777;
    is($mode, 0700, 'runtime directory created with 0700 permissions');

    my $run_file = File::Spec->catfile($custom_rt, 'run', '0409-a1b2.json');
    ok(-f $run_file, 'registration file created in run/<session_id>.json');
    ok(-d File::Spec->catdir($custom_rt, 'inbox', '0409-a1b2'), 'inbox directory created for session');

    # Write a stale registration with a dead PID
    my $stale_file = File::Spec->catfile($custom_rt, 'run', '0409-dead.json');
    atomic_write_file($stale_file, MiniJSON::encode({
        session_id => '0409-dead',
        pid        => 9999999,
        cwd        => '/tmp/dead',
        title      => 'Dead Agent',
    }), 0600);
    ok(-f $stale_file, 'stale registration file exists before listing');

    my $agents = list_running_agents();
    is(scalar(@$agents), 1, 'list_running_agents prunes dead PID and returns only live agent');
    is($agents->[0]{session_id}, '0409-a1b2', 'live agent session_id matches');
    is($agents->[0]{pid}, $$, 'live agent pid matches');
    is($agents->[0]{cwd}, '/tmp/proj', 'live agent cwd matches');
    is($agents->[0]{title}, 'Test Agent', 'live agent title matches');
    ok(!-f $stale_file, 'stale registration file was pruned from disk');

    # Unregister with mismatched PID should not delete live registration
    unregister_agent('0409-a1b2', $$ + 1);
    ok(-f $run_file, 'unregister_agent with different PID preserves registration');

    # Unregister with matching PID removes registration
    unregister_agent('0409-a1b2', $$);
    ok(!-f $run_file, 'unregister_agent with matching PID removes registration');
};

# Slice 2: Inbox delivery, SIGUSR1 self-pipe, FIFO dequeue
subtest 'inbox delivery, SIGUSR1 self-pipe, and FIFO dequeue' => sub {
    my $rt_dir = tempdir(CLEANUP => 1);
    local $ENV{CODE_RUNTIME_DIR} = File::Spec->catdir($rt_dir, 'runtime');

    init_trigger_signal();
    my $pipe_r = trigger_pipe_read_fh();
    ok(defined $pipe_r, 'trigger_pipe_read_fh returns a filehandle');
    drain_trigger_pipe();

    my $sess = { id => '0409-rx01', cwd => '/tmp/rx', title => 'Receiver' };
    ok(register_agent($sess, $$), 'registered receiver agent');

    # Sending to non-existent agent fails cleanly
    my ($fail_ok, $fail_err) = send_agent_trigger('0409-nope', 'hello');
    ok(!$fail_ok, 'send_agent_trigger fails for unknown session');
    like($fail_err, qr/not found|not running/i, 'error explains target not found');

    # Sending empty prompt fails cleanly
    my ($empty_ok, $empty_err) = send_agent_trigger('0409-rx01', '   ');
    ok(!$empty_ok, 'send_agent_trigger rejects empty message');

    # Send two triggers (with UTF-8)
    my ($ok1, $err1) = send_agent_trigger('0409-rx01', "First task \x{2713}", '0409-tx01');
    ok($ok1, 'first send_agent_trigger succeeded') or diag($err1);
    my ($ok2, $err2) = send_agent_trigger('0409-rx01', 'Second task', '0409-tx01');
    ok($ok2, 'second send_agent_trigger succeeded') or diag($err2);

    # Self-pipe should be readable via select()
    my $rin = '';
    vec($rin, fileno($pipe_r), 1) = 1;
    my $nfound = select($rin, undef, undef, 0.2);
    ok($nfound > 0 && vec($rin, fileno($pipe_r), 1), 'SIGUSR1 wrote to self-pipe');

    drain_trigger_pipe();
    $rin = '';
    vec($rin, fileno($pipe_r), 1) = 1;
    $nfound = select($rin, undef, undef, 0.02);
    is($nfound, 0, 'drain_trigger_pipe clears self-pipe readiness');

    # Dequeue in FIFO order
    my $t1 = dequeue_next_trigger('0409-rx01');
    is(ref($t1), 'HASH', 'first dequeue returns hash');
    is($t1->{prompt}, "First task \x{2713}", 'first trigger prompt preserves UTF-8');
    is($t1->{from}, '0409-tx01', 'first trigger sender matches');

    my $t2 = dequeue_next_trigger('0409-rx01');
    is(ref($t2), 'HASH', 'second dequeue returns hash');
    is($t2->{prompt}, 'Second task', 'second trigger prompt matches');

    my $t3 = dequeue_next_trigger('0409-rx01');
    is($t3, undef, 'third dequeue returns undef when inbox empty');

    unregister_agent('0409-rx01', $$);
};

# Slice 3: read_line_interactive wakes up on SIGUSR1 via select()
subtest 'read_line_interactive trigger wakeup and mid-typing deferral' => sub {
    my $rt_dir = tempdir(CLEANUP => 1);
    local $ENV{CODE_RUNTIME_DIR} = File::Spec->catdir($rt_dir, 'runtime');

    my $bin_dir = tempdir(CLEANUP => 1);
    my $stty_script = File::Spec->catfile($bin_dir, 'stty');
    open my $sfh, '>', $stty_script or die "Cannot create fake stty: $!";
    print $sfh "#!/usr/bin/perl\nexit 0;\n";
    close $sfh;
    chmod 0755, $stty_script;
    local $ENV{PATH} = "$bin_dir:$ENV{PATH}";

    init_trigger_signal();
    drain_trigger_pipe();

    my $sess = { id => '0409-ed01', cwd => '/tmp/ed', title => 'Editor' };
    local $main::CURRENT_SESSION = $sess;
    ok(register_agent($sess, $$), 'registered editor agent');

    # Case A: Idle at > prompt (empty buffer) -> wakes up immediately on SIGUSR1
    {
        pipe(my $in_r, my $in_w) or die "pipe: $!";
        my $parent_pid = $$;
        my $child = fork();
        die "fork: $!" unless defined $child;
        if ($child == 0) {
            close $in_r;
            close $in_w;
            select(undef, undef, undef, 0.05);
            send_agent_trigger('0409-ed01', 'Wake up prompt', '0409-tx01');
            exit 0;
        }

        my $out_buf = '';
        open my $out_fh, '>', \$out_buf or die "mem fh: $!";
        local *STDIN  = $in_r;
        local *STDOUT = $out_fh;

        local $SIG{ALRM} = sub { die "timeout waiting for trigger wakeup\n" };
        alarm(3);
        my ($line, $is_trig) = eval { read_line_interactive("\n> ", 1, '', 1) };
        my $err = $@;
        alarm(0);
        close $out_fh;
        close $in_r;
        close $in_w;
        waitpid($child, 0);

        is($err, '', 'read_line_interactive did not time out') or diag($err);
        is($line, 'Wake up prompt', 'idle read_line_interactive returns triggered prompt');
        is($is_trig, 1, 'read_line_interactive flags result as trigger in list context');
        like($out_buf, qr/> \[trigger\] Wake up prompt/, 'prints > [trigger] <prompt>');
    }

    # Case B: Mid-typing (non-empty buffer) -> defers trigger, finishes user line
    {
        pipe(my $in_r, my $in_w) or die "pipe: $!";
        my $child = fork();
        die "fork: $!" unless defined $child;
        if ($child == 0) {
            close $in_r;
            syswrite($in_w, 'hel');
            select(undef, undef, undef, 0.05);
            send_agent_trigger('0409-ed01', 'Queued while typing', '0409-tx01');
            select(undef, undef, undef, 0.05);
            syswrite($in_w, "lo\n");
            close $in_w;
            exit 0;
        }
        close $in_w;

        my $out_buf = '';
        open my $out_fh, '>', \$out_buf or die "mem fh: $!";
        local *STDIN  = $in_r;
        local *STDOUT = $out_fh;

        my ($line, $is_trig) = read_line_interactive("\n> ", 1, '', 1);
        close $out_fh;
        close $in_r;
        waitpid($child, 0);

        is($line, 'hello', 'mid-typing user input completes uninterrupted');
        is($is_trig, 0, 'user input is not flagged as trigger');
        unlike($out_buf, qr/\[trigger\]/, 'trigger not printed mid-typing');

        my $queued = dequeue_next_trigger('0409-ed01');
        is(ref($queued), 'HASH', 'trigger remained queued in inbox');
        is($queued->{prompt}, 'Queued while typing', 'queued trigger prompt preserved');
    }

    unregister_agent('0409-ed01', $$);
};

# Slice 4: CLI --list-agents and --send, plus CODE_AGENT_ID and no-slash-command behavior
subtest 'CLI --list-agents and --send subprocesses' => sub {
    my $rt_dir = tempdir(CLEANUP => 1);
    local $ENV{CODE_RUNTIME_DIR} = File::Spec->catdir($rt_dir, 'runtime');

    my $opts_list = parse_cli_args(['--list-agents']);
    ok($opts_list->{list_agents}, 'parse_cli_args recognizes --list-agents');

    my $opts_send = parse_cli_args(['--send', '0409-ab12', 'Run tests']);
    is($opts_send->{send_target}, '0409-ab12', 'parse_cli_args extracts --send target');
    is($opts_send->{send_message}, 'Run tests', 'parse_cli_args extracts --send message');

    my $sess = { id => '0409-cli1', cwd => '/tmp/cli', title => 'CLI Target' };
    ok(register_agent($sess, $$), 'registered target for CLI test');

    my $list_out = `$^X "$root_dir/code-agent.pl" --list-agents 2>&1`;
    is($? >> 8, 0, '--list-agents exits 0');
    like($list_out, qr/0409-cli1/, '--list-agents output includes session_id');
    like($list_out, qr/CLI Target/, '--list-agents output includes title');

    local $SIG{USR1} = sub {};
    my $send_out = `$^X "$root_dir/code-agent.pl" --send 0409-cli1 "Check status" 2>&1`;
    is($? >> 8, 0, '--send exits 0');
    like($send_out, qr/0409-cli1/, '--send confirms delivery');

    my $trig = dequeue_next_trigger('0409-cli1');
    is(ref($trig), 'HASH', 'CLI --send wrote trigger to inbox');
    is($trig->{prompt}, 'Check status', 'CLI --send prompt matches');

    unregister_agent('0409-cli1', $$);
};

# Slice 5: Default runtime dir, CODE_AGENT_ID sync, queued drain format, and @HISTORY isolation
subtest 'CODE_AGENT_ID, queued drain formatting, and history isolation' => sub {
    {
        local $ENV{CODE_RUNTIME_DIR};
        local $ENV{CLAUDE_RUNTIME_DIR};
        delete $ENV{CODE_RUNTIME_DIR};
        delete $ENV{CLAUDE_RUNTIME_DIR};
        is(get_runtime_dir(), '/tmp/.code-agent', 'get_runtime_dir defaults to /tmp/.code-agent');
    }

    my $rt_dir = tempdir(CLEANUP => 1);
    local $ENV{CODE_RUNTIME_DIR} = File::Spec->catdir($rt_dir, 'runtime');
    local $ENV{CODE_AGENT_ID};

    my $s1 = { id => '0409-id01', cwd => '/tmp/s1', title => 'S1' };
    my $s2 = { id => '0409-id02', cwd => '/tmp/s2', title => 'S2' };
    sync_agent_identity($s1, 1);
    is($ENV{CODE_AGENT_ID}, '0409-id01', 'sync_agent_identity exports CODE_AGENT_ID');
    ok(-f File::Spec->catfile($ENV{CODE_RUNTIME_DIR}, 'run', '0409-id01.json'), 's1 registered');

    sync_agent_identity($s2);
    is($ENV{CODE_AGENT_ID}, '0409-id02', 'sync_agent_identity updates CODE_AGENT_ID on switch');
    ok(!-f File::Spec->catfile($ENV{CODE_RUNTIME_DIR}, 'run', '0409-id01.json'), 's1 unregistered on switch');
    ok(-f File::Spec->catfile($ENV{CODE_RUNTIME_DIR}, 'run', '0409-id02.json'), 's2 registered on switch');

    # Queued drain format with /exit (must return raw /exit, not interpret slash command)
    local $main::CURRENT_SESSION = $s2;
    my ($q_ok, $q_err) = send_agent_trigger('0409-id02', '/exit', '0409-tx01');
    ok($q_ok, 'queued /exit trigger') or diag($q_err);
    my $out_buf = '';
    open my $out_fh, '>', \$out_buf or die "mem fh: $!";
    my $drained;
    {
        local *STDOUT = $out_fh;
        $drained = drain_pending_trigger_for_repl();
    }
    close $out_fh;
    is($drained, '/exit', 'drain_pending_trigger_for_repl returns /exit verbatim');
    like($out_buf, qr/\n.*> \[trigger\] \/exit/, 'drain_pending_trigger_for_repl prints > [trigger] /exit');

    # History isolation: Up arrow after triggered prompt must not recall 'Wake up prompt'
    my $bin_dir = tempdir(CLEANUP => 1);
    my $stty_script = File::Spec->catfile($bin_dir, 'stty');
    open my $sfh, '>', $stty_script or die "stty: $!";
    print $sfh "#!/usr/bin/perl\nexit 0;\n";
    close $sfh;
    chmod 0755, $stty_script;
    local $ENV{PATH} = "$bin_dir:$ENV{PATH}";

    pipe(my $in_r, my $in_w) or die "pipe: $!";
    syswrite($in_w, "\x1b[A\n");
    close $in_w;
    my $hist_out = '';
    open my $hout_fh, '>', \$hist_out or die "mem fh: $!";
    local *STDIN  = $in_r;
    local *STDOUT = $hout_fh;
    my ($up_line, $up_trig) = read_line_interactive("\n> ", 1, '', 0);
    close $hout_fh;
    close $in_r;
    isnt($up_line, 'Wake up prompt', 'triggered prompt was not pushed into @HISTORY');
    is($up_trig, 0, 'normal line not flagged as trigger');

    cleanup_agent_registration();
    ok(!-f File::Spec->catfile($ENV{CODE_RUNTIME_DIR}, 'run', '0409-id02.json'), 'cleanup_agent_registration removes file');
};

done_testing();
