#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);
use File::Temp qw(tempdir);
use File::Spec;

my $root_dir = abs_path(dirname(__FILE__) . '/..');
my $header_file          = "$root_dir/src/header.pl";
my $tool_params_file        = "$root_dir/src/tool_params.pl";
my $system_info_detect_file = "$root_dir/src/system_info_detect.pl";
my $system_info_file        = "$root_dir/src/system_info.pl";
my $prompts_file         = "$root_dir/src/prompts.pl";
my $prompts_context_file = "$root_dir/src/prompts_context.pl";
my $json_file        = "$root_dir/src/json.pl";
my $interrupt_file   = "$root_dir/src/interrupt.pl";
my $transport_file   = "$root_dir/src/transport.pl";
my $tools_file_file  = "$root_dir/src/tools_file.pl";
my $tools_exec_file  = "$root_dir/src/tools_exec.pl";
my $tools_file       = "$root_dir/src/tools.pl";

sub run_module_snippet {
    my ($files, $snippet, %env) = @_;
    my @env_pairs;
    for my $k (keys %env) {
        my $v = $env{$k};
        push @env_pairs, "$k=" . (defined $v ? qq{"$v"} : '""');
    }
    my $env_prefix = join(' ', @env_pairs);

    my $source = "";
    for my $f (@$files) {
        open my $fh, '<', $f or die "Cannot open $f: $!";
        $source .= do { local $/; <$fh> } . "\n";
        close $fh;
    }
    $source .= "\n" . $snippet . "\n";

    my $tmp_script = tempdir(CLEANUP => 1) . "/snippet.pl";
    open my $sfh, '>', $tmp_script or die "Cannot write $tmp_script: $!";
    print $sfh $source;
    close $sfh;

    my $cmd = "$env_prefix \"$^X\" \"$tmp_script\" 2>&1";
    my $out = `$cmd`;
    chomp $out if defined $out;
    return $out;
}

# ==================================================================
# 1. src/system_info.pl: get_system_info_file()
# ==================================================================
{
    my $files = [$header_file, $system_info_file];

    my $out1 = run_module_snippet($files, 'print get_system_info_file();', CLAUDE_SYSTEM_INFO_FILE => '/legacy/sys.info');
    is($out1, '/legacy/sys.info', 'get_system_info_file falls back to CLAUDE_SYSTEM_INFO_FILE');

    my $out2 = run_module_snippet($files, 'print get_system_info_file();', CODE_SYSTEM_INFO_FILE => '/modern/sys.info');
    is($out2, '/modern/sys.info', 'get_system_info_file resolves CODE_SYSTEM_INFO_FILE');

    my $out3 = run_module_snippet($files, 'print get_system_info_file();',
        CODE_SYSTEM_INFO_FILE   => '/modern/sys.info',
        CLAUDE_SYSTEM_INFO_FILE => '/legacy/sys.info'
    );
    is($out3, '/modern/sys.info', 'get_system_info_file prefers CODE_SYSTEM_INFO_FILE over CLAUDE_SYSTEM_INFO_FILE');
}

# ==================================================================
# 2. TLS prompt directives in src/system_info.pl and src/prompts.pl
# ==================================================================
{
    my $files = [$header_file, $system_info_file, $prompts_file];

    # Check $TIGER_ENV_RULES in src/prompts.pl
    my $prompt_check = <<'SNIP';
if ($TIGER_ENV_RULES =~ /always use `"\$CODE_CURL" --cacert "\$CODE_CACERT"/) {
    print "PROMPT_CODE_CURL_OK\n";
} else {
    print "PROMPT_CODE_CURL_FAIL\n";
}
SNIP
    my $out_prompt = run_module_snippet($files, $prompt_check);
    is($out_prompt, 'PROMPT_CODE_CURL_OK', '$TIGER_ENV_RULES in prompts.pl uses CODE_CURL and CODE_CACERT');

    # Check format_system_environment_rules for legacy PPC
    my $sys_rules_check = <<'SNIP';
my $rules = format_system_environment_rules({ OS => 'Mac OS X 10.4.11 Tiger', CPU => 'PowerPC G4' });
if ($rules =~ /always use `"\$CODE_CURL" --cacert "\$CODE_CACERT"/) {
    print "SYS_RULES_CODE_CURL_OK\n";
} else {
    print "SYS_RULES_CODE_CURL_FAIL\n";
}
SNIP
    my $out_sys_rules = run_module_snippet($files, $sys_rules_check);
    is($out_sys_rules, 'SYS_RULES_CODE_CURL_OK', 'format_system_environment_rules in system_info.pl uses CODE_CURL and CODE_CACERT');
}

# ==================================================================
# 3. src/tools.pl: _tool_run_shell timeout and max_output resolution
# ==================================================================
{
    my $files = [$header_file, $tool_params_file, $system_info_detect_file, $system_info_file, $prompts_file, $prompts_context_file, $json_file, $interrupt_file, $transport_file, $tools_file_file, $tools_exec_file, $tools_file];

    my $shell_snippet = <<'SNIP';
no warnings 'redefine';
$AUTO_MODE = 1;
*_execute_shell_command = sub {
    my ($cmd, $timeout, $max_out) = @_;
    print "TIMEOUT=$timeout;MAX=$max_out\n";
    return "ok";
};
_tool_run_shell({ command => 'echo test' });
SNIP

    # Timeout fallback: CLAUDE_SHELL_TIMEOUT
    my $out_t1 = run_module_snippet($files, $shell_snippet, CLAUDE_SHELL_TIMEOUT => '45');
    like($out_t1, qr/TIMEOUT=45;/, '_tool_run_shell falls back to CLAUDE_SHELL_TIMEOUT');

    # Timeout modern: CODE_SHELL_TIMEOUT
    my $out_t2 = run_module_snippet($files, $shell_snippet, CODE_SHELL_TIMEOUT => '55');
    like($out_t2, qr/TIMEOUT=55;/, '_tool_run_shell resolves CODE_SHELL_TIMEOUT');

    # Timeout precedence: CODE_SHELL_TIMEOUT over CLAUDE_SHELL_TIMEOUT
    my $out_t3 = run_module_snippet($files, $shell_snippet,
        CODE_SHELL_TIMEOUT   => '55',
        CLAUDE_SHELL_TIMEOUT => '45',
        SHELL_TIMEOUT        => '30'
    );
    like($out_t3, qr/TIMEOUT=55;/, '_tool_run_shell prefers CODE_SHELL_TIMEOUT over CLAUDE_SHELL_TIMEOUT');

    my $out_t4 = run_module_snippet($files, $shell_snippet,
        CODE_SHELL_TIMEOUT   => '',
        CLAUDE_SHELL_TIMEOUT => '45',
        SHELL_TIMEOUT        => '30'
    );
    like($out_t4, qr/TIMEOUT=45;/, '_tool_run_shell falls back to CLAUDE_SHELL_TIMEOUT when CODE_SHELL_TIMEOUT is empty');

    my $out_t5 = run_module_snippet($files, "\$ENV{SHELL_TIMEOUT} = '35';\n$shell_snippet",
        CODE_SHELL_TIMEOUT   => '',
        CLAUDE_SHELL_TIMEOUT => ''
    );
    like($out_t5, qr/TIMEOUT=35;/, '_tool_run_shell falls back to runtime SHELL_TIMEOUT when CODE_ and CLAUDE_ are empty');

    # Max output fallback: CLAUDE_SHELL_MAX_OUTPUT
    my $out_m1 = run_module_snippet($files, $shell_snippet, CLAUDE_SHELL_MAX_OUTPUT => '12000');
    like($out_m1, qr/MAX=12000/, '_tool_run_shell falls back to CLAUDE_SHELL_MAX_OUTPUT');

    # Max output modern: CODE_SHELL_MAX_OUTPUT
    my $out_m2 = run_module_snippet($files, $shell_snippet, CODE_SHELL_MAX_OUTPUT => '15000');
    like($out_m2, qr/MAX=15000/, '_tool_run_shell resolves CODE_SHELL_MAX_OUTPUT');

    # Max output precedence: CODE_SHELL_MAX_OUTPUT over CLAUDE_SHELL_MAX_OUTPUT
    my $out_m3 = run_module_snippet($files, $shell_snippet,
        CODE_SHELL_MAX_OUTPUT   => '15000',
        CLAUDE_SHELL_MAX_OUTPUT => '12000',
        SHELL_MAX_OUTPUT        => '8000'
    );
    like($out_m3, qr/MAX=15000/, '_tool_run_shell prefers CODE_SHELL_MAX_OUTPUT over CLAUDE_SHELL_MAX_OUTPUT');

    my $out_m4 = run_module_snippet($files, $shell_snippet,
        CODE_SHELL_MAX_OUTPUT   => '',
        CLAUDE_SHELL_MAX_OUTPUT => '12000',
        SHELL_MAX_OUTPUT        => '8000'
    );
    like($out_m4, qr/MAX=12000/, '_tool_run_shell falls back to CLAUDE_SHELL_MAX_OUTPUT when CODE_SHELL_MAX_OUTPUT is empty');

    my $out_m5 = run_module_snippet($files, "\$ENV{SHELL_MAX_OUTPUT} = '9000';\n$shell_snippet",
        CODE_SHELL_MAX_OUTPUT   => '',
        CLAUDE_SHELL_MAX_OUTPUT => ''
    );
    like($out_m5, qr/MAX=9000/, '_tool_run_shell falls back to runtime SHELL_MAX_OUTPUT when CODE_ and CLAUDE_ are empty');
}

# ==================================================================
# 4. src/tools.pl: _tool_fetch_url max_bytes, curl, and cacert resolution
# ==================================================================
{
    my $files = [$header_file, $tool_params_file, $system_info_detect_file, $system_info_file, $prompts_file, $prompts_context_file, $json_file, $interrupt_file, $transport_file, $tools_file_file, $tools_exec_file, $tools_file];

    # Snippet that intercepts curl execution via mock script or inspects parameters
    my $fetch_snippet = <<'SNIP';
no warnings 'redefine';
$AUTO_MODE = 1;

# Intercept system() call to inspect @cmd
my $tmpdir = tempdir(CLEANUP => 1);
my $log_file = "$tmpdir/fetch_invoked.log";

# Write a dummy mock curl that logs its execution
my $dummy_curl = "$tmpdir/dummy_curl.sh";
open my $cfh, '>', $dummy_curl or die "Cannot write dummy curl: $!";
print $cfh "#!/bin/sh\necho \"CURL_BIN=\$0 ARGS=\$*\" > \"$log_file\"\nexit 0\n";
close $cfh;
chmod 0755, $dummy_curl;

# In snippet, we test _tool_fetch_url with a valid URL
_tool_fetch_url({ url => 'https://example.com/test' });

if (-f $log_file) {
    open my $lfh, '<', $log_file;
    my $content = <$lfh>;
    close $lfh;
    print "INVOKED: $content";
} else {
    print "NO_INVOKE\n";
}
SNIP

    # 4.1 CODE_FETCH_MAX_OUTPUT vs CLAUDE_FETCH_MAX_OUTPUT
    my $fetch_max_snippet = <<'SNIP';
no warnings 'redefine';
$AUTO_MODE = 1;

my $tmpdir = tempdir(CLEANUP => 1);
my $out_body = "x" x 50000;
my $dummy_curl = "$tmpdir/dummy_curl.sh";
open my $cfh, '>', $dummy_curl or die "Cannot write dummy curl: $!";
print $cfh "#!/bin/sh\ncat << 'EOF'\n$out_body\nEOF\nexit 0\n";
close $cfh;
chmod 0755, $dummy_curl;

$CURL = $dummy_curl;
my $res = _tool_fetch_url({ url => 'https://example.com/test' });
if ($res =~ /\[Output truncated: exceeded (\d+) bytes limit\./) {
    print "FETCH_MAX=$1\n";
} else {
    print "FETCH_LEN=" . length($res) . "\n";
}
SNIP

    my $out_fm1 = run_module_snippet($files, $fetch_max_snippet, CLAUDE_FETCH_MAX_OUTPUT => '1000');
    like($out_fm1, qr/FETCH_MAX=1000/, '_tool_fetch_url falls back to CLAUDE_FETCH_MAX_OUTPUT');

    my $out_fm2 = run_module_snippet($files, $fetch_max_snippet, CODE_FETCH_MAX_OUTPUT => '2000');
    like($out_fm2, qr/FETCH_MAX=2000/, '_tool_fetch_url resolves CODE_FETCH_MAX_OUTPUT');

    my $out_fm3 = run_module_snippet($files, $fetch_max_snippet,
        CODE_FETCH_MAX_OUTPUT   => '2000',
        CLAUDE_FETCH_MAX_OUTPUT => '1000',
        FETCH_MAX_OUTPUT        => '500'
    );
    like($out_fm3, qr/FETCH_MAX=2000/, '_tool_fetch_url prefers CODE_FETCH_MAX_OUTPUT over CLAUDE_FETCH_MAX_OUTPUT');

    my $out_fm4 = run_module_snippet($files, $fetch_max_snippet,
        CODE_FETCH_MAX_OUTPUT   => '',
        CLAUDE_FETCH_MAX_OUTPUT => '1000',
        FETCH_MAX_OUTPUT        => '500'
    );
    like($out_fm4, qr/FETCH_MAX=1000/, '_tool_fetch_url falls back to CLAUDE_FETCH_MAX_OUTPUT when CODE_FETCH_MAX_OUTPUT is empty');

    my $out_fm5 = run_module_snippet($files, "\$ENV{FETCH_MAX_OUTPUT} = '750';\n$fetch_max_snippet",
        CODE_FETCH_MAX_OUTPUT   => '',
        CLAUDE_FETCH_MAX_OUTPUT => ''
    );
    like($out_fm5, qr/FETCH_MAX=750/, '_tool_fetch_url falls back to runtime FETCH_MAX_OUTPUT when CODE_ and CLAUDE_ are empty');

    # 4.2 & 4.3 Testing curl binary and cacert resolution
    my $curl_inspect_snippet = <<'SNIP';
no warnings 'redefine';
$AUTO_MODE = 1;
# We point $CURL to a recorder script that writes the command it was invoked with
my $tmpdir = tempdir(CLEANUP => 1);
my $log_file = "$tmpdir/curl_invoked.log";
$ENV{CURL_RECORDER_LOG} = $log_file;

# In _tool_fetch_url, if $curl_bin is executed, it runs:
# "$curl_bin" -s -S ...
# If $curl_bin is an executable recorder, it records $0 and @ARGV
_tool_fetch_url({ url => 'https://example.com/test' });

if (-f $log_file) {
    open my $lfh, '<', $log_file;
    my $line = <$lfh>;
    close $lfh;
    print "RECORDED: $line";
} else {
    print "RECORDED: NONE\n";
}
SNIP

    my $tmpdir = tempdir(CLEANUP => 1);
    my $dummy_recorder = "$tmpdir/recorder.sh";
    open my $rfh, '>', $dummy_recorder or die "Cannot write recorder: $!";
    print $rfh "#!/bin/sh\necho \"\$0 \$*\" >> \"\$CURL_RECORDER_LOG\"\nexit 0\n";
    close $rfh;
    chmod 0755, $dummy_recorder;

    my $legacy_curl = "$tmpdir/legacy_curl.sh";
    open my $lfh, '>', $legacy_curl or die "Cannot write legacy curl: $!";
    print $lfh "#!/bin/sh\necho \"LEGACY_CURL \$*\" >> \"\$CURL_RECORDER_LOG\"\nexit 0\n";
    close $lfh;
    chmod 0755, $legacy_curl;

    my $modern_curl = "$tmpdir/modern_curl.sh";
    open my $mfh, '>', $modern_curl or die "Cannot write modern curl: $!";
    print $mfh "#!/bin/sh\necho \"MODERN_CURL \$*\" >> \"\$CURL_RECORDER_LOG\"\nexit 0\n";
    close $mfh;
    chmod 0755, $modern_curl;

    my $out_c1 = run_module_snippet($files, $curl_inspect_snippet,
        CLAUDE_CURL => $legacy_curl
    );
    like($out_c1, qr/RECORDED: LEGACY_CURL/, '_tool_fetch_url falls back to CLAUDE_CURL');

    my $out_c2 = run_module_snippet($files, $curl_inspect_snippet,
        CODE_CURL => $modern_curl
    );
    like($out_c2, qr/RECORDED: MODERN_CURL/, '_tool_fetch_url resolves CODE_CURL');

    my $out_c3 = run_module_snippet($files, $curl_inspect_snippet,
        CODE_CURL   => $modern_curl,
        CLAUDE_CURL => $legacy_curl
    );
    like($out_c3, qr/RECORDED: MODERN_CURL/, '_tool_fetch_url prefers CODE_CURL over CLAUDE_CURL');

    my $out_c4 = run_module_snippet($files, $curl_inspect_snippet,
        CODE_CURL   => '',
        CLAUDE_CURL => $legacy_curl
    );
    like($out_c4, qr/RECORDED: LEGACY_CURL/, '_tool_fetch_url falls back to CLAUDE_CURL when CODE_CURL is empty');

    # 4.3 CODE_CACERT vs CLAUDE_CACERT
    my $dummy_cert1 = "$tmpdir/cert1.pem";
    open my $cf1, '>', $dummy_cert1; print $cf1 "cert1"; close $cf1;
    my $dummy_cert2 = "$tmpdir/cert2.pem";
    open my $cf2, '>', $dummy_cert2; print $cf2 "cert2"; close $cf2;

    my $out_ca1 = run_module_snippet($files, $curl_inspect_snippet,
        CODE_CURL     => $dummy_recorder,
        CLAUDE_CACERT => $dummy_cert1
    );
    like($out_ca1, qr/--cacert\s+['"]?$dummy_cert1['"]?/, '_tool_fetch_url falls back to CLAUDE_CACERT');

    my $out_ca2 = run_module_snippet($files, $curl_inspect_snippet,
        CODE_CURL   => $dummy_recorder,
        CODE_CACERT => $dummy_cert2
    );
    like($out_ca2, qr/--cacert\s+['"]?$dummy_cert2['"]?/, '_tool_fetch_url resolves CODE_CACERT');

    my $out_ca3 = run_module_snippet($files, $curl_inspect_snippet,
        CODE_CURL     => $dummy_recorder,
        CODE_CACERT   => $dummy_cert2,
        CLAUDE_CACERT => $dummy_cert1
    );
    like($out_ca3, qr/--cacert\s+['"]?$dummy_cert2['"]?/, '_tool_fetch_url prefers CODE_CACERT over CLAUDE_CACERT');

    my $out_ca4 = run_module_snippet($files, $curl_inspect_snippet,
        CODE_CURL     => $dummy_recorder,
        CODE_CACERT   => '',
        CLAUDE_CACERT => $dummy_cert1
    );
    like($out_ca4, qr/--cacert\s+['"]?$dummy_cert1['"]?/, '_tool_fetch_url falls back to CLAUDE_CACERT when CODE_CACERT is empty');

    # Explicit empty CODE_CACERT / CLAUDE_CACERT disables --cacert even when $CACERT is a valid file
    my $cacert_exists_snippet = $curl_inspect_snippet;
    $cacert_exists_snippet =~ s/^(_tool_fetch_url\()/\$CACERT = '$dummy_cert1';\n$1/m;

    my $out_ca5 = run_module_snippet($files, "delete \$ENV{CLAUDE_CACERT};\n$cacert_exists_snippet",
        CODE_CURL   => $dummy_recorder,
        CODE_CACERT => ''
    );
    like($out_ca5, qr/^RECORDED: /m, '_tool_fetch_url runs curl when CODE_CACERT is explicitly empty');
    unlike($out_ca5, qr/--cacert/, '_tool_fetch_url omits --cacert when CODE_CACERT is explicitly empty even if $CACERT exists');

    my $out_ca6 = run_module_snippet($files, "delete \$ENV{CODE_CACERT};\n$cacert_exists_snippet",
        CODE_CURL     => $dummy_recorder,
        CLAUDE_CACERT => ''
    );
    like($out_ca6, qr/^RECORDED: /m, '_tool_fetch_url runs curl when CLAUDE_CACERT is explicitly empty');
    unlike($out_ca6, qr/--cacert/, '_tool_fetch_url omits --cacert when CLAUDE_CACERT is explicitly empty even if $CACERT exists');

    my $out_ca7 = run_module_snippet($files, "delete \$ENV{CODE_CACERT}; delete \$ENV{CLAUDE_CACERT};\n$cacert_exists_snippet",
        CODE_CURL => $dummy_recorder
    );
    like($out_ca7, qr/--cacert\s+['"]?$dummy_cert1['"]?/, '_tool_fetch_url falls back to $CACERT when neither CODE_CACERT nor CLAUDE_CACERT exists in %ENV');
}

done_testing();
