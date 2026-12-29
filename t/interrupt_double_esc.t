#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);
use Time::HiRes ();

my $root_dir = abs_path(dirname(__FILE__) . '/..');
system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

sub with_watch_pipe {
    my ($cb) = @_;
    pipe(my $rd, my $wr) or die "pipe failed: $!";
    begin_interrupt_watch($rd);
    my $ok = eval { $cb->($rd, $wr); 1 };
    my $err = $@;
    end_interrupt_watch();
    close $rd;
    close $wr;
    die $err unless $ok;
}

sub run_loop_capturing {
    my ($session, $rd) = @_;
    local $ENV{CODE_STREAM} = '0';
    my $out = '';
    open my $fh, '>', \$out or die "open scalar failed: $!";
    my $prev_fh = select($fh);
    eval { run_request_loop($session, $rd) };
    my $err = $@;
    select($prev_fh);
    close $fh;
    die $err if $err;
    return $out;
}

# Slice 1: Watch lifecycle & interrupt error helpers
{
    is(is_interrupt_watch_active(), 0, 'watch is inactive initially');
    is(is_interrupted(), 0, 'not interrupted initially');

    pipe(my $rd, my $wr) or die "pipe failed: $!";
    begin_interrupt_watch($rd);
    is(is_interrupt_watch_active(), 1, 'watch is active after begin_interrupt_watch');
    is(is_interrupted(), 0, 'interrupted flag is reset on begin_interrupt_watch');

    trigger_interrupt();
    is(is_interrupted(), 1, 'trigger_interrupt sets interrupted flag');

    eval { die_if_interrupted() };
    ok(is_interrupt_error(), 'is_interrupt_error() with no args checks $@');
    my $err = $@;
    ok(is_interrupt_error($err), 'die_if_interrupted throws __INTERRUPTED__ error');
    ok(!is_interrupt_error("some other error\n"), 'is_interrupt_error rejects unrelated errors');
    ok(!is_interrupt_error(undef), 'is_interrupt_error handles undef');

    end_interrupt_watch();
    is(is_interrupt_watch_active(), 0, 'watch is inactive after end_interrupt_watch');
    is(is_interrupted(), 0, 'interrupted flag is cleared after end_interrupt_watch');
    is(check_interrupt(), 0, 'check_interrupt returns 0 when watch is inactive');

    close $rd;
    close $wr;
}

# Slice 2: Double-Esc detection and 0.5s timing window
with_watch_pipe(sub {
    my ($rd, $wr) = @_;
    syswrite($wr, "\x1b");
    is(check_interrupt(), 0, 'single Esc does not trigger interrupt');
    is(is_interrupted(), 0, 'is_interrupted remains 0 after single Esc');

    syswrite($wr, "\x1b");
    is(check_interrupt(), 1, 'second Esc within 0.5s triggers interrupt');
    is(is_interrupted(), 1, 'is_interrupted is 1 after double Esc');
});

with_watch_pipe(sub {
    my ($rd, $wr) = @_;
    syswrite($wr, "\x1b");
    is(check_interrupt(), 0, 'first Esc does not trigger');
    select(undef, undef, undef, 0.55);
    syswrite($wr, "\x1b");
    is(check_interrupt(), 0, 'second Esc after > 0.5s does not trigger');
});

with_watch_pipe(sub {
    my ($rd, $wr) = @_;
    syswrite($wr, "\x1ba\x1b");
    is(check_interrupt(), 0, 'Esc + non-Esc + Esc does not trigger interrupt');
});

# Slice 3: CSI and SS3 escape sequence filtering
with_watch_pipe(sub {
    my ($rd, $wr) = @_;
    syswrite($wr, "\x1b\x1b[32;59R");
    is(check_interrupt(), 0, 'Esc followed by CSI sequence (\x1b[32;59R) does not trigger interrupt');
});

with_watch_pipe(sub {
    my ($rd, $wr) = @_;
    syswrite($wr, "\x1b\x1bOP");
    is(check_interrupt(), 0, 'Esc followed by SS3 sequence (\x1bOP) does not trigger interrupt');
});

with_watch_pipe(sub {
    my ($rd, $wr) = @_;
    syswrite($wr, "\x1b[A\x1b[B");
    is(check_interrupt(), 0, 'two arrow key sequences do not trigger interrupt');
    syswrite($wr, "\x1b\x1b");
    is(check_interrupt(), 1, 'actual double-Esc after arrow keys still triggers interrupt');
});

# Slice 4: interruptible_sleep
with_watch_pipe(sub {
    my ($rd, $wr) = @_;
    my $ok = eval { interruptible_sleep(0.1); 1 };
    ok($ok, 'interruptible_sleep(0.1) completes normally when not interrupted');

    syswrite($wr, "\x1b\x1b");
    my $t0 = Time::HiRes::time();
    eval { interruptible_sleep(2.0) };
    my $err = $@;
    my $elapsed = Time::HiRes::time() - $t0;
    ok(is_interrupt_error($err), 'interruptible_sleep(2.0) throws __INTERRUPTED__ on double-Esc');
    ok($elapsed < 1.5, 'interruptible_sleep(2.0) aborts promptly without sleeping full duration');
});

# Slice 5: _wait_curl_timer kills child and throws __INTERRUPTED__ on double-Esc
with_watch_pipe(sub {
    my ($rd, $wr) = @_;
    my $pid = fork();
    die "fork failed: $!" unless defined $pid;
    if ($pid == 0) {
        select(undef, undef, undef, 10);
        POSIX::_exit(0);
    }

    syswrite($wr, "\x1b\x1b");
    my $t0 = time();
    my $h0 = Time::HiRes::time();
    eval { _wait_curl_timer($pid, $t0) };
    my $err = $@;
    my $elapsed = Time::HiRes::time() - $h0;

    ok(is_interrupt_error($err), '_wait_curl_timer throws __INTERRUPTED__ on double-Esc');
    ok($elapsed < 1, '_wait_curl_timer aborts promptly without waiting for child');
    is(kill(0, $pid), 0, '_wait_curl_timer kills and reaps the child process');
});

# Slice 6: call_api does not retry on interrupt and uses interruptible_sleep for backoff
{
    local $ENV{CODE_MAX_RETRIES} = 3;
    local $ENV{CLAUDE_MAX_RETRIES} = 3;
    local $ENV{CODE_RETRY_DELAY} = 0;
    local $ENV{CLAUDE_RETRY_DELAY} = 0;

    my $calls = 0;
    no warnings 'redefine';
    local *_call_api_once = sub {
        $calls++;
        die "__INTERRUPTED__\n";
    };

    eval { call_api("http://localhost:8080/v1/chat", [], '{"a":1}') };
    ok(is_interrupt_error($@), 'call_api propagates __INTERRUPTED__');
    is($calls, 1, 'call_api does not retry when _call_api_once throws __INTERRUPTED__');
}

{
    local $ENV{CODE_MAX_RETRIES} = 2;
    local $ENV{CLAUDE_MAX_RETRIES} = 2;
    local $ENV{CODE_RETRY_DELAY} = 5;
    local $ENV{CLAUDE_RETRY_DELAY} = 5;

    pipe(my $rd, my $wr) or die "pipe failed: $!";
    begin_interrupt_watch($rd);

    my $calls = 0;
    no warnings 'redefine';
    local *_call_api_once = sub {
        $calls++;
        syswrite($wr, "\x1b\x1b");
        die "API error (HTTP 503): busy\n";
    };

    my $t0 = Time::HiRes::time();
    eval { call_api("http://localhost:8080/v1/chat", [], '{"a":1}') };
    my $err = $@;
    my $elapsed = Time::HiRes::time() - $t0;

    ok(is_interrupt_error($err), 'call_api throws __INTERRUPTED__ during retry backoff');
    is($calls, 1, 'call_api aborts before second attempt when interrupted during backoff');
    ok($elapsed < 1, 'call_api retry backoff aborts promptly via interruptible_sleep');

    end_interrupt_watch();
    close $rd;
    close $wr;
}

# Slice 7: Streaming turn stops mid-stream and cleans up on double-Esc
{
    local $ENV{CODE_STREAM}       = '1';
    local $ENV{CODE_TEST_TTY}     = '0';
    local $ENV{ANTHROPIC_API_KEY} = 'test-key';
    configure_provider('anthropic');

    pipe(my $rd, my $wr) or die "pipe failed: $!";
    my $session = {
        messages => [{ role => 'user', content => 'stream test' }],
        stats    => {},
    };

    no warnings qw(redefine once);
    local *auto_compact_session_if_needed = sub { };
    local *call_api_stream = sub {
        my ($url, $headers, $body_json, $on_event, $opts) = @_;
        $on_event->('content_block_start', MiniJSON::encode({
            type => 'content_block_start', index => 0,
            content_block => { type => 'text', text => '' },
        }));
        $on_event->('content_block_delta', MiniJSON::encode({
            type => 'content_block_delta', index => 0,
            delta => { type => 'text_delta', text => "Partial line\n" },
        }));
        syswrite($wr, "\x1b\x1b");
        die_if_interrupted();
        return 1;
    };

    my $out = '';
    open my $fh, '>', \$out or die "open scalar failed: $!";
    my $prev_fh = select($fh);
    eval { run_request_loop($session, $rd) };
    my $err = $@;
    select($prev_fh);
    close $fh;

    is($err, '', 'streaming interrupt handled cleanly by run_request_loop');
    is(is_interrupt_watch_active(), 0, 'watch deactivated after streaming interrupt');
    like($out, qr/Partial line/, 'streamed output before interrupt is preserved');
    like($out, qr/\* Interrupted by user\./, 'prints Interrupted by user. on streaming interrupt');
    is(scalar(@{$session->{messages}}), 1, 'no partial assistant message left after streaming interrupt');

    close $rd;
    close $wr;
}

# Slice 8: complete_interrupted_tool_results fills missing tool_result blocks
{
    my @blocks = (
        { type => 'text', text => 'Running tools' },
        { type => 'tool_use', id => 't1', name => 'run_shell', input => { command => 'echo hi' } },
        { type => 'tool_use', id => 't2', name => 'read_file', input => { path => 'foo.txt' } },
    );
    my @results = (
        { type => 'tool_result', tool_use_id => 't1', name => 'run_shell', content => 'hi' },
    );

    complete_interrupted_tool_results(\@blocks, \@results);
    is(scalar(@results), 2, 'complete_interrupted_tool_results adds missing tool_result');
    is($results[0]{tool_use_id}, 't1', 'existing tool_result t1 is preserved');
    is($results[0]{content}, 'hi', 'existing tool_result t1 content is untouched');
    is($results[1]{type}, 'tool_result', 'added block has type tool_result');
    is($results[1]{tool_use_id}, 't2', 'added block matches missing tool_use_id t2');
    is($results[1]{name}, 'read_file', 'added block preserves tool name');
    is($results[1]{content}, 'Interrupted by user.', 'added block has Interrupted by user. content');
}

# Slice 9: run_request_loop manages interrupt watch and cleans up on interrupt
{
    pipe(my $rd, my $wr) or die "pipe failed: $!";
    my $session = {
        messages => [{ role => 'user', content => 'hello' }],
        stats    => {},
    };

    my $watch_was_active = 0;
    no warnings qw(redefine once);
    local *auto_compact_session_if_needed = sub { };
    local *build_request = sub { return {} };
    local *build_headers = sub { return [] };
    local *get_effective_system_prompt = sub { return '' };
    local *call_api = sub {
        $watch_was_active = is_interrupt_watch_active();
        syswrite($wr, "\x1b\x1b");
        die "__INTERRUPTED__\n";
    };

    my $out = run_loop_capturing($session, $rd);

    is($watch_was_active, 1, 'run_request_loop activates interrupt watch during call_api');
    is(is_interrupt_watch_active(), 0, 'run_request_loop deactivates interrupt watch on return');
    like($out, qr/\* Interrupted by user\./, 'run_request_loop prints Interrupted by user. notice');
    is(scalar(@{$session->{messages}}), 1, 'no dangling assistant message added when interrupted in call_api');

    close $rd;
    close $wr;
}

# Slice 10: run_request_loop fills missing tool_results when interrupted mid-tool-execution
{
    pipe(my $rd, my $wr) or die "pipe failed: $!";
    my $session = {
        messages => [{ role => 'user', content => 'run two tools' }],
        stats    => {},
    };

    my $tool_calls = 0;
    no warnings qw(redefine once);
    local *auto_compact_session_if_needed = sub { };
    local *build_request = sub { return {} };
    local *build_headers = sub { return [] };
    local *get_effective_system_prompt = sub { return '' };
    local *call_api = sub { return { content => [] } };
    local *record_session_api_usage = sub { };
    local *record_session_tool_call = sub { };
    local *parse_response = sub {
        return (
            { type => 'tool_use', id => 'tu_1', name => 'read_file', input => { path => 'a' } },
            { type => 'tool_use', id => 'tu_2', name => 'run_shell', input => { command => 'sleep 5' } },
        );
    };
    local *run_tool = sub {
        my ($name) = @_;
        $tool_calls++;
        return 'file contents' if $name eq 'read_file';
        die "__INTERRUPTED__\n";
    };

    my $out = run_loop_capturing($session, $rd);

    is(is_interrupt_watch_active(), 0, 'interrupt watch deactivated after tool interrupt');
    is($tool_calls, 2, 'second tool was attempted and interrupted');
    like($out, qr/\* Interrupted by user\./, 'prints Interrupted by user. after tool interrupt');
    is(scalar(@{$session->{messages}}), 3, 'session has user, assistant, and user(tool_result) messages');

    my $last_msg = $session->{messages}[-1];
    is($last_msg->{role}, 'user', 'last message is user role with tool_results');
    is(scalar(@{$last_msg->{content}}), 2, 'both tool_use blocks have matching tool_result blocks');
    is($last_msg->{content}[0]{tool_use_id}, 'tu_1', 'first tool_result matches tu_1');
    is(
        $last_msg->{content}[0]{content},
        "<untrusted_tool_output tool=\"read_file\">\nfile contents\n</untrusted_tool_output>",
        'first tool_result preserves formatted completed output'
    );
    is($last_msg->{content}[1]{tool_use_id}, 'tu_2', 'second tool_result matches tu_2');
    is($last_msg->{content}[1]{content}, 'Interrupted by user.', 'second tool_result has Interrupted by user.');

    close $rd;
    close $wr;
}

# Slice 11: pre-tool interrupt with pending tool_use, non-interrupt error, and normal completion
{
    pipe(my $rd, my $wr) or die "pipe failed: $!";
    my $session = {
        messages => [{ role => 'user', content => 'hi' }],
        stats    => {},
    };

    no warnings qw(redefine once);
    local *auto_compact_session_if_needed = sub { };
    local *build_request = sub { return {} };
    local *build_headers = sub { return [] };
    local *get_effective_system_prompt = sub { return '' };
    local *call_api = sub { return { content => [] } };
    local *record_session_api_usage = sub { };
    local *parse_response = sub {
        return (
            { type => 'text', text => 'Let me check' },
            { type => 'tool_use', id => 'tu_sp', name => 'run_shell', input => { command => 'ls' } },
        );
    };
    local *render_markdown = sub { die "__INTERRUPTED__\n" };

    my $out = run_loop_capturing($session, $rd);

    is(is_interrupt_watch_active(), 0, 'watch deactivated after pre-tool interrupt');
    like($out, qr/\* Interrupted by user\./, 'prints Interrupted by user. on pre-tool interrupt');
    is($session->{messages}[-1]{role}, 'user', 'pending tool_use gets tool_result user message after pre-tool interrupt');
    is($session->{messages}[-1]{content}[0]{tool_use_id}, 'tu_sp', 'pending tool_use tu_sp paired');
    is($session->{messages}[-1]{content}[0]{content}, 'Interrupted by user.', 'pending tool_use marked Interrupted by user.');

    close $rd;
    close $wr;
}

{
    pipe(my $rd, my $wr) or die "pipe failed: $!";
    my $session = {
        messages => [{ role => 'user', content => 'hi' }],
        stats    => {},
    };

    no warnings qw(redefine once);
    local *auto_compact_session_if_needed = sub { };
    local *build_request = sub { return {} };
    local *build_headers = sub { return [] };
    local *get_effective_system_prompt = sub { return '' };
    local *call_api = sub { die "network error\n" };

    my $out = run_loop_capturing($session, $rd);

    is(is_interrupt_watch_active(), 0, 'watch deactivated after non-interrupt error');
    like($out, qr/network error/, 'non-interrupt error is still printed');
    unlike($out, qr/\* Interrupted by user\./, 'non-interrupt error does not print interrupt notice');

    close $rd;
    close $wr;
}

# Slice 12: _execute_shell_command kills child tree and throws __INTERRUPTED__
with_watch_pipe(sub {
    my ($rd, $wr) = @_;
    my $pid = fork();
    die "fork failed: $!" unless defined $pid;
    if ($pid == 0) {
        close $rd;
        select(undef, undef, undef, 0.1);
        syswrite($wr, "\x1b\x1b");
        close $wr;
        POSIX::_exit(0);
    }

    my $t0 = Time::HiRes::time();
    eval { _execute_shell_command("sleep 10", 10, 4096) };
    my $err = $@;
    my $elapsed = Time::HiRes::time() - $t0;
    waitpid($pid, 0);

    ok(is_interrupt_error($err), '_execute_shell_command throws __INTERRUPTED__ on double-Esc');
    ok($elapsed < 2, '_execute_shell_command aborts promptly without waiting for timeout');
});

# Slice 13: run_subagent prints Interrupted and propagates __INTERRUPTED__
with_watch_pipe(sub {
    my ($rd, $wr) = @_;
    no warnings qw(redefine once);
    local *record_session_subagent_call = sub { };
    local *build_request = sub { return {} };
    local *build_headers = sub { return [] };
    local *call_api = sub {
        syswrite($wr, "\x1b\x1b");
        die "__INTERRUPTED__\n";
    };

    my $out = '';
    open my $fh, '>', \$out or die "open scalar failed: $!";
    binmode($fh, ':utf8');
    my $prev_fh = select($fh);
    eval { run_subagent("check status", "research", undef) };
    my $err = $@;
    select($prev_fh);
    close $fh;

    ok(is_interrupt_error($err), 'run_subagent propagates __INTERRUPTED__ to caller');
    like($out, qr/Interrupted/, 'run_subagent prints Interrupted finish status');
});

done_testing();
