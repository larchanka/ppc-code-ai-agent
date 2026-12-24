#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

our ($COLOR_DIM, $COLOR_RESET, $AUTO_MODE);

sub capture_stdout {
    my ($cb) = @_;
    my $out = '';
    open my $fh, '>', \$out or die "open scalar failed: $!";
    my $prev_fh = select($fh);
    my @res;
    my $ok = eval { @res = $cb->(); 1 };
    my $err = $@;
    select($prev_fh);
    close $fh;
    die $err unless $ok;
    return ($out, @res);
}

# Slice 1: Live TTY timer emission and cleanup on normal completion
{
    local $ENV{CODE_TEST_TTY} = '1';
    local $COLOR_DIM   = '';
    local $COLOR_RESET = '';

    my ($out, $res) = capture_stdout(sub {
        return _execute_shell_command('sleep 0.2', 5, 8192);
    });

    is($res, '(no output)', 'sleep command returns (no output)');
    like($out, qr/\r\033\[K\* Running run_shell 1s\.\.\./, 'TTY mode prints live run_shell 1s... timer');
    my @timer_hits = ($out =~ /\* Running run_shell 1s\.\.\./g);
    is(scalar(@timer_hits), 1, 'TTY mode prints 1s... timer once per second (not every poll tick)');
    like($out, qr/\r\033\[K\z/, 'TTY mode clears timer line on normal completion');
}

# Slice 2: Non-TTY suppression
{
    local $ENV{CODE_TEST_TTY} = '0';
    local $COLOR_DIM   = '';
    local $COLOR_RESET = '';

    my ($out, $res) = capture_stdout(sub {
        return _execute_shell_command('sleep 0.2', 5, 8192);
    });

    is($res, '(no output)', 'non-TTY sleep command returns (no output)');
    is($out, '', 'non-TTY mode suppresses timer output');
}

# Slice 3: Backwards compatibility of _wait_forked_child without options hashref
{
    local $ENV{CODE_TEST_TTY} = '1';
    my ($out, $timed_out, $status) = capture_stdout(sub {
        my $pid = fork();
        die "fork failed: $!" unless defined $pid;
        if ($pid == 0) {
            select(undef, undef, undef, 0.15);
            POSIX::_exit(0);
        }
        return _wait_forked_child($pid, 5);
    });

    is($timed_out, 0, '_wait_forked_child without options hashref does not time out');
    is($status, 0, '_wait_forked_child without options hashref returns exit status 0');
    is($out, '', '_wait_forked_child without options hashref emits no timer');
}

# Slice 4: Timeout cleanup
{
    local $ENV{CODE_TEST_TTY} = '1';
    local $COLOR_DIM   = '';
    local $COLOR_RESET = '';

    my ($out, $res) = capture_stdout(sub {
        return _execute_shell_command('sleep 3', 1, 8192);
    });

    like($res, qr/^Error: command timed out after 1s\./, 'timeout returns timeout error message');
    like($out, qr/\r\033\[K\* Running run_shell 1s\.\.\./, 'timeout path emitted timer before timing out');
    like($out, qr/\r\033\[K\z/, 'timeout path clears timer line before returning');
}

# Slice 5: Double-Esc interrupt cleanup
{
    local $ENV{CODE_TEST_TTY} = '1';
    local $COLOR_DIM   = '';
    local $COLOR_RESET = '';

    pipe(my $rd, my $wr) or die "pipe failed: $!";
    begin_interrupt_watch($rd);

    my $helper_pid = fork();
    die "fork failed: $!" unless defined $helper_pid;
    if ($helper_pid == 0) {
        close $rd;
        select(undef, undef, undef, 0.15);
        syswrite($wr, "\x1b\x1b");
        close $wr;
        POSIX::_exit(0);
    }
    close $wr;

    my $err = '';
    my ($out) = capture_stdout(sub {
        eval { _execute_shell_command('sleep 5', 10, 8192) };
        $err = $@;
    });

    waitpid($helper_pid, 0);
    end_interrupt_watch();
    close $rd;

    like($err, qr/__INTERRUPTED__/, 'double-Esc during run_shell throws __INTERRUPTED__');
    like($out, qr/\r\033\[K\* Running run_shell 1s\.\.\./, 'interrupt path emitted timer before interrupt');
    like($out, qr/\r\033\[K\z/, 'interrupt path clears timer line before throwing');
}

# Slice 6: format_running_status (color/no-color and clamping)
{
    local $COLOR_DIM   = "\x1b[2m";
    local $COLOR_RESET = "\x1b[0m";
    is(format_running_status('run_shell', 12), "\x1b[2m* Running run_shell 12s...\x1b[0m", 'format_running_status: 12s with color');
    is(format_running_status('run_shell', 0), "\x1b[2m* Running run_shell 1s...\x1b[0m", 'format_running_status: 0s clamped to 1s with color');
    is(format_running_status('run_shell', undef), "\x1b[2m* Running run_shell 1s...\x1b[0m", 'format_running_status: undef clamped to 1s with color');

    local $COLOR_DIM   = '';
    local $COLOR_RESET = '';
    is(format_running_status('run_shell', 12), '* Running run_shell 12s...', 'format_running_status: 12s without color');
    is(format_running_status('run_shell', 0), '* Running run_shell 1s...', 'format_running_status: 0s clamped to 1s without color');
}

# Slice 7: Subagent run_shell timer coverage
{
    local $ENV{CODE_TEST_TTY} = '1';
    local $COLOR_DIM          = '';
    local $COLOR_RESET        = '';
    local $AUTO_MODE          = 1;

    my ($out, $res) = capture_stdout(sub {
        return _execute_subagent_tool_call('build', 'run_shell', { command => 'sleep 0.2', timeout => 5 });
    });

    is($res, '(no output)', 'subagent build run_shell returns (no output)');
    like($out, qr/\r\033\[K\* Running run_shell 1s\.\.\./, 'subagent build run_shell emits live TTY timer');
    like($out, qr/\r\033\[K\z/, 'subagent build run_shell clears timer line on completion');

    my ($plan_out, $plan_res) = capture_stdout(sub {
        return _execute_subagent_tool_call('plan', 'run_shell', { command => 'sleep 0.2', timeout => 5 });
    });
    like($plan_res, qr/not permitted for 'plan' sub-agent/, 'subagent plan still blocks run_shell');
    is($plan_out, '', 'subagent plan blocked run_shell emits no timer');
}

done_testing();
