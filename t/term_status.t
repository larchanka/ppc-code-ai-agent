#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);
use File::Temp qw(tempdir);
use Encode ();
use MIME::Base64 ();

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL}   = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

# Ensure clean baseline environment for each test block
delete $ENV{CODE_TERM_STATUS};
delete $ENV{CODE_TEST_TTY};

# Helper to capture OSC 7501 output into a scalar buffer
sub with_captured_term_status {
    my ($code) = @_;
    my $buf = '';
    open my $fh, '>', \$buf or die "Cannot open scalar fh: $!";
    term_status_set_output($fh);
    $code->(\$buf);
    term_status_set_output(undef);
    close $fh;
    return $buf;
}

# 1. Default OFF behavior when CODE_TERM_STATUS is unset
{
    local $ENV{CODE_TERM_STATUS};
    delete $ENV{CODE_TERM_STATUS};
    local $ENV{CODE_TEST_TTY} = 1;
    local $ENV{TERM} = 'xterm-256color';
    term_status_set_headless(0);

    is(term_status_enabled(), 0, 'term_status_enabled is 0 by default when CODE_TERM_STATUS is unset');

    my $out = with_captured_term_status(sub {
        is(term_status_idle(), 0, 'term_status_idle returns 0 when disabled');
        is(term_status_working('Busy'), 0, 'term_status_working returns 0 when disabled');
        is(term_status_blocked('permission', 'Allow?'), 0, 'term_status_blocked returns 0 when disabled');
        is(term_status_done(), 0, 'term_status_done returns 0 when disabled');
        is(term_status_error('Boom'), 0, 'term_status_error returns 0 when disabled');
        is(term_status_clear(), 0, 'term_status_clear returns 0 when disabled');
    });

    is($out, '', 'zero bytes emitted when CODE_TERM_STATUS is unset');
    is(term_status_state(), '', 'term_status_state remains empty when disabled');
}

# 2. Gating: truthy and falsy CODE_TERM_STATUS values
{
    local $ENV{CODE_TEST_TTY} = 1;
    local $ENV{TERM} = 'xterm-256color';
    term_status_set_headless(0);

    for my $val ('1', 'true', 'yes', 'on', 'TRUE', 'On', 'YeS') {
        local $ENV{CODE_TERM_STATUS} = $val;
        is(term_status_enabled(), 1, "CODE_TERM_STATUS=$val enables term_status");
    }

    for my $val ('0', 'false', 'no', 'off', 'FALSE', 'Off', '', 'maybe', '2') {
        local $ENV{CODE_TERM_STATUS} = $val;
        is(term_status_enabled(), 0, "CODE_TERM_STATUS='$val' disables term_status");
    }
}

# 3. Gating: TERM=dumb, headless mode, non-TTY, and owner PID mismatch
{
    local $ENV{CODE_TERM_STATUS} = '1';
    local $ENV{CODE_TEST_TTY} = 1;
    local $ENV{TERM} = 'xterm-256color';
    term_status_set_headless(0);

    is(term_status_enabled(), 1, 'baseline enabled with TTY, non-dumb TERM, non-headless');

    {
        local $ENV{TERM} = 'dumb';
        is(term_status_enabled(), 0, 'TERM=dumb disables term_status');
        my $out = with_captured_term_status(sub { term_status_idle(); });
        is($out, '', 'zero bytes emitted when TERM=dumb');
    }

    {
        term_status_set_headless(1);
        is(term_status_enabled(), 0, 'headless mode disables term_status');
        my $out = with_captured_term_status(sub { term_status_working(); });
        is($out, '', 'zero bytes emitted when headless');
        term_status_set_headless(0);
    }

    {
        local $ENV{CODE_TEST_TTY} = 0;
        is(term_status_enabled(), 0, 'non-TTY (CODE_TEST_TTY=0) disables term_status');
        my $out = with_captured_term_status(sub { term_status_idle(); });
        is($out, '', 'zero bytes emitted when not a TTY');
    }

    {
        local $main::TERM_STATUS_OWNER_PID = $$ + 1;
        is(term_status_enabled(), 0, 'mismatched owner PID disables term_status');
    }
}

# 4. format_osc_7501 exact sequences, states, kind, and base64 msg
{
    is(format_osc_7501(undef), '', 'format_osc_7501(undef) returns empty string');
    is(format_osc_7501(''), '', 'format_osc_7501("") returns empty string');

    is(
        format_osc_7501('idle'),
        "\x1b]7501;state=idle:app=code-agent\x1b\\",
        'idle sequence matches OSC 7501 format with ST terminator'
    );
    is(
        format_osc_7501('working'),
        "\x1b]7501;state=working:app=code-agent\x1b\\",
        'working sequence matches OSC 7501 format'
    );
    is(
        format_osc_7501('done'),
        "\x1b]7501;state=done:app=code-agent\x1b\\",
        'done sequence matches OSC 7501 format'
    );
    is(
        format_osc_7501('error'),
        "\x1b]7501;state=error:app=code-agent\x1b\\",
        'error sequence matches OSC 7501 format'
    );
    is(
        format_osc_7501('clear'),
        "\x1b]7501;state=clear:app=code-agent\x1b\\",
        'clear sequence matches OSC 7501 format'
    );

    is(
        format_osc_7501('blocked', kind => 'permission'),
        "\x1b]7501;state=blocked:app=code-agent:kind=permission\x1b\\",
        'blocked with kind=permission matches OSC 7501 format'
    );
    is(
        format_osc_7501('blocked', kind => 'question'),
        "\x1b]7501;state=blocked:app=code-agent:kind=question\x1b\\",
        'blocked with kind=question matches OSC 7501 format'
    );

    # Known-good base64 literal for "Running ls" -> "UnVubmluZyBscw=="
    is(
        format_osc_7501('working', msg => 'Running ls'),
        "\x1b]7501;state=working:app=code-agent:msg=UnVubmluZyBscw==\x1b\\",
        'ASCII msg is base64-encoded without newlines'
    );

    # Control characters & whitespace sanitization: "\x00\n  Running\r\nls \x1b " -> "Running ls"
    is(
        format_osc_7501('working', msg => "\x00\n  Running\r\nls \x1b "),
        "\x1b]7501;state=working:app=code-agent:msg=UnVubmluZyBscw==\x1b\\",
        'control characters and surrounding whitespace are sanitized before base64'
    );

    # Whitespace/control-only msg omits msg=
    is(
        format_osc_7501('idle', msg => " \n\t\x1b "),
        "\x1b]7501;state=idle:app=code-agent\x1b\\",
        'whitespace-only msg omits msg= pair'
    );

    # Truncation at 120 chars
    my $long_msg = 'a' x 150;
    my $seq_long = format_osc_7501('working', msg => $long_msg);
    like($seq_long, qr/^\x1b\]7501;state=working:app=code-agent:msg=([A-Za-z0-9+\/=]+)\x1b\\$/, 'long msg produces valid base64');
    if ($seq_long =~ /:msg=([A-Za-z0-9+\/=]+)/) {
        my $decoded = MIME::Base64::decode_base64($1);
        is(length($decoded), 120, 'msg is truncated to 120 characters before base64 encoding');
        is($decoded, 'a' x 120, 'truncated msg preserves leading 120 characters');
    }

    # UTF-8 wide characters (decoded Perl character string)
    my $utf8_bytes = "Caf\xc3\xa9 \xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e";
    my $wide_str   = Encode::decode('UTF-8', $utf8_bytes);
    ok(Encode::is_utf8($wide_str), 'test input is a wide UTF-8 string');
    my $seq_utf8 = format_osc_7501('blocked', kind => 'question', msg => $wide_str);
    like($seq_utf8, qr/^\x1b\]7501;state=blocked:app=code-agent:kind=question:msg=([A-Za-z0-9+\/=]+)\x1b\\$/, 'UTF-8 msg produces valid OSC 7501 sequence');
    if ($seq_utf8 =~ /:msg=([A-Za-z0-9+\/=]+)/) {
        my $decoded_bytes = MIME::Base64::decode_base64($1);
        is($decoded_bytes, $utf8_bytes, 'base64-decoded UTF-8 msg matches original UTF-8 byte sequence');
    }
}

# 5. term_status_set and convenience helpers emit & track state
{
    local $ENV{CODE_TERM_STATUS} = 'on';
    local $ENV{CODE_TEST_TTY}    = 1;
    local $ENV{TERM}             = 'xterm-256color';
    term_status_set_headless(0);

    my $out = with_captured_term_status(sub {
        ok(term_status_idle(), 'term_status_idle returns 1');
        is(term_status_state(), 'idle', 'state is idle');

        ok(term_status_working('Running ls'), 'term_status_working returns 1');
        is(term_status_state(), 'working', 'state is working');

        ok(term_status_blocked('permission', 'Write file?'), 'term_status_blocked(permission) returns 1');
        is(term_status_state(), 'blocked', 'state is blocked');

        ok(term_status_blocked('question', 'Proceed?'), 'term_status_blocked(question) returns 1');
        is(term_status_state(), 'blocked', 'state remains blocked');

        ok(term_status_done(), 'term_status_done returns 1');
        is(term_status_state(), 'done', 'state is done');

        ok(term_status_error('Failed'), 'term_status_error returns 1');
        is(term_status_state(), 'error', 'state is error');

        ok(term_status_clear(), 'term_status_clear returns 1');
        is(term_status_state(), '', 'state is cleared to empty string');
    });

    my @seqs = split(/(?<=\x1b\\)/, $out);
    is(scalar(@seqs), 7, 'emitted exactly 7 OSC 7501 sequences');
    is($seqs[0], "\x1b]7501;state=idle:app=code-agent\x1b\\", '1st sequence is idle');
    is($seqs[1], "\x1b]7501;state=working:app=code-agent:msg=UnVubmluZyBscw==\x1b\\", '2nd sequence is working with msg');
    like($seqs[2], qr/^\x1b\]7501;state=blocked:app=code-agent:kind=permission:msg=[A-Za-z0-9+\/=]+\x1b\\$/, '3rd sequence is blocked permission');
    like($seqs[3], qr/^\x1b\]7501;state=blocked:app=code-agent:kind=question:msg=[A-Za-z0-9+\/=]+\x1b\\$/, '4th sequence is blocked question');
    is($seqs[4], "\x1b]7501;state=done:app=code-agent\x1b\\", '5th sequence is done');
    like($seqs[5], qr/^\x1b\]7501;state=error:app=code-agent:msg=[A-Za-z0-9+\/=]+\x1b\\$/, '6th sequence is error');
    is($seqs[6], "\x1b]7501;state=clear:app=code-agent\x1b\\", '7th sequence is clear');
}

# 6. Forked child PID isolation: child exit must NOT trigger parent's END clear
{
    my $tmp = tempdir(CLEANUP => 1);
    my $out_file = "$tmp/fork_status.log";

    local $ENV{CODE_TERM_STATUS} = '1';
    local $ENV{CODE_TEST_TTY}    = 1;
    local $ENV{TERM}             = 'xterm-256color';
    term_status_set_headless(0);

    open my $fh, '>', $out_file or die "Cannot open $out_file: $!";
    select((select($fh), $| = 1)[0]);
    term_status_set_output($fh);

    ok(term_status_working(), 'parent emits working state');

    my $pid = fork();
    die "fork failed: $!" unless defined $pid;
    if ($pid == 0) {
        Test::More->builder->no_ending(1);
        open STDOUT, '>', '/dev/null';
        # Child process: try emitting and then exit normally (triggering END)
        term_status_done();
        exit 0;
    }
    waitpid($pid, 0);

    # Now parent clears and closes
    term_status_clear();
    term_status_set_output(undef);
    close $fh;

    open my $rfh, '<', $out_file or die "Cannot read $out_file: $!";
    my $content = do { local $/; <$rfh> };
    close $rfh;

    is(
        $content,
        "\x1b]7501;state=working:app=code-agent\x1b\\\x1b]7501;state=clear:app=code-agent\x1b\\",
        'forked child neither emitted done nor triggered END clear'
    );
}

# 7. END block emits clear on normal exit only if status was emitted and not yet cleared
{
    my $tmp = tempdir(CLEANUP => 1);
    my $out1 = "$tmp/end_emit.log";
    my $out2 = "$tmp/end_cleared.log";

    my $pid1 = fork();
    die "fork failed: $!" unless defined $pid1;
    if ($pid1 == 0) {
        Test::More->builder->no_ending(1);
        open STDOUT, '>', '/dev/null';
        $ENV{CODE_TERM_STATUS} = '1';
        $ENV{CODE_TEST_TTY}    = 1;
        $ENV{TERM}             = 'xterm-256color';
        term_status_set_headless(0);
        $main::TERM_STATUS_OWNER_PID = $$;
        open my $fh, '>', $out1 or die $!;
        term_status_set_output($fh);
        term_status_idle();
        exit 0;
    }
    waitpid($pid1, 0);

    open my $r1, '<', $out1 or die "Cannot read $out1: $!";
    my $c1 = do { local $/; <$r1> };
    close $r1;
    is(
        $c1,
        "\x1b]7501;state=idle:app=code-agent\x1b\\\x1b]7501;state=clear:app=code-agent\x1b\\",
        'END block emits state=clear when status was emitted and not cleared'
    );

    my $pid2 = fork();
    die "fork failed: $!" unless defined $pid2;
    if ($pid2 == 0) {
        Test::More->builder->no_ending(1);
        open STDOUT, '>', '/dev/null';
        $ENV{CODE_TERM_STATUS} = '1';
        $ENV{CODE_TEST_TTY}    = 1;
        $ENV{TERM}             = 'xterm-256color';
        term_status_set_headless(0);
        $main::TERM_STATUS_OWNER_PID = $$;
        open my $fh, '>', $out2 or die $!;
        term_status_set_output($fh);
        term_status_idle();
        term_status_clear();
        exit 0;
    }
    waitpid($pid2, 0);

    open my $r2, '<', $out2 or die "Cannot read $out2: $!";
    my $c2 = do { local $/; <$r2> };
    close $r2;
    is(
        $c2,
        "\x1b]7501;state=idle:app=code-agent\x1b\\\x1b]7501;state=clear:app=code-agent\x1b\\",
        'END block does not emit duplicate state=clear after explicit term_status_clear()'
    );
}

# 8. Lifecycle transitions in main.pl (execute_user_turn, interrupt, headless init)
{
    local $ENV{CODE_TERM_STATUS}        = '1';
    local $ENV{CODE_TEST_TTY}           = 1;
    local $ENV{TERM}                    = 'xterm-256color';
    local $ENV{ANTHROPIC_API_KEY}       = 'test-key';
    local $ENV{CODE_SESSION_AUTO_TITLE} = '0';
    local $ENV{CODE_STREAM}             = '0';
    my $tmp_sess = tempdir(CLEANUP => 1);
    local $ENV{CODE_SESSIONS_DIR}       = $tmp_sess;
    term_status_set_headless(0);
    configure_provider('anthropic');

    my $mock_reply = sub {
        return {
            id      => 'msg_mock',
            type    => 'message',
            role    => 'assistant',
            content => [{ type => 'text', text => 'OK' }],
            usage   => { input_tokens => 5, output_tokens => 3 },
        };
    };

    # 8a. execute_user_turn success: working -> done
    {
        no warnings qw(redefine once);
        local *hook_user_prompt_submit = sub { return (1, $_[0]); };
        local *call_api = $mock_reply;
        my $sess = { version => 1, id => 'ts-ok', cwd => $tmp_sess, messages => [] };
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            my $ok = execute_user_turn($sess, 'hello');
            is($ok, 1, 'execute_user_turn returns 1 on success');
        });
        my @seqs = split(/(?<=\x1b\\)/, $osc);
        is_deeply(
            \@seqs,
            [
                "\x1b]7501;state=working:app=code-agent\x1b\\",
                "\x1b]7501;state=done:app=code-agent\x1b\\",
            ],
            'execute_user_turn emits working then done on success'
        );
        is(term_status_state(), 'done', 'state remains done after successful turn');
    }

    # 8b. execute_user_turn API error: working -> error
    {
        no warnings qw(redefine once);
        local *hook_user_prompt_submit = sub { return (1, $_[0]); };
        local *call_api = sub { die "API failure\n"; };
        my $sess = { version => 1, id => 'ts-err', cwd => $tmp_sess, messages => [] };
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            my $ok = execute_user_turn($sess, 'hello');
            is($ok, 0, 'execute_user_turn returns 0 on API error');
        });
        my @seqs = split(/(?<=\x1b\\)/, $osc);
        is_deeply(
            \@seqs,
            [
                "\x1b]7501;state=working:app=code-agent\x1b\\",
                "\x1b]7501;state=error:app=code-agent\x1b\\",
            ],
            'execute_user_turn emits working then error on API failure'
        );
        is(term_status_state(), 'error', 'state is error after failed turn');
    }

    # 8c. execute_user_turn hook block: error
    {
        no warnings qw(redefine once);
        local *hook_user_prompt_submit = sub { return (0, 'blocked'); };
        my $sess = { version => 1, id => 'ts-hook', cwd => $tmp_sess, messages => [] };
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            my $ok = execute_user_turn($sess, 'bad');
            is($ok, 0, 'execute_user_turn returns 0 when hook blocks prompt');
        });
        my @seqs = split(/(?<=\x1b\\)/, $osc);
        is(scalar(@seqs), 1, 'hook block emits single OSC sequence');
        like($seqs[0], qr/^\x1b\]7501;state=error:app=code-agent/, 'hook block emits error state');
    }

    # 8d. execute_user_turn interrupt: working -> clear (not error)
    {
        no warnings qw(redefine once);
        local *hook_user_prompt_submit = sub { return (1, $_[0]); };
        local *call_api = sub { trigger_interrupt(); die_if_interrupted(); };
        my $sess = { version => 1, id => 'ts-int', cwd => $tmp_sess, messages => [] };
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            my $ok = execute_user_turn($sess, 'interrupt me');
            is($ok, 0, 'execute_user_turn returns 0 on interrupt');
        });
        my @seqs = split(/(?<=\x1b\\)/, $osc);
        is_deeply(
            \@seqs,
            [
                "\x1b]7501;state=working:app=code-agent\x1b\\",
                "\x1b]7501;state=clear:app=code-agent\x1b\\",
            ],
            'execute_user_turn emits working then clear on interrupt (not error)'
        );
        is(term_status_state(), '', 'state is cleared after interrupt');
    }

    # 8e. init_application(-p) sets headless=1 and emits nothing
    {
        no warnings qw(redefine once);
        local *load_env_file     = sub { 1 };
        local *load_mcp_config   = sub { 1 };
        local *hook_session_start = sub { 1 };
        local *show_banner       = sub { 1 };
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            my ($ok, $opts) = init_application(['-p', 'hi']);
            is($ok, 1, 'init_application(-p) succeeds');
        });
        is($osc, '', 'headless -p mode emits zero OSC 7501 bytes');
        is(term_status_enabled(), 0, 'term_status_enabled is 0 after headless init_application');
        term_status_set_headless(0);
    }

    # 8f. init_application([]) (interactive) emits idle
    {
        no warnings qw(redefine once);
        local *load_env_file      = sub { 1 };
        local *load_mcp_config    = sub { 1 };
        local *hook_session_start = sub { 1 };
        local *show_banner        = sub { 1 };
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            my ($ok, $opts) = init_application([]);
            is($ok, 1, 'interactive init_application succeeds');
        });
        is($osc, "\x1b]7501;state=idle:app=code-agent\x1b\\", 'interactive init_application emits idle');
        is(term_status_state(), 'idle', 'state is idle after interactive init_application');
    }
}

done_testing();
