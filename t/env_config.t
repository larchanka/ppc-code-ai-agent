#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);
use File::Temp qw(tempdir);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

# Test 1: get_env_file_path returns ~/.code-agent/env
{
    my $tmp = tempdir(CLEANUP => 1);
    local $ENV{HOME} = $tmp;

    my $path = get_env_file_path();
    is($path, "$tmp/.code-agent/env", "get_env_file_path returns .code-agent/env");
}

# Test 2: load_env_file loads variables without overwriting existing
{
    my $tmp = tempdir(CLEANUP => 1);
    my $env_file = "$tmp/test_env";
    open(my $fh, '>', $env_file) or die "Cannot create $env_file: $!";
    print $fh "export VAR_UNQUOTED=hello\n";
    print $fh "export VAR_DOUBLE_QUOTED=\"world\"\n";
    print $fh "export VAR_SINGLE_QUOTED='tiger'\n";
    print $fh "VAR_NO_EXPORT=plain\n";
    print $fh "export VAR_PREEXISTING=new_val\n";
    print $fh "# comment line\n";
    print $fh "\n";
    close $fh;

    local $ENV{VAR_PREEXISTING} = "original_val";
    delete $ENV{VAR_UNQUOTED};
    delete $ENV{VAR_DOUBLE_QUOTED};
    delete $ENV{VAR_SINGLE_QUOTED};
    delete $ENV{VAR_NO_EXPORT};

    load_env_file($env_file);

    is($ENV{VAR_UNQUOTED}, 'hello', "Unquoted env var loaded");
    is($ENV{VAR_DOUBLE_QUOTED}, 'world', "Double quoted env var loaded");
    is($ENV{VAR_SINGLE_QUOTED}, 'tiger', "Single quoted env var loaded");
    is($ENV{VAR_NO_EXPORT}, 'plain', "Var without export loaded");
    is($ENV{VAR_PREEXISTING}, 'original_val', "Existing env var not overwritten");
}

# Test 3: load_env_file loads default ~/.code-agent/env
{
    my $tmp = tempdir(CLEANUP => 1);
    local $ENV{HOME} = $tmp;
    my $cfg_dir = "$tmp/.code-agent";
    mkdir $cfg_dir, 0700;
    my $env_file = "$cfg_dir/env";
    open(my $fh, '>', $env_file) or die "Cannot create $env_file: $!";
    print $fh "export DEFAULT_LOADED=yes\n";
    close $fh;

    delete $ENV{DEFAULT_LOADED};
    load_env_file();

    is($ENV{DEFAULT_LOADED}, 'yes', "load_env_file() loads default .code-agent/env");
}

# Test 4: _maybe_save_gemini_key creates directory and saves to ~/.code-agent/env
{
    my $tmp = tempdir(CLEANUP => 1);
    local $ENV{HOME} = $tmp;

    no warnings 'redefine';
    no warnings 'once';
    local *read_line_interactive = sub { return "y\n"; };
    use warnings 'redefine';

    _maybe_save_gemini_key("test_key_gemini_123");

    my $target = "$tmp/.code-agent/env";
    ok(-d "$tmp/.code-agent", "_maybe_save_gemini_key creates .code-agent directory");
    ok(-f $target, "_maybe_save_gemini_key creates .code-agent/env when clean install");
    open(my $fh, '<', $target) or die "Cannot read $target: $!";
    my $content = do { local $/; <$fh> };
    close $fh;
    like($content, qr/export GEMINI_API_KEY=test_key_gemini_123/, "Saved key is present in .code-agent/env");
}

# Test 5: Shell wrapper logic (sources ~/.code-agent/env)
{
    my $tmp = tempdir(CLEANUP => 1);
    my $wrapper = "$tmp/code";
    open(my $wh, '>', $wrapper) or die "Cannot create $wrapper: $!";
    print $wh <<"EOF";
#!/bin/bash
if [ -f "\$HOME/.code-agent/env" ]; then
  source "\$HOME/.code-agent/env"
fi
echo "PROVIDER=\$TEST_PROVIDER"
EOF
    close $wh;
    chmod 0755, $wrapper;

    my $home = tempdir(CLEANUP => 1);
    mkdir "$home/.code-agent", 0700;
    open(my $mh, '>', "$home/.code-agent/env") or die $!;
    print $mh "export TEST_PROVIDER=modern_code\n";
    close $mh;
    my $out = `HOME="$home" /bin/bash "$wrapper"`;
    chomp $out;
    is($out, "PROVIDER=modern_code", "Wrapper script sources .code-agent/env");
}

# Test 6: Installer migration from legacy files to ~/.code-agent/env
{
    my $tmp = tempdir(CLEANUP => 1);
    my $legacy = "$tmp/.code-agent-env";
    open(my $lh, '>', $legacy) or die $!;
    print $lh "export LEGACY=migrated\n";
    close $lh;

    # Simulate installer migration logic
    my $config_dir = "$tmp/.code-agent";
    my $env_file   = "$config_dir/env";
    mkdir $config_dir, 0700;
    if (!-f $env_file) {
        if (-f "$tmp/.code-agent-env") {
            rename "$tmp/.code-agent-env", $env_file;
        } elsif (-f "$tmp/.claude-agent-env") {
            rename "$tmp/.claude-agent-env", $env_file;
        }
    }

    ok(-f $env_file, "Migrated legacy file to .code-agent/env");
    ok(!-f $legacy, "Old legacy file removed");
    open(my $fh, '<', $env_file) or die $!;
    my $c = do { local $/; <$fh> };
    close $fh;
    like($c, qr/export LEGACY=migrated/, "Migrated content intact");
}

# Test 7: Installer cleanup of legacy directories (~/code-toolchain, ~/code-build, etc.)
{
    my $tmp = tempdir(CLEANUP => 1);
    my $old_tc = "$tmp/code-toolchain";
    my $old_bd = "$tmp/code-build";
    my $leg_tc = "$tmp/claude-toolchain";
    my $leg_bd = "$tmp/claude-build";
    mkdir $old_tc or die $!;
    mkdir $old_bd or die $!;
    mkdir $leg_tc or die $!;
    mkdir $leg_bd or die $!;

    for my $dir ($old_tc, $old_bd, $leg_tc, $leg_bd) {
        if (-d $dir) {
            rmdir $dir or system("rm", "-rf", $dir);
        }
    }

    ok(!-d $old_tc, "Old code-toolchain removed");
    ok(!-d $old_bd, "Old code-build removed");
    ok(!-d $leg_tc, "Legacy claude-toolchain removed");
    ok(!-d $leg_bd, "Legacy claude-build removed");
}

# Helper to run isolated perl snippets requiring code-agent.pl
sub run_isolated_agent {
    my ($code, %env_override) = @_;
    my $preamble = "BEGIN {\n";
    for my $k (keys %env_override) {
        my $v = $env_override{$k};
        if (defined $v) {
            $v =~ s/\\/\\\\/g;
            $v =~ s/'/\\'/g;
            $preamble .= "    \$ENV{'$k'} = '$v';\n";
        } else {
            $preamble .= "    delete \$ENV{'$k'};\n";
        }
    }
    $preamble .= "}\n";
    my $tmp_file = tempdir(CLEANUP => 1) . "/runner.pl";
    open my $sfh, '>', $tmp_file or die "Cannot write $tmp_file: $!";
    print $sfh $preamble;
    print $sfh "require q{$root_dir/code-agent.pl};\n";
    print $sfh "$code\n";
    close $sfh;
    my $cmd = qq{"$^X" -I"$root_dir" "$tmp_file" 2>&1};
    my $out = `$cmd`;
    chomp $out if defined $out;
    return $out;
}

# Test 8: Backward compatibility: CLAUDE_* fallback when CODE_* is unset
{
    my $dummy_tmp = tempdir(CLEANUP => 1);
    my $dummy_mcp = "$dummy_tmp/legacy_mcp.json";
    open my $mfh, '>', $dummy_mcp or die $!;
    print $mfh "{}";
    close $mfh;

    # Dynamic runtime accessors
    {
        local $ENV{CODE_SESSIONS_DIR} = undef;
        local $ENV{CLAUDE_SESSIONS_DIR} = '/tmp/legacy_sessions_dir';
        is(get_sessions_dir(), '/tmp/legacy_sessions_dir', 'get_sessions_dir falls back to CLAUDE_SESSIONS_DIR');
    }
    {
        local $ENV{CODE_MAX_SESSIONS} = undef;
        local $ENV{CLAUDE_MAX_SESSIONS} = '35';
        is(get_max_saved_sessions(), 35, 'get_max_saved_sessions falls back to CLAUDE_MAX_SESSIONS');
    }
    {
        local $ENV{CODE_AUTO_MODE} = undef;
        local $ENV{CLAUDE_AUTO_MODE} = '1';
        my $out = run_isolated_agent('print get_auto_mode();', CODE_AUTO_MODE => undef, CLAUDE_AUTO_MODE => '1');
        is($out, '1', 'get_auto_mode initializes from CLAUDE_AUTO_MODE');
    }
    {
        local $ENV{CODE_MAX_RETRIES} = undef;
        local $ENV{CLAUDE_MAX_RETRIES} = '7';
        is(get_max_retries(), 7, 'get_max_retries falls back to CLAUDE_MAX_RETRIES');
    }
    {
        local $ENV{CODE_RETRY_DELAY} = undef;
        local $ENV{CLAUDE_RETRY_DELAY} = '3.5';
        is(get_retry_delay(), 3.5, 'get_retry_delay falls back to CLAUDE_RETRY_DELAY');
    }
    {
        my $snippet = 'use Time::HiRes qw(time); my $sink; open my $fh, ">", \$sink; select $fh; my $t0 = time(); slow_print("hello"); select STDOUT; close $fh; my $dt = time() - $t0; print sprintf("%.2f", $dt);';
        my $out_td = run_isolated_agent($snippet, CODE_TYPE_DELAY => undef, CLAUDE_TYPE_DELAY => '0.02');
        ok($out_td >= 0.08, 'slow_print falls back to CLAUDE_TYPE_DELAY');
    }
    {
        my $out_tokens = run_isolated_agent('init_max_tokens(); our $MAX_TOKENS; print $MAX_TOKENS;', CODE_MAX_TOKENS => undef, CLAUDE_MAX_TOKENS => '32768');
        is($out_tokens, '32768', '$MAX_TOKENS falls back to CLAUDE_MAX_TOKENS');
    }
    {
        my $out_ctx = run_isolated_agent('init_max_tokens(); our $MAX_TOKENS; print $MAX_TOKENS;', CODE_MAX_TOKENS => undef, CLAUDE_MAX_TOKENS => undef, CODE_CONTEXT => undef, CLAUDE_CONTEXT => '8k');
        is($out_ctx, '8192', 'init_max_tokens falls back to CLAUDE_CONTEXT');
    }
    {
        my $out_timeout = run_isolated_agent('our $SHELL_TIMEOUT; print $SHELL_TIMEOUT;', CODE_SHELL_TIMEOUT => undef, CLAUDE_SHELL_TIMEOUT => '45');
        is($out_timeout, '45', '$SHELL_TIMEOUT falls back to CLAUDE_SHELL_TIMEOUT');
    }
    {
        my $out_shell_max = run_isolated_agent('our $SHELL_MAX_OUTPUT; print $SHELL_MAX_OUTPUT;', CODE_SHELL_MAX_OUTPUT => undef, CLAUDE_SHELL_MAX_OUTPUT => '12345');
        is($out_shell_max, '12345', '$SHELL_MAX_OUTPUT falls back to CLAUDE_SHELL_MAX_OUTPUT');
    }
    {
        my $out_fetch_max = run_isolated_agent('our $FETCH_MAX_OUTPUT; print $FETCH_MAX_OUTPUT;', CODE_FETCH_MAX_OUTPUT => undef, CLAUDE_FETCH_MAX_OUTPUT => '23456');
        is($out_fetch_max, '23456', '$FETCH_MAX_OUTPUT falls back to CLAUDE_FETCH_MAX_OUTPUT');
    }
    {
        my $out_sysinfo = run_isolated_agent('print get_system_info_file();', CODE_SYSTEM_INFO_FILE => undef, CLAUDE_SYSTEM_INFO_FILE => '/tmp/legacy_sysinfo');
        is($out_sysinfo, '/tmp/legacy_sysinfo', 'get_system_info_file falls back to CLAUDE_SYSTEM_INFO_FILE');
    }
    {
        my $out_mcp_cfg = run_isolated_agent('print get_mcp_config_path();', CODE_MCP_CONFIG => undef, CLAUDE_MCP_CONFIG => $dummy_mcp);
        is($out_mcp_cfg, $dummy_mcp, 'get_mcp_config_path falls back to CLAUDE_MCP_CONFIG');
    }
    {
        my $out_mcp_srv = run_isolated_agent('my $cfg = load_mcp_config(); print join(",", sort keys %$cfg);', HOME => $dummy_tmp, CODE_MCP_SERVERS => undef, CLAUDE_MCP_SERVERS => '{"legacy_srv1":{"url":"http://localhost:8000/sse"}}');
        is($out_mcp_srv, 'legacy_srv1', 'load_mcp_config falls back to CLAUDE_MCP_SERVERS');
    }
    {
        my $out_mcp_curl = run_isolated_agent('print _mcp_get_curl();', CODE_CURL => undef, CLAUDE_CURL => '/tmp/legacy_curl');
        is($out_mcp_curl, '/tmp/legacy_curl', '_mcp_get_curl falls back to CLAUDE_CURL');
    }
    {
        my $out_mcp_cacert = run_isolated_agent('print _mcp_get_cacert();', CODE_CACERT => undef, CLAUDE_CACERT => '/tmp/legacy_cacert');
        is($out_mcp_cacert, '/tmp/legacy_cacert', '_mcp_get_cacert falls back to CLAUDE_CACERT');
    }
    {
        my $out_thinking = run_isolated_agent('my $cfg = _gemini_thinking_config(); print $cfg->{thinkingBudget};', GEMINI_THINKING => undef, CODE_GEMINI_THINKING => undef, CLAUDE_GEMINI_THINKING => 'high');
        is($out_thinking, '-1', '_gemini_thinking_config falls back to CLAUDE_GEMINI_THINKING');
    }
}

# Test 9: Precedence: CODE_* overrides CLAUDE_* when both are present
{
    my $dummy_tmp = tempdir(CLEANUP => 1);
    my $modern_mcp = "$dummy_tmp/modern_mcp.json";
    my $legacy_mcp = "$dummy_tmp/legacy_mcp.json";
    open my $mfh1, '>', $modern_mcp or die $!; print $mfh1 "{}"; close $mfh1;
    open my $mfh2, '>', $legacy_mcp or die $!; print $mfh2 "{}"; close $mfh2;

    {
        local $ENV{CODE_SESSIONS_DIR} = '/tmp/modern_sessions_dir';
        local $ENV{CLAUDE_SESSIONS_DIR} = '/tmp/legacy_sessions_dir';
        is(get_sessions_dir(), '/tmp/modern_sessions_dir', 'get_sessions_dir prioritizes CODE_SESSIONS_DIR over CLAUDE_');
    }
    {
        local $ENV{CODE_MAX_SESSIONS} = '50';
        local $ENV{CLAUDE_MAX_SESSIONS} = '35';
        is(get_max_saved_sessions(), 50, 'get_max_saved_sessions prioritizes CODE_MAX_SESSIONS over CLAUDE_');
    }
    {
        local $ENV{CODE_AUTO_MODE} = '1';
        local $ENV{CLAUDE_AUTO_MODE} = '0';
        my $out = run_isolated_agent('print get_auto_mode();', CODE_AUTO_MODE => '1', CLAUDE_AUTO_MODE => '0');
        is($out, '1', 'get_auto_mode prioritizes CODE_AUTO_MODE=1 over CLAUDE_AUTO_MODE=0');
    }
    {
        local $ENV{CODE_MAX_RETRIES} = '9';
        local $ENV{CLAUDE_MAX_RETRIES} = '7';
        is(get_max_retries(), 9, 'get_max_retries prioritizes CODE_MAX_RETRIES over CLAUDE_');
    }
    {
        local $ENV{CODE_RETRY_DELAY} = '1.5';
        local $ENV{CLAUDE_RETRY_DELAY} = '3.5';
        is(get_retry_delay(), 1.5, 'get_retry_delay prioritizes CODE_RETRY_DELAY over CLAUDE_');
    }
    {
        my $snippet = 'use Time::HiRes qw(time); my $sink; open my $fh, ">", \$sink; select $fh; my $t0 = time(); slow_print("hello"); select STDOUT; close $fh; my $dt = time() - $t0; print sprintf("%.2f", $dt);';
        my $out_td = run_isolated_agent($snippet, CODE_TYPE_DELAY => '0', CLAUDE_TYPE_DELAY => '0.05');
        ok($out_td < 0.05, 'slow_print prioritizes CODE_TYPE_DELAY=0 over CLAUDE_TYPE_DELAY');
    }
    {
        my $out_tokens = run_isolated_agent('init_max_tokens(); our $MAX_TOKENS; print $MAX_TOKENS;', CODE_MAX_TOKENS => '65536', CLAUDE_MAX_TOKENS => '32768');
        is($out_tokens, '65536', '$MAX_TOKENS prioritizes CODE_MAX_TOKENS over CLAUDE_MAX_TOKENS');
    }
    {
        my $out_ctx = run_isolated_agent('init_max_tokens(); our $MAX_TOKENS; print $MAX_TOKENS;', CODE_MAX_TOKENS => undef, CLAUDE_MAX_TOKENS => undef, CODE_CONTEXT => '16k', CLAUDE_CONTEXT => '8k');
        is($out_ctx, '16384', 'init_max_tokens prioritizes CODE_CONTEXT over CLAUDE_CONTEXT');
    }
    {
        my $out_timeout = run_isolated_agent('our $SHELL_TIMEOUT; print $SHELL_TIMEOUT;', CODE_SHELL_TIMEOUT => '60', CLAUDE_SHELL_TIMEOUT => '45');
        is($out_timeout, '60', '$SHELL_TIMEOUT prioritizes CODE_SHELL_TIMEOUT over CLAUDE_SHELL_TIMEOUT');
    }
    {
        my $out_shell_max = run_isolated_agent('our $SHELL_MAX_OUTPUT; print $SHELL_MAX_OUTPUT;', CODE_SHELL_MAX_OUTPUT => '99999', CLAUDE_SHELL_MAX_OUTPUT => '12345');
        is($out_shell_max, '99999', '$SHELL_MAX_OUTPUT prioritizes CODE_SHELL_MAX_OUTPUT over CLAUDE_SHELL_MAX_OUTPUT');
    }
    {
        my $out_fetch_max = run_isolated_agent('our $FETCH_MAX_OUTPUT; print $FETCH_MAX_OUTPUT;', CODE_FETCH_MAX_OUTPUT => '88888', CLAUDE_FETCH_MAX_OUTPUT => '23456');
        is($out_fetch_max, '88888', '$FETCH_MAX_OUTPUT prioritizes CODE_FETCH_MAX_OUTPUT over CLAUDE_FETCH_MAX_OUTPUT');
    }
    {
        my $out_sysinfo = run_isolated_agent('print get_system_info_file();', CODE_SYSTEM_INFO_FILE => '/tmp/modern_sysinfo', CLAUDE_SYSTEM_INFO_FILE => '/tmp/legacy_sysinfo');
        is($out_sysinfo, '/tmp/modern_sysinfo', 'get_system_info_file prioritizes CODE_ over CLAUDE_');
    }
    {
        my $out_mcp_cfg = run_isolated_agent('print get_mcp_config_path();', CODE_MCP_CONFIG => $modern_mcp, CLAUDE_MCP_CONFIG => $legacy_mcp);
        is($out_mcp_cfg, $modern_mcp, 'get_mcp_config_path prioritizes CODE_ over CLAUDE_');
    }
    {
        my $out_mcp_srv = run_isolated_agent('my $cfg = load_mcp_config(); print join(",", sort keys %$cfg);', HOME => $dummy_tmp, CODE_MCP_SERVERS => '{"modern_srv":{"url":"http://localhost:9000/sse"}}', CLAUDE_MCP_SERVERS => '{"legacy_srv":{"url":"http://localhost:8000/sse"}}');
        is($out_mcp_srv, 'modern_srv', 'load_mcp_config prioritizes CODE_ over CLAUDE_');
    }
    {
        my $out_mcp_curl = run_isolated_agent('print _mcp_get_curl();', CODE_CURL => '/tmp/modern_curl', CLAUDE_CURL => '/tmp/legacy_curl');
        is($out_mcp_curl, '/tmp/modern_curl', '_mcp_get_curl prioritizes CODE_CURL over CLAUDE_CURL');
    }
    {
        my $out_mcp_cacert = run_isolated_agent('print _mcp_get_cacert();', CODE_CACERT => '/tmp/modern_cacert', CLAUDE_CACERT => '/tmp/legacy_cacert');
        is($out_mcp_cacert, '/tmp/modern_cacert', '_mcp_get_cacert prioritizes CODE_CACERT over CLAUDE_CACERT');
    }
    {
        my $out_thinking = run_isolated_agent('my $cfg = _gemini_thinking_config(); print $cfg->{thinkingBudget};', GEMINI_THINKING => 'high', CODE_GEMINI_THINKING => 'low', CLAUDE_GEMINI_THINKING => 'low');
        is($out_thinking, '-1', '_gemini_thinking_config prioritizes GEMINI_THINKING over CODE_ and CLAUDE_');
    }
}

# Test 10: load_env_file handles legacy CLAUDE_* exports into %ENV
{
    my $tmp = tempdir(CLEANUP => 1);
    my $env_file = "$tmp/legacy_env";
    open(my $fh, '>', $env_file) or die "Cannot create $env_file: $!";
    print $fh "export CLAUDE_MAX_RETRIES=8\n";
    print $fh "export CLAUDE_RETRY_DELAY=4\n";
    close $fh;

    delete $ENV{CLAUDE_MAX_RETRIES};
    delete $ENV{CLAUDE_RETRY_DELAY};
    delete $ENV{CODE_MAX_RETRIES};
    delete $ENV{CODE_RETRY_DELAY};

    load_env_file($env_file);

    is($ENV{CLAUDE_MAX_RETRIES}, '8', 'Legacy CLAUDE_MAX_RETRIES loaded from env file');
    is($ENV{CLAUDE_RETRY_DELAY}, '4', 'Legacy CLAUDE_RETRY_DELAY loaded from env file');
    is(get_max_retries(), 8, 'get_max_retries respects env file legacy CLAUDE_MAX_RETRIES');
    is(get_retry_delay(), 4, 'get_retry_delay respects env file legacy CLAUDE_RETRY_DELAY');
}

done_testing();
