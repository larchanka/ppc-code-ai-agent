#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use Test::More;
use File::Basename qw(dirname);
use File::Spec;
use Cwd qw(abs_path);
use Encode qw(decode FB_DEFAULT);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
require "$root_dir/src/system_info_detect.pl";
require "$root_dir/src/system_info.pl";
require "$root_dir/src/prompts.pl";
require "$root_dir/src/prompts_context.pl";

# ------------------------------------------------------------------
# Slice 1: Defensive guard in _wrap_cell_text
# ------------------------------------------------------------------
{
    is_deeply(_wrap_cell_text("hello world", 0), ["hello world"], "_wrap_cell_text returns text when max_len is 0");
    is_deeply(_wrap_cell_text("hello world", -5), ["hello world"], "_wrap_cell_text returns text when max_len is negative");
    is_deeply(_wrap_cell_text("hello world", undef), ["hello world"], "_wrap_cell_text returns text when max_len is undef");
    is_deeply(_wrap_cell_text(undef, 10), [''], "_wrap_cell_text returns [''] when text is undef");
    is_deeply(_wrap_cell_text("", 10), [''], "_wrap_cell_text returns [''] when text is empty");
}

# ------------------------------------------------------------------
# Slice 2: format_system_environment_rules with undef / empty hash
# ------------------------------------------------------------------
{
    my $rules_undef = format_system_environment_rules(undef);
    ok(defined $rules_undef && length($rules_undef), "format_system_environment_rules returns non-empty string for undef");
    like($rules_undef, qr/^<system_environment>\n/, "Starts with <system_environment>");
    like($rules_undef, qr/\n<\/system_environment>\n$/, "Ends with </system_environment>");

    # Fallback baseline is Tiger PowerPC
    like($rules_undef, qr/^- OS:\s+Mac OS X 10\.4\.11 Tiger/m, "Fallback OS is Tiger");
    like($rules_undef, qr/^- Host:\s+localhost, Power Macintosh/m, "Fallback Host is localhost Power Macintosh");
    like($rules_undef, qr/^- Hardware:\s+ppc7450 \(PowerPC G4\), 1 core,\s+RAM:\s+512 MB/m, "Fallback Hardware has G4 and 512 MB RAM");
    like($rules_undef, qr/^- Shell:\s+Bash 2\.05b.*no `declare -A` or `\|\&`.*BSD userland/m, "Fallback Shell notes Bash 2.05b limitations and BSD userland");
    like($rules_undef, qr/^- HTTPS:\s+Stock curl fails TLS; always use `"\$CODE_CURL" --cacert "\$CODE_CACERT" \.\.\.`\./m, "Fallback HTTPS specifies CODE_CURL");
    like($rules_undef, qr/^- Toolchain:\s+Perl v5\.8\.6.*Python 2\.3\.5/m, "Fallback Toolchain lists Perl 5.8.6 and Python 2.3.5");

    my $rules_empty = format_system_environment_rules({});
    is($rules_empty, $rules_undef, "Empty hash produces identical fallback baseline as undef");
}

# ------------------------------------------------------------------
# Slice 3: Full profile formatting (Leopard PowerPC G4)
# ------------------------------------------------------------------
{
    my %leopard = (
        OS     => 'Mac OS X 10.5.8 Leopard (Build 9L31a) - Darwin 9.8.0',
        Host   => 'ibook-g4-van-ibook.local, Power Macintosh',
        CPU    => 'ppc7450 (PowerPC G4), 1 core',
        RAM    => '768 MB (805306368 bytes)',
        Bash   => '3.2.17(1)-release (powerpc-apple-darwin9)',
        Perl   => 'v5.8.8 (darwin-thread-multi-2level)',
        Python => '2.5.1 (default python), 2.7.18, 3.10.20',
    );

    my $rules = format_system_environment_rules(\%leopard);
    like($rules, qr/<system_environment>/, "Contains opening tag");
    like($rules, qr/<\/system_environment>/, "Contains closing tag");
    like($rules, qr/^- OS:\s+Mac OS X 10\.5\.8 Leopard \(Build 9L31a\) - Darwin 9\.8\.0/m, "Matches Leopard OS");
    like($rules, qr/^- Host:\s+ibook-g4-van-ibook\.local, Power Macintosh/m, "Matches Leopard Host");
    like($rules, qr/^- Hardware:\s+ppc7450 \(PowerPC G4\), 1 core,\s+RAM:\s+768 MB \(805306368 bytes\)/m, "Matches Leopard Hardware");
    like($rules, qr/^- Shell:\s+Bash 3\.2\.17.*\(no `declare -A` or `\|\&`\), BSD userland \(`sed -i ''`, `find \.`, no `grep -P`\)\./m, "Tailors Bash 3.2 shell and BSD userland");
    like($rules, qr/^- HTTPS:\s+Stock curl fails TLS; always use `"\$CODE_CURL" --cacert "\$CODE_CACERT" \.\.\.`\./m, "Identifies PowerPC Leopard curl TLS requirement");
    like($rules, qr/^- Toolchain:\s+Perl v5\.8\.8 \(darwin-thread-multi-2level\), Python: 2\.5\.1 \(default python\), 2\.7\.18, 3\.10\.20 \(use `python3` for Python 3 scripts\)\./m, "Toolchain advises using python3 for Python 3 scripts");
}

# ------------------------------------------------------------------
# Slice 4: Modern Linux profile (Bash 5, GNU userland, TLS curl)
# ------------------------------------------------------------------
{
    my %linux = (
        OS     => 'Ubuntu 22.04.3 LTS - Linux 5.15.0-88-generic',
        Host   => 'build-server, x86_64',
        CPU    => 'AMD EPYC 7763, 16 cores',
        RAM    => '64 GB (68719476736 bytes)',
        Bash   => '5.1.16(1)-release (x86_64-pc-linux-gnu)',
        Perl   => 'v5.34.0 (x86_64-linux-gnu-thread-multi)',
        Python => '3.10.12 (default python)',
    );

    my $rules = format_system_environment_rules(\%linux);
    like($rules, qr/^- OS:\s+Ubuntu 22\.04\.3 LTS - Linux 5\.15\.0-88-generic/m, "Matches Ubuntu Linux OS");
    like($rules, qr/^- Host:\s+build-server, x86_64/m, "Matches Linux Host");
    like($rules, qr/^- Hardware:\s+AMD EPYC 7763, 16 cores,\s+RAM:\s+64 GB/m, "Matches Linux Hardware");
    like($rules, qr/^- Shell:\s+Bash 5\.1\.16, GNU userland \(`sed -i`, `grep -P` supported\)\./m, "Shell specifies GNU userland without Bash < 4 warnings");
    unlike($rules, qr/no `declare -A`/, "Does not warn about declare -A on Bash 5");
    like($rules, qr/^- HTTPS:\s+System curl supports TLS; standard curl commands work directly\./m, "Modern Linux curl supports TLS natively");
    like($rules, qr/^- Toolchain:\s+Perl v5\.34\.0 \(x86_64-linux-gnu-thread-multi\), Python: 3\.10\.12 \(default python\)\./m, "Toolchain shows Python 3 default");
}

# ------------------------------------------------------------------
# Slice 5: Modern macOS profile (Apple Silicon, Bash 3.2, TLS curl)
# ------------------------------------------------------------------
{
    my %macos_m3 = (
        OS     => 'macOS 14.5 Sonoma (Build 23F79) - Darwin 23.5.0',
        Host   => 'm3-macbook.local, arm64',
        CPU    => 'Apple M3, 8 cores',
        RAM    => '24 GB (25769803776 bytes)',
        Bash   => '3.2.57(1)-release (arm64-apple-darwin23)',
        Perl   => 'v5.34.1 (darwin-thread-multi-2level)',
        Python => '3.11.9 (default python)',
    );

    my $rules = format_system_environment_rules(\%macos_m3);
    like($rules, qr/^- OS:\s+macOS 14\.5 Sonoma/m, "Matches Sonoma OS");
    like($rules, qr/^- Host:\s+m3-macbook\.local, arm64/m, "Matches arm64 Host");
    like($rules, qr/^- Hardware:\s+Apple M3, 8 cores,\s+RAM:\s+24 GB/m, "Matches Apple M3 Hardware");
    like($rules, qr/^- Shell:\s+Bash 3\.2\.57.*\(no `declare -A` or `\|\&`\), BSD userland/m, "Warns about macOS default Bash 3.2 limitation and BSD userland");
    like($rules, qr/^- HTTPS:\s+System curl supports TLS; standard curl commands work directly\./m, "Modern macOS curl supports TLS directly");
    like($rules, qr/^- Toolchain:\s+Perl v5\.34\.1.*Python: 3\.11\.9/m, "Toolchain shows Python 3 default");
}

# ------------------------------------------------------------------
# Slice 6: Partial info fallback
# ------------------------------------------------------------------
{
    my %partial = (
        OS => 'Debian GNU/Linux 12 - Linux 6.1.0',
    );

    my $rules = format_system_environment_rules(\%partial);
    like($rules, qr/^- OS:\s+Debian GNU\/Linux 12 - Linux 6\.1\.0/m, "Uses provided OS");
    like($rules, qr/^- Host:\s+localhost, Power Macintosh/m, "Falls back to default Host when missing");
    like($rules, qr/^- Shell:.*GNU userland/m, "Adapts shell to GNU userland based on Linux OS");

    # Empty string values trigger graceful fallback to defaults
    my %empty_vals = (
        OS   => '',
        Host => '',
        CPU  => '',
        RAM  => '',
        Bash => '',
        Perl => '',
        Python => '',
    );
    my $rules_empty_vals = format_system_environment_rules(\%empty_vals);
    like($rules_empty_vals, qr/^- OS:\s+Mac OS X 10\.4\.11 Tiger/m, "Empty string value falls back to default");
    like($rules_empty_vals, qr/^- Toolchain:\s+Perl v5\.8\.6.*Python 2\.3\.5/m, "Empty toolchain falls back to default");

    # Not installed Python
    my %no_py = (
        Python => 'Not installed',
    );
    my $rules_no_py = format_system_environment_rules(\%no_py);
    like($rules_no_py, qr/^- Toolchain:\s+Perl v5\.8\.6.*Python:\s+Not installed\./m, "Formats 'Not installed' Python cleanly");
}

# ------------------------------------------------------------------
# Slice 7: build_system_prompt with dynamic profile & project context
# ------------------------------------------------------------------
{
    my %leopard = (
        OS     => 'Mac OS X 10.5.8 Leopard (Build 9L31a) - Darwin 9.8.0',
        Host   => 'ibook-g4-van-ibook.local, Power Macintosh',
        CPU    => 'ppc7450 (PowerPC G4), 1 core',
        RAM    => '768 MB (805306368 bytes)',
        Bash   => '3.2.17(1)-release (powerpc-apple-darwin9)',
        Perl   => 'v5.8.8 (darwin-thread-multi-2level)',
        Python => '2.5.1 (default python), 2.7.18, 3.10.20',
    );

    my $prompt = build_system_prompt(\%leopard, "# Context: Test project");
    ok(defined $prompt && length $prompt, "build_system_prompt returns non-empty string");

    # Dynamic persona opening
    like($prompt, qr/^You are a concise coding agent on Mac OS X 10\.5\.8 Leopard \(Build 9L31a\) - Darwin 9\.8\.0 \(ppc7450 \(PowerPC G4\), 1 core\)\./m,
        "build_system_prompt adapts persona to detected OS and CPU");

    # Tool boundaries list
    like($prompt, qr/Tools are strictly limited to: read_file, write_file, edit_file, list_dir, grep, glob, run_shell, fetch_url, invoke_subagent\b/,
        "build_system_prompt includes standard tool list");

    # Standard sections
    like($prompt, qr/<turn_economy>/, "Contains <turn_economy>");
    like($prompt, qr/<task_completion>/, "Contains <task_completion>");
    like($prompt, qr/<communication>/, "Contains <communication>");
    like($prompt, qr/<file_editing>/, "Contains <file_editing>");
    like($prompt, qr/<code_quality>/, "Contains <code_quality>");
    like($prompt, qr/<destructive_actions>/, "Contains <destructive_actions>");
    like($prompt, qr/<tool_boundaries>/, "Contains <tool_boundaries>");
    like($prompt, qr/<security>/, "Contains <security>");

    # Replaces static <tiger_env> with dynamic <system_environment>
    like($prompt, qr/<system_environment>/, "Contains dynamic <system_environment>");
    unlike($prompt, qr/<tiger_env>/, "Does not contain static <tiger_env>");
    like($prompt, qr/^- OS:\s+Mac OS X 10\.5\.8 Leopard/m, "Includes detected OS in <system_environment>");

    # Appends project context
    like($prompt, qr/# Context: Test project\s*$/, "Appends project context at the end");
}

# ------------------------------------------------------------------
# Slice 8: build_system_prompt with Linux & fallback guarantees
# ------------------------------------------------------------------
{
    my %linux = (
        OS     => 'Ubuntu 22.04.3 LTS - Linux 5.15.0-88-generic',
        Host   => 'server1, x86_64',
        CPU    => 'AMD EPYC 7763, 16 cores',
        RAM    => '64 GB (68719476736 bytes)',
        Bash   => '5.1.16(1)-release (x86_64-pc-linux-gnu)',
        Perl   => 'v5.34.0 (x86_64-linux-gnu-thread-multi)',
        Python => '3.10.12 (default python)',
    );

    my $prompt_linux = build_system_prompt(\%linux);
    like($prompt_linux, qr/^You are a concise coding agent on Ubuntu 22\.04\.3 LTS - Linux 5\.15\.0-88-generic \(AMD EPYC 7763, 16 cores\)\./m,
        "build_system_prompt adapts persona to Linux OS and CPU");
    like($prompt_linux, qr/GNU userland/, "Linux system prompt specifies GNU userland");

    # Fallback when $info is undef or empty
    my $prompt_undef = build_system_prompt(undef);
    ok(defined $prompt_undef && length $prompt_undef, "build_system_prompt handles undef info gracefully");
    like($prompt_undef, qr/^You are a concise coding agent on .+\./m, "Persona line exists on undef fallback");
    like($prompt_undef, qr/<system_environment>/, "Fallback contains <system_environment>");

    my $prompt_empty = build_system_prompt({});
    ok(defined $prompt_empty && length $prompt_empty, "build_system_prompt handles empty hash info gracefully");
    like($prompt_empty, qr/<system_environment>/, "Empty hash fallback contains <system_environment>");
}

# ------------------------------------------------------------------
# Slice 9: build_subagent_prompt for 'plan' and 'build'
# ------------------------------------------------------------------
{
    my %leopard = (
        OS     => 'Mac OS X 10.5.8 Leopard (Build 9L31a) - Darwin 9.8.0',
        Host   => 'ibook-g4-van-ibook.local, Power Macintosh',
        CPU    => 'ppc7450 (PowerPC G4), 1 core',
        RAM    => '768 MB (805306368 bytes)',
        Bash   => '3.2.17(1)-release (powerpc-apple-darwin9)',
        Perl   => 'v5.8.8 (darwin-thread-multi-2level)',
        Python => '2.5.1 (default python), 2.7.18, 3.10.20',
    );

    # Plan subagent
    my $plan_prompt = build_subagent_prompt('plan', \%leopard, "# Instructions");
    like($plan_prompt, qr/^You are a read-only 'plan' sub-agent on Mac OS X 10\.5\.8 Leopard \(Build 9L31a\) - Darwin 9\.8\.0 \(ppc7450 \(PowerPC G4\), 1 core\)\./m,
        "build_subagent_prompt ('plan') adapts persona line dynamically");
    like($plan_prompt, qr/Tools are strictly limited to: read_file, list_dir, grep, glob\./,
        "build_subagent_prompt ('plan') lists read-only tools");
    like($plan_prompt, qr/<system_environment>/, "Plan prompt includes dynamic <system_environment>");
    unlike($plan_prompt, qr/<tiger_env>/, "Plan prompt does not include <tiger_env>");
    like($plan_prompt, qr/<tool_boundaries>/, "Plan prompt includes <tool_boundaries>");
    like($plan_prompt, qr/<security>/, "Plan prompt includes <security>");
    like($plan_prompt, qr/# Instructions\s*$/, "Plan prompt appends project context");

    # Build subagent
    my $build_prompt = build_subagent_prompt('build', \%leopard, "# Build Context");
    like($build_prompt, qr/^You are a 'build' implementation sub-agent on Mac OS X 10\.5\.8 Leopard \(Build 9L31a\) - Darwin 9\.8\.0 \(ppc7450 \(PowerPC G4\), 1 core\)\./m,
        "build_subagent_prompt ('build') adapts persona line dynamically");
    like($build_prompt, qr/Tools are strictly limited to: read_file, write_file, edit_file, list_dir, grep, glob, run_shell, fetch_url\b/,
        "build_subagent_prompt ('build') lists implementation tools");
    like($build_prompt, qr/<task_completion>/, "Build prompt includes <task_completion>");
    like($build_prompt, qr/<file_editing>/, "Build prompt includes <file_editing>");
    like($build_prompt, qr/<system_environment>/, "Build prompt includes dynamic <system_environment>");
    unlike($build_prompt, qr/<tiger_env>/, "Build prompt does not include <tiger_env>");
    like($build_prompt, qr/# Build Context\s*$/, "Build prompt appends project context");

    # Default type (undef / empty string) defaults to 'build'
    my $def_prompt = build_subagent_prompt(undef, \%leopard);
    like($def_prompt, qr/^You are a 'build' implementation sub-agent/m,
        "build_subagent_prompt defaults to 'build' when type is undef");
}

# ------------------------------------------------------------------
# Slice 10: Backward compatibility & dynamic integration
# ------------------------------------------------------------------
{
    our ($SYSTEM_PROMPT, $SUBAGENT_PLAN_PROMPT, $SUBAGENT_BUILD_PROMPT);

    # Static constants remain 100% backward compatible for existing tests
    ok(defined $SYSTEM_PROMPT, '$SYSTEM_PROMPT is defined');
    like($SYSTEM_PROMPT, qr/PowerPC G4 Mac \(Mac OS X 10\.4 Tiger\)/,
        '$SYSTEM_PROMPT retains standard Tiger fallback persona');
    like($SYSTEM_PROMPT, qr/<tiger_env>/, '$SYSTEM_PROMPT retains <tiger_env>');

    ok(defined $SUBAGENT_PLAN_PROMPT, '$SUBAGENT_PLAN_PROMPT is defined');
    like($SUBAGENT_PLAN_PROMPT, qr/Mac OS X 10\.4 Tiger \(PowerPC\)/,
        '$SUBAGENT_PLAN_PROMPT retains standard Tiger fallback persona');

    ok(defined $SUBAGENT_BUILD_PROMPT, '$SUBAGENT_BUILD_PROMPT is defined');
    like($SUBAGENT_BUILD_PROMPT, qr/<tiger_env>/,
        '$SUBAGENT_BUILD_PROMPT retains <tiger_env>');

    # get_effective_system_prompt(undef) uses dynamic system info
    my $eff = get_effective_system_prompt();
    like($eff, qr/<system_environment>/, 'get_effective_system_prompt() includes dynamic <system_environment>');
    unlike($eff, qr/<tiger_env>/, 'get_effective_system_prompt() does not include static <tiger_env>');

    # get_effective_system_prompt with custom base preserves it
    my $custom_eff = get_effective_system_prompt("Custom test prompt.");
    like($custom_eff, qr/^Custom test prompt\./, 'get_effective_system_prompt preserves explicit custom base');

    # get_subagent_system_prompt uses dynamic prompt and includes budget note
    my $sub_plan_dyn = get_subagent_system_prompt('plan', 25);
    like($sub_plan_dyn, qr/You are a read-only 'plan' sub-agent on/m, 'get_subagent_system_prompt (plan) is dynamic');
    like($sub_plan_dyn, qr/maximum budget of 25 turns/, 'get_subagent_system_prompt includes budget note');
    like($sub_plan_dyn, qr/<system_environment>/, 'get_subagent_system_prompt includes <system_environment>');

    my $sub_build_dyn = get_subagent_system_prompt('build', 35);
    like($sub_build_dyn, qr/You are a 'build' implementation sub-agent on/m, 'get_subagent_system_prompt (build) is dynamic');
    like($sub_build_dyn, qr/maximum budget of 35 turns/, 'get_subagent_system_prompt includes budget note');
    like($sub_build_dyn, qr/<system_environment>/, 'get_subagent_system_prompt includes <system_environment>');
}

done_testing();
