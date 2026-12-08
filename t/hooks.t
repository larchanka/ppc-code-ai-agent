#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

# Count (and optionally fail) forks made after this point so tests can prove
# "no file => no fork" and exercise the fork-failure path.
BEGIN {
    $main::FORKS = 0;
    $main::FAIL_FORK = 0;
    *CORE::GLOBAL::fork = sub {
        $main::FORKS++;
        return undef if $main::FAIL_FORK;
        return CORE::fork();
    };
}

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") == 0 or die "build failed";
require "$root_dir/code-agent.pl";

our ($CURRENT_SESSION, $CURRENT_SUBAGENT_TYPE, $HOOK_SESSION_CONTEXT);

my $work      = tempdir(CLEANUP => 1);
my $hooks_dir = "$work/hooks";
my $tmp_dir   = "$work/tmp";
mkdir $hooks_dir or die $!;
mkdir $tmp_dir or die $!;
chmod 0700, $hooks_dir;
$ENV{CODE_HOOKS_DIR} = $hooks_dir;
$ENV{CODE_TMPDIR}    = $tmp_dir;
delete $ENV{CODE_HOOKS};
delete $ENV{CODE_AGENT_IN_HOOK};
delete $ENV{CODE_HOOK_TIMEOUT};

sub write_hook {
    my ($event, $code, $mode) = @_;
    my $path = "$hooks_dir/$event.pl";
    unlink $path;
    open(my $fh, '>', $path) or die "write $path: $!";
    print $fh $code;
    close $fh;
    chmod(defined $mode ? $mode : 0700, $path);
    return $path;
}

sub clear_hooks { unlink glob("$hooks_dir/*.pl") }

sub slurp {
    my ($p) = @_;
    open(my $fh, '<', $p) or return '';
    local $/ = undef;
    my $c = <$fh>;
    close $fh;
    return defined $c ? $c : '';
}

# Run $code with STDERR captured; returns (stderr_text, scalar_result).
sub capture_stderr {
    my ($code) = @_;
    my $f = "$work/stderr.txt";
    open(my $save, '>&', \*STDERR) or die;
    close STDERR;
    open(STDERR, '>', $f) or die;
    my $res = $code->();
    close STDERR;
    open(STDERR, '>&', $save) or die;
    close $save;
    return (slurp($f), $res);
}

sub tmp_leftovers { return scalar(my @l = glob("$tmp_dir/*")) }

# ------------------------------------------------------------------
# Path helpers
# ------------------------------------------------------------------
is(get_hooks_dir(), $hooks_dir, 'get_hooks_dir honors CODE_HOOKS_DIR');
{
    local $ENV{CODE_HOOKS_DIR};
    delete $ENV{CODE_HOOKS_DIR};
    local $ENV{HOME} = '/home/x';
    is(get_hooks_dir(), '/home/x/.code-agent/hooks', 'get_hooks_dir defaults to $HOME/.code-agent/hooks');
}
is(hook_script_path('pre-tool-use'), "$hooks_dir/pre-tool-use.pl", 'hook_script_path joins dir and event');
for my $ev (qw(session-start pre-tool-use post-tool-use user-prompt-submit session-end)) {
    ok(defined hook_script_path($ev), "hook_script_path accepts $ev");
}
is(hook_script_path('../evil'), undef, 'hook_script_path rejects unknown/traversal events');
is(hook_script_path(undef), undef, 'hook_script_path rejects undef');

# ------------------------------------------------------------------
# hook_path_is_safe
# ------------------------------------------------------------------
{
    my $p = write_hook('pre-tool-use', "exit 0;\n");
    my ($ok, $why) = hook_path_is_safe($p);
    ok($ok, 'private user-owned hook in private dir is safe') or diag($why);
    ok(scalar(hook_path_is_safe($p)), 'scalar context returns truth');

    chmod 0720, $p;
    ($ok, $why) = hook_path_is_safe($p);
    ok(!$ok, 'group-writable file is unsafe');
    like($why, qr/writable/i, 'reason mentions writable');

    chmod 0702, $p;
    ok(!scalar(hook_path_is_safe($p)), 'world-writable file is unsafe');

    chmod 0700, $p;
    my $link = "$hooks_dir/session-start.pl";
    symlink($p, $link) or die;
    ($ok, $why) = hook_path_is_safe($link);
    ok(!$ok, 'symlink is unsafe');
    like($why, qr/symlink/i, 'reason mentions symlink');
    unlink $link;

    chmod 0770, $hooks_dir;
    ($ok, $why) = hook_path_is_safe($p);
    ok(!$ok, 'group-writable hooks dir is unsafe');
    like($why, qr/director/i, 'reason mentions directory');
    chmod 0700, $hooks_dir;

    ok(!scalar(hook_path_is_safe("$hooks_dir/nope.pl")), 'nonexistent path is unsafe');
    ok(!scalar(hook_path_is_safe($hooks_dir)), 'directory is not a safe hook file');

  SKIP: {
        skip 'running as root: cannot test foreign owner', 2 if $< == 0;
        ($ok, $why) = hook_path_is_safe('/etc/hosts');
        ok(!$ok, 'file owned by someone else is unsafe');
        like($why, qr/owned/i, "reason mentions owner");
    }
    clear_hooks();
}

# ------------------------------------------------------------------
# _hook_build_payload
# ------------------------------------------------------------------
{
    local $CURRENT_SESSION = { id => 'sess-42' };
    local $CURRENT_SUBAGENT_TYPE = undef;
    my $p = _hook_build_payload('pre-tool-use', { tool_name => 'run_shell', tool_input => { command => 'ls' }, junk => 'x', prompt => 'nope' });
    is($p->{event}, 'pre-tool-use', 'payload event');
    is($p->{session_id}, 'sess-42', 'payload session_id');
    is($p->{agent_type}, 'main', 'agent_type defaults to main');
    is($p->{hook_version}, 1, 'hook_version is 1');
    ok(defined $p->{cwd} && length $p->{cwd}, 'payload cwd set');
    is($p->{tool_name}, 'run_shell', 'payload tool_name');
    is_deeply($p->{tool_input}, { command => 'ls' }, 'payload tool_input');
    ok(!exists $p->{junk}, 'unknown keys are dropped');
    ok(!exists $p->{prompt}, 'keys irrelevant to the event are dropped');
    ok(!exists $p->{tool_result}, 'no tool_result for pre-tool-use');

    $CURRENT_SUBAGENT_TYPE = 'build';
    is(_hook_build_payload('post-tool-use', { tool_name => 't', tool_input => {}, tool_result => 'r' })->{agent_type},
       'build', 'agent_type follows $CURRENT_SUBAGENT_TYPE');
    is(_hook_build_payload('post-tool-use', { tool_name => 't', tool_input => {}, tool_result => 'r' })->{tool_result},
       'r', 'post-tool-use carries tool_result');
    is(_hook_build_payload('user-prompt-submit', { prompt => 'hi' })->{prompt}, 'hi', 'prompt key');
    is(_hook_build_payload('session-start', { source => 'startup' })->{source}, 'startup', 'source key');
    is(_hook_build_payload('session-end', { reason => 'exit' })->{reason}, 'exit', 'reason key');

    $CURRENT_SESSION = undef;
    is(_hook_build_payload('session-end', {})->{session_id}, undef, 'session_id null without session');
}

# ------------------------------------------------------------------
# _hook_parse_result (capability tiers)
# ------------------------------------------------------------------
{
    my $r = _hook_parse_result('pre-tool-use', 0, '', '');
    is($r->{status}, 'ok', 'exit 0 empty stdout => ok');
    is($r->{warning}, '', 'no warning on clean ok');

    $r = _hook_parse_result('pre-tool-use', 0, 'just some chatter', '');
    is($r->{status}, 'ok', 'non-JSON stdout on exit 0 is ignored');
    is($r->{warning}, '', 'ignored stdout is not a warning');

    $r = _hook_parse_result('pre-tool-use', 2, '', "dangerous\n");
    is($r->{status}, 'block', 'pre exit 2 => block');
    is($r->{reason}, 'dangerous', 'block reason is trimmed stderr');

    $r = _hook_parse_result('pre-tool-use', 2, '', '');
    is($r->{status}, 'block', 'exit 2 without stderr still blocks');
    ok(length $r->{reason}, 'default reason supplied');

    $r = _hook_parse_result('pre-tool-use', 0, '{"decision":"block","reason":"nope"}', '');
    is($r->{status}, 'block', 'decision:block => block');
    is($r->{reason}, 'nope', 'decision reason');

    $r = _hook_parse_result('user-prompt-submit', 2, '', 'no prompts');
    is($r->{status}, 'block', 'user-prompt-submit can block');

    $r = _hook_parse_result('pre-tool-use', 0, '{"updatedInput":{"command":"echo hi"}}', '');
    is($r->{status}, 'ok', 'updatedInput ok');
    is_deeply($r->{updated_input}, { command => 'echo hi' }, 'updatedInput parsed as object');

    $r = _hook_parse_result('pre-tool-use', 0, '{"updatedInput":"str"}', '');
    is($r->{updated_input}, undef, 'non-object updatedInput ignored');
    like($r->{warning}, qr/updatedInput/, 'non-object updatedInput warns');

    $r = _hook_parse_result('pre-tool-use', 0, '{"additionalContext":"x"}', '');
    is($r->{additional_context}, undef, 'pre-tool-use cannot inject context');
    like($r->{warning}, qr/additionalContext/, 'disallowed key warns');

    $r = _hook_parse_result('post-tool-use', 0, '{"updatedResult":"new","additionalContext":"more"}', '');
    is($r->{updated_result}, 'new', 'post updatedResult');
    is($r->{additional_context}, 'more', 'post additionalContext');

    $r = _hook_parse_result('post-tool-use', 0, '{"updatedInput":{"a":1}}', '');
    is($r->{updated_input}, undef, 'post cannot rewrite input');
    like($r->{warning}, qr/updatedInput/, 'post updatedInput warns');

    $r = _hook_parse_result('post-tool-use', 2, '', 'check this');
    is($r->{status}, 'ok', 'post exit 2 is downgraded to ok');
    like($r->{additional_context}, qr/check this/, 'post exit 2 becomes feedback');

    $r = _hook_parse_result('post-tool-use', 0, '{"decision":"block","reason":"hmm"}', '');
    is($r->{status}, 'ok', 'post decision:block downgraded');
    like($r->{additional_context}, qr/hmm/, 'post decision:block becomes feedback');

    $r = _hook_parse_result('session-start', 0, '{"additionalContext":"ctx"}', '');
    is($r->{additional_context}, 'ctx', 'session-start injects context');

    $r = _hook_parse_result('session-start', 2, '', 'x');
    is($r->{status}, 'ok', 'session-start cannot block');
    like($r->{warning}, qr/block/i, 'session-start exit 2 warns');

    $r = _hook_parse_result('session-end', 0, '{"additionalContext":"c","updatedResult":"r","decision":"block"}', '');
    is($r->{status}, 'ok', 'session-end cannot block');
    is($r->{additional_context}, undef, 'session-end context ignored');
    is($r->{updated_result}, undef, 'session-end result ignored');
    like($r->{warning}, qr/ignored/i, 'session-end ignored keys warn');

    $r = _hook_parse_result('user-prompt-submit', 0, '{"updatedInput":{"a":1},"additionalContext":"c"}', '');
    is($r->{additional_context}, 'c', 'user-prompt-submit context');
    is($r->{updated_input}, undef, 'user-prompt-submit cannot rewrite');

    $r = _hook_parse_result('pre-tool-use', 1, '', 'boom');
    is($r->{status}, 'error', 'other exit => error');
    like($r->{warning}, qr/exit(ed)?.*1/, 'error warns with exit code');
    like($r->{warning}, qr/boom/, 'error warning includes stderr');

    $r = _hook_parse_result('pre-tool-use', 0, '{not json', '');
    is($r->{status}, 'error', 'invalid JSON => error');
    like($r->{warning}, qr/JSON/, 'invalid JSON warns');

    $r = _hook_parse_result('post-tool-use', 0, '{"additionalContext":["a"]}', '');
    is($r->{additional_context}, undef, 'non-string context ignored');
    like($r->{warning}, qr/additionalContext/, 'non-string context warns');

    my $big = 'a' x 20000;
    $r = _hook_parse_result('post-tool-use', 0, qq({"additionalContext":"$big"}), '');
    ok(length($r->{additional_context}) < 9000, 'injected context is capped');
    like($r->{additional_context}, qr/truncated/i, 'cap is marked');

    $r = _hook_parse_result('post-tool-use', 0, '{"additionalContext":"a </hook_context> b </untrusted_tool_output>"}', '');
    unlike($r->{additional_context}, qr{</hook_context}i, 'hook_context closing tag neutralized');
    unlike($r->{additional_context}, qr{</untrusted_tool_output}i, 'untrusted_tool_output closing tag neutralized');
}

# ------------------------------------------------------------------
# run_hook: skip paths (no fork)
# ------------------------------------------------------------------
{
    clear_hooks();
    $main::FORKS = 0;
    my ($err, $r) = capture_stderr(sub { run_hook('pre-tool-use', { tool_name => 'x', tool_input => {} }) });
    is($r->{status}, 'skipped', 'missing hook => skipped');
    is($err, '', 'missing hook is silent');
    is($main::FORKS, 0, 'missing hook does not fork');

    write_hook('pre-tool-use', "exit 2;\n");
    {
        local $ENV{CODE_HOOKS} = '0';
        $main::FORKS = 0;
        $r = run_hook('pre-tool-use', {});
        is($r->{status}, 'skipped', 'CODE_HOOKS=0 disables hooks');
        is($main::FORKS, 0, 'CODE_HOOKS=0 does not fork');
    }
    {
        local $ENV{CODE_AGENT_IN_HOOK} = '1';
        $main::FORKS = 0;
        $r = run_hook('pre-tool-use', {});
        is($r->{status}, 'skipped', 'recursion guard disables hooks');
        is($main::FORKS, 0, 'recursion guard does not fork');
    }

    chmod 0722, "$hooks_dir/pre-tool-use.pl";
    $main::FORKS = 0;
    ($err, $r) = capture_stderr(sub { run_hook('pre-tool-use', {}) });
    is($r->{status}, 'skipped', 'unsafe hook => skipped');
    like($r->{warning}, qr/writable/, 'unsafe hook carries warning');
    like($err, qr/^\[hook:pre-tool-use\] .*writable/m, 'unsafe hook warning printed to STDERR');
    is($main::FORKS, 0, 'unsafe hook never forks');

    ($err, $r) = capture_stderr(sub { run_hook('bogus-event', {}) });
    is($r->{status}, 'skipped', 'unknown event skipped');
    clear_hooks();
}

# ------------------------------------------------------------------
# run_hook: execution
# ------------------------------------------------------------------
{
    my $out = "$work/stdin.json";
    $ENV{HOOK_TEST_OUT} = $out;
    write_hook('post-tool-use', <<'PERL');
open(my $o, '>', $ENV{HOOK_TEST_OUT}) or exit 9;
local $/ = undef;
print $o scalar(<STDIN>);
close $o;
open($o, '>', "$ENV{HOOK_TEST_OUT}.env") or exit 9;
print $o join("\n", map { "$_=$ENV{$_}" } grep { /^CODE_AGENT_/ } sort keys %ENV), "\n";
close $o;
print '{"additionalContext":"seen"}';
exit 0;
PERL
    local $CURRENT_SESSION = { id => 'sess-7' };
    local $CURRENT_SUBAGENT_TYPE = 'plan';
    my ($err, $r) = capture_stderr(sub {
        run_hook('post-tool-use', { tool_name => 'read_file', tool_input => { path => "caf\x{e9}.txt" }, tool_result => 'R' })
    });
    is($r->{status}, 'ok', 'hook exit 0 => ok');
    is($r->{exit}, 0, 'exit code recorded');
    is($r->{additional_context}, 'seen', 'stdout JSON applied');
    is($err, '', 'clean run prints nothing');

    my $stdin = slurp($out);
    my $j = eval { MiniJSON::decode(Encode::decode("UTF-8", $stdin)) };
    ok(ref $j eq 'HASH', 'stdin payload is valid JSON') or diag($stdin);
    is($j->{event}, 'post-tool-use', 'stdin event');
    is($j->{session_id}, 'sess-7', 'stdin session_id');
    is($j->{agent_type}, 'plan', 'stdin agent_type');
    is($j->{tool_name}, 'read_file', 'stdin tool_name');
    is($j->{tool_result}, 'R', 'stdin tool_result');
    is($j->{hook_version}, 1, 'stdin hook_version');
    is($j->{tool_input}{path}, "caf\x{e9}.txt", 'non-ASCII survives UTF-8 round trip');

    my $env = slurp("$out.env");
    like($env, qr/^CODE_AGENT_HOOK_EVENT=post-tool-use$/m, 'env HOOK_EVENT');
    like($env, qr/^CODE_AGENT_SESSION_ID=sess-7$/m, 'env SESSION_ID');
    like($env, qr/^CODE_AGENT_TOOL_NAME=read_file$/m, 'env TOOL_NAME');
    like($env, qr/^CODE_AGENT_AGENT_TYPE=plan$/m, 'env AGENT_TYPE');
    like($env, qr/^CODE_AGENT_CWD=\S+/m, 'env CWD');
    like($env, qr/^CODE_AGENT_IN_HOOK=1$/m, 'env recursion guard set');
    is($ENV{CODE_AGENT_IN_HOOK}, undef, 'parent env untouched');
    is(tmp_leftovers(), 0, 'no temp files left behind');
}

{
    write_hook('pre-tool-use', qq{print STDERR "do not\\n"; exit 2;\n});
    my ($err, $r) = capture_stderr(sub { run_hook('pre-tool-use', { tool_name => 'x', tool_input => {} }) });
    is($r->{status}, 'block', 'exit 2 => block');
    is($r->{exit}, 2, 'exit 2 recorded');
    is($r->{reason}, 'do not', 'block reason from stderr');
    is($err, '', 'block is not a warning');

    write_hook('pre-tool-use', qq{print STDERR "kaboom"; exit 3;\n});
    ($err, $r) = capture_stderr(sub { run_hook('pre-tool-use', {}) });
    is($r->{status}, 'error', 'exit 3 => error');
    like($r->{warning}, qr/kaboom/, 'error carries warning');
    like($err, qr/^\[hook:pre-tool-use\] .*kaboom/m, 'error warning printed (fail-open visible)');

    write_hook('pre-tool-use', qq{die "perl crash";\n});
    ($err, $r) = capture_stderr(sub { run_hook('pre-tool-use', {}) });
    is($r->{status}, 'error', 'crashing hook => error');
    ok(length $r->{warning}, 'crash carries warning');

    write_hook('pre-tool-use', qq{kill 'KILL', \$\$; sleep 5;\n});
    ($err, $r) = capture_stderr(sub { run_hook('pre-tool-use', {}) });
    is($r->{status}, 'error', 'signal death => error');
    like($r->{warning}, qr/signal/i, 'signal warning');

    write_hook('pre-tool-use', qq[print "{not json"; exit 0;\n]);
    ($err, $r) = capture_stderr(sub { run_hook('pre-tool-use', {}) });
    is($r->{status}, 'error', 'invalid JSON => error');
    like($err, qr/JSON/, 'invalid JSON warning printed');

    write_hook('post-tool-use', qq{print '{"additionalContext":"', 'a' x 70000, '"}'; exit 0;\n});
    ($err, $r) = capture_stderr(sub { run_hook('post-tool-use', {}) });
    is($r->{status}, 'error', 'oversized stdout => error');
    like($r->{warning}, qr/exceed|large|oversize/i, 'oversized warning');

    write_hook('pre-tool-use', qq{print '{"updatedInput":{"command":"echo safe"}}'; exit 0;\n});
    ($err, $r) = capture_stderr(sub { run_hook('pre-tool-use', {}) });
    is($r->{status}, 'ok', 'updatedInput hook ok');
    is_deeply($r->{updated_input}, { command => 'echo safe' }, 'run_hook returns updated_input');

    write_hook('pre-tool-use', qq{print '{"additionalContext":"x"}'; exit 0;\n});
    ($err, $r) = capture_stderr(sub { run_hook('pre-tool-use', {}) });
    like($err, qr/additionalContext/, 'tier violation warning printed');
    is($r->{additional_context}, undef, 'tier violation ignored');

    is(tmp_leftovers(), 0, 'no temp files left after failures');
    clear_hooks();
}

# ------------------------------------------------------------------
# run_hook: timeout kills the whole process group
# ------------------------------------------------------------------
{
    my $pidfile = "$work/child.pid";
    $ENV{HOOK_TEST_PIDFILE} = $pidfile;
    write_hook('pre-tool-use', <<'PERL');
my $child = fork();
if (!$child) { sleep 30; exit 0; }
open(my $f, '>', $ENV{HOOK_TEST_PIDFILE}) or exit 9;
print $f $child;
close $f;
sleep 30;
PERL
    local $ENV{CODE_HOOK_TIMEOUT} = 1;
    my $t0 = time();
    my ($err, $r) = capture_stderr(sub { run_hook('pre-tool-use', {}) });
    my $elapsed = time() - $t0;
    is($r->{status}, 'error', 'timeout => error');
    like($r->{warning}, qr/timed out/i, 'timeout warning');
    ok($elapsed < 10, "timeout enforced promptly (${elapsed}s)");
    my $child = slurp($pidfile);
    ok($child =~ /^\d+$/, 'grandchild pid recorded');
    select(undef, undef, undef, 0.3);
    ok(!kill(0, $child), 'grandchild killed with process group');
    is(tmp_leftovers(), 0, 'no temp files left after timeout');
    clear_hooks();
}

# ------------------------------------------------------------------
# _hook_timeout
# ------------------------------------------------------------------
{
    is(_hook_timeout(), 10, 'default timeout 10s');
    local $ENV{CODE_HOOK_TIMEOUT} = '3';
    is(_hook_timeout(), 3, 'CODE_HOOK_TIMEOUT honored');
    $ENV{CODE_HOOK_TIMEOUT} = 'abc';
    is(_hook_timeout(), 10, 'invalid timeout falls back to default');
    $ENV{CODE_HOOK_TIMEOUT} = '0';
    is(_hook_timeout(), 10, 'zero timeout falls back to default');
}

# ------------------------------------------------------------------
# fork failure is fail-open
# ------------------------------------------------------------------
{
    write_hook('pre-tool-use', "exit 2;\n");
    local $main::FAIL_FORK = 1;
    my ($err, $r) = capture_stderr(sub { run_hook('pre-tool-use', {}) });
    is($r->{status}, 'error', 'fork failure => error (fail-open)');
    like($r->{warning}, qr/fork/i, 'fork failure warns');
    like($err, qr/^\[hook:pre-tool-use\]/m, 'fork failure warning printed');
    is(tmp_leftovers(), 0, 'no temp files left after fork failure');
    clear_hooks();
}

# ------------------------------------------------------------------
# hook_warn
# ------------------------------------------------------------------
{
    my ($err) = capture_stderr(sub { hook_warn('session-end', 'something odd'); 1 });
    is($err, "[hook:session-end] something odd\n", 'hook_warn format');
}

# ------------------------------------------------------------------
# header global
# ------------------------------------------------------------------
is($HOOK_SESSION_CONTEXT, '', '$HOOK_SESSION_CONTEXT defaults to empty string');

done_testing();
