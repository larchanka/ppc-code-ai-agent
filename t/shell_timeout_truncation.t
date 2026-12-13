#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
$ENV{MOCK_CURL_LOG} = "$root_dir/t/test_mock_curl.log";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

our (@TOOLS, $AUTO_MODE, $SHELL_TIMEOUT, $SHELL_MAX_OUTPUT);
$AUTO_MODE = 1;

my $temp_dir = tempdir(CLEANUP => 1);

# ==================================================================
# 1. Schema & Config Inspection
# ==================================================================

# Tool schema has 'timeout' property
my ($run_shell_tool) = grep { $_->{name} eq 'run_shell' } @TOOLS;
ok($run_shell_tool, "run_shell tool exists in \@TOOLS");
is_deeply($run_shell_tool->{input_schema}{required}, ['command'], "run_shell required schema contains only command");

my $props = $run_shell_tool->{input_schema}{properties};
ok($props->{command}, "command property exists in run_shell schema");
is($props->{command}{type}, 'string', "command property is string");

ok($props->{timeout}, "timeout property exists in run_shell schema");
is($props->{timeout}{type}, 'integer', "timeout property is integer");

ok($props->{max_output}, "max_output property exists in run_shell schema");
is($props->{max_output}{type}, 'integer', "max_output property is integer");

# Default $SHELL_TIMEOUT is 30
ok(defined $SHELL_TIMEOUT, "\$SHELL_TIMEOUT is defined");
is($SHELL_TIMEOUT, 30, "Default \$SHELL_TIMEOUT is 30 seconds");

# Default $SHELL_MAX_OUTPUT is 8192
ok(defined $SHELL_MAX_OUTPUT, "\$SHELL_MAX_OUTPUT is defined");
is($SHELL_MAX_OUTPUT, 8192, "Default \$SHELL_MAX_OUTPUT is 8192 bytes");

# resolve_timeout_param helper tests
ok(main->can('resolve_timeout_param'), "resolve_timeout_param function exists");
if (main->can('resolve_timeout_param')) {
    is(resolve_timeout_param({ timeout => 15 }), 15, "resolve_timeout_param extracts numeric timeout");
    is(resolve_timeout_param({ timeout => '25' }), 25, "resolve_timeout_param handles string integer");
    is(resolve_timeout_param({ timeout_seconds => 45 }), 45, "resolve_timeout_param handles timeout_seconds alias");
    is(resolve_timeout_param({ timeout_secs => 12 }), 12, "resolve_timeout_param handles timeout_secs alias");
    is(resolve_timeout_param({ time_limit => 20 }), 20, "resolve_timeout_param handles time_limit alias");
    is(resolve_timeout_param({ timeout => 0 }), undef, "resolve_timeout_param returns undef for 0");
    is(resolve_timeout_param({ timeout => -5 }), undef, "resolve_timeout_param returns undef for negative value");
    is(resolve_timeout_param({ timeout => 'invalid' }), undef, "resolve_timeout_param returns undef for non-numeric");
    is(resolve_timeout_param({}), undef, "resolve_timeout_param returns undef when not provided");
}

# resolve_max_output_param helper tests
ok(main->can('resolve_max_output_param'), "resolve_max_output_param function exists");
if (main->can('resolve_max_output_param')) {
    is(resolve_max_output_param({ max_output => 4096 }), 4096, "resolve_max_output_param extracts numeric max_output");
    is(resolve_max_output_param({ max_output => '2048' }), 2048, "resolve_max_output_param handles string integer");
    is(resolve_max_output_param({ max_bytes => 1024 }), 1024, "resolve_max_output_param handles max_bytes alias");
    is(resolve_max_output_param({ output_cap => 512 }), 512, "resolve_max_output_param handles output_cap alias");
    is(resolve_max_output_param({ limit_bytes => 256 }), 256, "resolve_max_output_param handles limit_bytes alias");
    is(resolve_max_output_param({ max_output => 0 }), undef, "resolve_max_output_param returns undef for 0");
    is(resolve_max_output_param({ max_output => -100 }), undef, "resolve_max_output_param returns undef for negative value");
    is(resolve_max_output_param({ max_output => 'invalid' }), undef, "resolve_max_output_param returns undef for non-numeric");
    is(resolve_max_output_param({}), undef, "resolve_max_output_param returns undef when not provided");
}

# ==================================================================
# 2. Normal Execution
# ==================================================================

my $out1 = run_tool('run_shell', { command => 'echo "hello normal shell"' });
like($out1, qr/hello normal shell/, "Normal command execution returns output");

my $out_empty = run_tool('run_shell', { command => 'true' });
is($out_empty, '(no output)', "Empty output command returns (no output)");

my $out_chain = run_tool('run_shell', { command => 'echo first && echo second' });
like($out_chain, qr/first\nsecond/, "Chained commands execute and capture stdout");

# ==================================================================
# 3. Timeout Triggering (Per-Call Parameter)
# ==================================================================

my $start = time();
my $out_timeout = run_tool('run_shell', { command => 'sleep 5', timeout => 1 });
my $elapsed = time() - $start;

ok($elapsed < 4, "run_shell terminated command within reasonable timeout window (elapsed: ${elapsed}s)");
like($out_timeout, qr/Error:\s*command timed out after 1s\./i, "Timeout error message returned for per-call timeout");
unlike($out_timeout, qr/Partial output:/i, "No partial output header when command produced no output");

# ==================================================================
# 4. Timeout Triggering (Global $SHELL_TIMEOUT Override)
# ==================================================================

{
    local $SHELL_TIMEOUT = 1;
    my $start_global = time();
    my $out_global_timeout = run_tool('run_shell', { command => 'sleep 5' });
    my $elapsed_global = time() - $start_global;

    ok($elapsed_global < 4, "run_shell terminated command honoring global \$SHELL_TIMEOUT (elapsed: ${elapsed_global}s)");
    like($out_global_timeout, qr/Error:\s*command timed out after 1s\./i, "Timeout error message returned using global \$SHELL_TIMEOUT");
}

# ==================================================================
# 5. Partial Output Preservation on Timeout
# ==================================================================

my $out_partial = run_tool('run_shell', {
    command => '/bin/sh -c \'echo "initial output line"; sleep 5; echo "final output line"\'',
    timeout => 1,
});

like($out_partial, qr/Error:\s*command timed out after 1s\./i, "Timeout message returned when partial output present");
like($out_partial, qr/Partial output:\s*\ninitial output line/s, "Partial output before timeout is preserved in result");
unlike($out_partial, qr/final output line/, "Output after timeout is not present");

# ==================================================================
# 6. Process Group Termination (No Orphaned Children)
# ==================================================================

my $bg_pid_file = "$temp_dir/bg_proc.pid";
unlink $bg_pid_file if -f $bg_pid_file;

my $out_pg = run_tool('run_shell', {
    command => "/bin/sh -c 'sleep 30 & echo \$! > \"$bg_pid_file\"; sleep 5'",
    timeout => 1,
});

like($out_pg, qr/Error:\s*command timed out after 1s\./i, "Command with background children timed out");

ok(-f $bg_pid_file, "Background child PID file was created");
my $bg_pid = 0;
if (open(my $fh, '<', $bg_pid_file)) {
    my $line = <$fh>;
    chomp $line if defined $line;
    $bg_pid = int($line) if defined $line && $line =~ /^\d+$/;
    close $fh;
}

ok($bg_pid > 0, "Obtained valid background child PID: $bg_pid");
# Allow brief moment for SIGKILL propagation and OS cleanup
select(undef, undef, undef, 0.2);
my $is_alive = kill(0, $bg_pid);
is($is_alive, 0, "Background child process group was cleanly terminated (-pid)");

# Cleanup if still alive for any reason
kill('KILL', $bg_pid) if $is_alive;

# ==================================================================
# 7. Output Under Limit Returned Intact
# ==================================================================

my $small_str = "x" x 100;
my $out_under = run_tool('run_shell', { command => "perl -e 'print \"$small_str\"'" });
is($out_under, $small_str, "Output under default limit returned intact without modification");
unlike($out_under, qr/\[Output truncated:/, "No truncation notice when output is under limit");

# Exact boundary test: output exactly 8192 bytes
my $exact_str = "y" x 8192;
my $out_exact = run_tool('run_shell', { command => "perl -e 'print \"y\" x 8192'" });
is(length($out_exact), 8192, "Output exactly at limit is returned completely");
unlike($out_exact, qr/\[Output truncated:/, "No truncation notice when output equals limit exactly");

# ==================================================================
# 8. Output Exceeding Limit Truncated with Notice
# ==================================================================

my $out_exceed = run_tool('run_shell', { command => "perl -e 'print \"z\" x 10000'" });
my $expected_notice = "\n\n[Output truncated: exceeded 8192 bytes limit. Use specific filters, grep, or head/tail.]";
like($out_exceed, qr/\[Output truncated: exceeded 8192 bytes limit\./, "Truncation notice present when output exceeds 8192 bytes");
is(substr($out_exceed, 0, 8192), "z" x 8192, "Output before notice is truncated at exact 8192 byte boundary");
is(substr($out_exceed, 8192), $expected_notice, "Exact notice appended after truncated output");

# ==================================================================
# 9. Per-Call max_output Parameter Override & Aliases
# ==================================================================

# per-call max_output => 500
my $out_param = run_tool('run_shell', {
    command => "perl -e 'print \"a\" x 1000'",
    max_output => 500,
});
is(substr($out_param, 0, 500), "a" x 500, "Per-call max_output truncates at 500 bytes");
like($out_param, qr/\[Output truncated: exceeded 500 bytes limit\./, "Notice reflects per-call 500 limit");

# alias max_bytes => 300
my $out_alias1 = run_tool('run_shell', {
    command => "perl -e 'print \"b\" x 1000'",
    max_bytes => 300,
});
is(substr($out_alias1, 0, 300), "b" x 300, "max_bytes alias truncates at 300 bytes");
like($out_alias1, qr/\[Output truncated: exceeded 300 bytes limit\./, "Notice reflects max_bytes 300 limit");

# alias output_cap => 400
my $out_alias2 = run_tool('run_shell', {
    command => "perl -e 'print \"c\" x 1000'",
    output_cap => 400,
});
is(substr($out_alias2, 0, 400), "c" x 400, "output_cap alias truncates at 400 bytes");
like($out_alias2, qr/\[Output truncated: exceeded 400 bytes limit\./, "Notice reflects output_cap 400 limit");

# alias limit_bytes => 250
my $out_alias3 = run_tool('run_shell', {
    command => "perl -e 'print \"d\" x 1000'",
    limit_bytes => 250,
});
is(substr($out_alias3, 0, 250), "d" x 250, "limit_bytes alias truncates at 250 bytes");
like($out_alias3, qr/\[Output truncated: exceeded 250 bytes limit\./, "Notice reflects limit_bytes 250 limit");

# ==================================================================
# 10. CODE_SHELL_MAX_OUTPUT & CLAUDE_SHELL_MAX_OUTPUT Overrides
# ==================================================================

{
    # Fallback to CLAUDE_SHELL_MAX_OUTPUT
    local $ENV{CODE_SHELL_MAX_OUTPUT} = undef;
    local $ENV{CLAUDE_SHELL_MAX_OUTPUT} = 600;
    my $out_env = run_tool('run_shell', { command => "perl -e 'print \"e\" x 2000'" });
    is(substr($out_env, 0, 600), "e" x 600, "CLAUDE_SHELL_MAX_OUTPUT env var truncates at 600 bytes");
    like($out_env, qr/\[Output truncated: exceeded 600 bytes limit\./, "Notice reflects CLAUDE_SHELL_MAX_OUTPUT limit");

    # Modern CODE_SHELL_MAX_OUTPUT
    local $ENV{CODE_SHELL_MAX_OUTPUT} = 450;
    local $ENV{CLAUDE_SHELL_MAX_OUTPUT} = undef;
    my $out_code = run_tool('run_shell', { command => "perl -e 'print \"e\" x 2000'" });
    is(substr($out_code, 0, 450), "e" x 450, "CODE_SHELL_MAX_OUTPUT env var truncates at 450 bytes");
    like($out_code, qr/\[Output truncated: exceeded 450 bytes limit\./, "Notice reflects CODE_SHELL_MAX_OUTPUT limit");

    # Precedence: CODE_SHELL_MAX_OUTPUT overrides CLAUDE_SHELL_MAX_OUTPUT
    local $ENV{CODE_SHELL_MAX_OUTPUT} = 550;
    local $ENV{CLAUDE_SHELL_MAX_OUTPUT} = 600;
    my $out_prec = run_tool('run_shell', { command => "perl -e 'print \"e\" x 2000'" });
    is(substr($out_prec, 0, 550), "e" x 550, "CODE_SHELL_MAX_OUTPUT overrides CLAUDE_SHELL_MAX_OUTPUT");
    like($out_prec, qr/\[Output truncated: exceeded 550 bytes limit\./, "Notice reflects CODE_SHELL_MAX_OUTPUT precedence");
}

# ==================================================================
# 11. Partial Output on Timeout Respects max_output Limit
# ==================================================================

my $out_timeout_capped = run_tool('run_shell', {
    command => "perl -e '\$|=1; print \"p\" x 2000; select(undef,undef,undef,5); print \"done\";'",
    timeout => 1,
    max_output => 200,
});

like($out_timeout_capped, qr/Error:\s*command timed out after 1s\./i, "Timeout error returned");
like($out_timeout_capped, qr/Partial output:\s*\n/s, "Partial output label present");
like($out_timeout_capped, qr/\[Output truncated: exceeded 200 bytes limit\./, "Truncation notice present in partial output");
like($out_timeout_capped, qr/p{200}\n\n\[Output truncated:/, "Partial output truncated at exact limit before notice");

# ==================================================================
# 12. Fallback Execution Truncation
# ==================================================================

if (main->can('_execute_shell_fallback')) {
    my $fallback_out = _execute_shell_fallback("perl -e 'print \"f\" x 1000'", 5, undef, 150);
    is(substr($fallback_out, 0, 150), "f" x 150, "Fallback execution truncates output at limit");
    like($fallback_out, qr/\[Output truncated: exceeded 150 bytes limit\./, "Fallback execution includes truncation notice");
}

# ==================================================================
# 13. Double-Esc Interrupt Kills Child Tree and Throws __INTERRUPTED__
# ==================================================================

{
    pipe(my $r_pipe, my $w_pipe) or die "pipe failed: $!";
    my $pid_file = "$temp_dir/shell_interrupt.pid";
    my $writer_pid = fork();
    die "fork failed: $!" unless defined $writer_pid;
    if ($writer_pid == 0) {
        close $r_pipe;
        select(undef, undef, undef, 0.15);
        syswrite($w_pipe, "\x1b\x1b");
        close $w_pipe;
        POSIX::_exit(0);
    }
    close $w_pipe;

    begin_interrupt_watch($r_pipe);
    my $t0 = time();
    my $cmd = "$^X -e 'open my \$f, q{>}, q{$pid_file}; print \$f \$\$; close \$f; select(undef,undef,undef,10);'";
    eval { run_tool('run_shell', { command => $cmd, timeout => 10 }) };
    my $err = $@;
    my $elapsed = time() - $t0;
    end_interrupt_watch();
    close $r_pipe;
    waitpid($writer_pid, 0);

    ok(is_interrupt_error($err), "run_shell throws __INTERRUPTED__ on double-Esc");
    ok($elapsed < 5, "run_shell aborted promptly on double-Esc (took ${elapsed}s)");
    if (-f $pid_file) {
        open my $pfh, '<', $pid_file;
        my $cpid = <$pfh>;
        close $pfh;
        chomp $cpid if defined $cpid;
        ok(!kill(0, $cpid), "Shell child process $cpid was terminated on interrupt") if $cpid;
    }
}

done_testing();
