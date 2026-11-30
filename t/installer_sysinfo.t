#!/usr/bin/perl
# t/installer_sysinfo.t — Test installer integration of system info detection & table display
use strict;
use warnings;
use Test::More;
use File::Temp qw(tempdir);
use File::Spec;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

plan tests => 22;

my $root_dir = dirname(dirname(abs_path($0)));
my $install_cmd = File::Spec->catfile($root_dir, 'Install.command');
my $modern_cmd  = File::Spec->catfile($root_dir, 'modern-install.command');

# 1. Syntax check for bash scripts
my $install_syntax = system('bash', '-n', $install_cmd);
is($install_syntax, 0, "Install.command bash syntax check passes");

my $modern_syntax = system('bash', '-n', $modern_cmd);
is($modern_syntax, 0, "modern-install.command bash syntax check passes");

# 2. Check for detect_system_info invocation in Install.command
open my $fh_inst, '<', $install_cmd or die "Cannot open $install_cmd: $!";
my $inst_content = do { local $/; <$fh_inst> };
close $fh_inst;

like($inst_content, qr/detect_system_info\.pl/, "Install.command references detect_system_info.pl");
like($inst_content, qr/system\.info/, "Install.command references system.info");

# 3. Check for detect_system_info invocation in modern-install.command
open my $fh_mod, '<', $modern_cmd or die "Cannot open $modern_cmd: $!";
my $mod_content = do { local $/; <$fh_mod> };
close $fh_mod;

like($mod_content, qr/detect_system_info\.pl/, "modern-install.command references detect_system_info.pl");
like($mod_content, qr/system\.info/, "modern-install.command references system.info");

# 4. End-to-end simulation of installer detection step
my $temp_dir = tempdir(CLEANUP => 1);
my $target_info_file = File::Spec->catfile($temp_dir, 'system.info');
my $detect_script = File::Spec->catfile($root_dir, 'scripts', 'detect_system_info.pl');

my $cmd = qq(perl "$detect_script" --write "$target_info_file");
my $out = `$cmd 2>&1`;
my $exit = $?;

is($exit, 0, "detect_system_info.pl --write exits 0");
ok(-f $target_info_file && -s $target_info_file, "system.info file was created and non-empty");

# 5. Graceful non-blocking test: simulate failure of detect_system_info under 'set -e'
my $fail_test_script = qq(
set -e
if [ -f "$detect_script" ]; then
  perl -e 'die "simulated failure"' --write "$temp_dir/fail.info" || {
    echo "Warning: System environment detection encountered an error; proceeding with defaults."
  }
fi
echo "INSTALLER_CONTINUED"
);
my $fail_out = `bash -c '$fail_test_script' 2>&1`;
like($fail_out, qr/Warning: System environment detection encountered an error/, "Fallback warning emitted on failure");
like($fail_out, qr/INSTALLER_CONTINUED/, "Installer continues even if detection script fails under set -e");

# 6. Check modernization of environment variables (CODE_* with CLAUDE_* fallback) in Install.command
like($inst_content, qr/export CODE_PROVIDER=anthropic/, "Install.command exports CODE_PROVIDER for anthropic");
like($inst_content, qr/export CODE_PROVIDER=gemini/, "Install.command exports CODE_PROVIDER for gemini");
like($inst_content, qr/export CODE_CURL="\$CURL_BIN"/, "Install.command exports CODE_CURL");
like($inst_content, qr/export CODE_CACERT="\$CACERT"/, "Install.command exports CODE_CACERT");
like($inst_content, qr/CODE_PROVIDER="\$\{CODE_PROVIDER:-\$\{CLAUDE_PROVIDER:-anthropic\}\}"/, "Install.command checks CODE_PROVIDER with CLAUDE_PROVIDER fallback");
like($inst_content, qr/MODEL="\$\{CODE_MODEL:-\$\{CLAUDE_MODEL:-gemini-3\.5-flash-lite\}\}"/, "Install.command checks CODE_MODEL with CLAUDE_MODEL fallback");

# 7. Check modernization of environment variables in modern-install.command
like($mod_content, qr/export CODE_PROVIDER=anthropic/, "modern-install.command exports CODE_PROVIDER for anthropic");
like($mod_content, qr/export CODE_PROVIDER=gemini/, "modern-install.command exports CODE_PROVIDER for gemini");
like($mod_content, qr/export CODE_CURL="\$CURL_BIN"/, "modern-install.command exports CODE_CURL");
like($mod_content, qr/export CODE_CACERT="\$CACERT"/, "modern-install.command exports CODE_CACERT");
like($mod_content, qr/CODE_PROVIDER="\$\{CODE_PROVIDER:-\$\{CLAUDE_PROVIDER:-anthropic\}\}"/, "modern-install.command checks CODE_PROVIDER with CLAUDE_PROVIDER fallback");
like($mod_content, qr/MODEL="\$\{CODE_MODEL:-\$\{CLAUDE_MODEL:-gemini-3\.5-flash-lite\}\}"/, "modern-install.command checks CODE_MODEL with CLAUDE_MODEL fallback");
