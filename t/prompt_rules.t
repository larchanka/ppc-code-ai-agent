#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";
system($^X, "$root_dir/build.pl") == 0 or die "build.pl failed";
require "$root_dir/code-agent.pl";

our ($SUBAGENT_MAX_TURNS, $SYSTEM_PROMPT, $SUBAGENT_PLAN_PROMPT, $SUBAGENT_BUILD_PROMPT);
my $main  = build_system_prompt();
my $build = build_subagent_prompt('build');
my $plan  = build_subagent_prompt('plan');

# Role-specific tool boundaries
unlike($plan, qr/Tools are strictly limited to:[^\n]*(?:run_shell|write_file|invoke_subagent)/, 'plan boundaries omit write/shell/subagent tools');
unlike($build, qr/Tools are strictly limited to:[^\n]*invoke_subagent/, 'build boundaries omit invoke_subagent');
like($main, qr/Tools are strictly limited to:[^\n]*invoke_subagent/, 'main boundaries include invoke_subagent');

# Rules 5-7: verification, precedence, git/scope discipline
for my $p ([main => $main], [build => $build], [static => $SYSTEM_PROMPT]) {
    my ($n, $t) = @$p;
    like($t, qr/verify it with the project's own test/, "$n prompt requires verification");
    like($t, qr/override persistence/, "$n prompt gives safety precedence");
    like($t, qr/Do not git commit, push/, "$n prompt forbids unrequested git writes");
}

# Rule 8: briefs, delegation threshold, and report formats
like($main, qr/more than 2-3 sequential tool turns/, 'main prompt delegates tasks needing >2-3 sequential tool turns');
like($main, qr/simple 1-3 step tasks/, 'main prompt keeps simple 1-3 step tasks in main loop');
like($main, qr/self-contained/, 'main prompt asks for self-contained briefs');
like($main, qr/spot-check/, 'main prompt asks to spot-check sub-agent summaries');
like($plan, qr/Final report format: Findings/, 'plan prompt defines report format');
like($build, qr/Final report format: Changes made/, 'build prompt defines report format');

# Rule 9: output size, all roles
like($_, qr/<output_size>.*<\/output_size>/s, 'prompt has <output_size> block') for ($main, $build, $plan, $SUBAGENT_PLAN_PROMPT);

# Security carve-out for installed skills
like($main, qr/skills offered in your context/, 'security rules exempt installed skills');
unlike($plan, qr/<available_skills>/, 'plan prompt does not name <available_skills>');

# Items 10-11: plain-language style rule, single turn-budget source
unlike($main, qr/contrastive/i, 'no contrastive-framing jargon');
like($main, qr/\b\Q$SUBAGENT_MAX_TURNS\E-turn max/, 'main prompt uses SUBAGENT_MAX_TURNS');
like(get_subagent_graceful_exit_warning(), qr/Turn 47 of 50/, 'default warning fires 3 turns before the budget');
like(get_subagent_graceful_exit_warning(undef, 20), qr/Turn 17 of 20/, 'default warning follows custom budget');

# Imported rules: dedicated tools, act-on-enough-info, own processes, injection, exfiltration, compaction
like($_, qr/instead of cat, find, sed, or grep inside run_shell/, 'RW prompt prefers dedicated tools over shell') for ($main, $build);
unlike($plan, qr/run_shell|edit_file|fetch_url|curl \| sh/, 'plan prompt omits write/shell/network tool rules');
like($build, qr/You cannot ask the user questions/, 'build prompt instructs reporting blockers to parent instead of asking user');
unlike($build, qr/skills offered in your context/, 'build prompt does not reference main-only skills context');
like($main, qr/Once you have enough information to act, act/, 'main prompt tells agent to act on enough info');
like($build, qr/Stop only processes you started/, 'build prompt limits process killing');
like($_, qr/quote it briefly, name its source/, 'prompt surfaces injection attempts') for ($main, $build, $plan);
like($_, qr/exfiltration channels.*curl \| sh/s, 'RW prompt covers exfiltration and download-exec') for ($main, $build);
like($main, qr/Old tool results may be truncated/, 'main prompt explains compaction');

# edit_file prompt docs: old_string, new_string, replace_all; no stale target/line-range instructions
like($main, qr/\bold_string\b.*\bnew_string\b.*\breplace_all\b/s, 'main prompt documents old_string, new_string, and replace_all');
unlike($main, qr/end_line\s*=\s*start_line\s*-\s*1/, 'main prompt removes stale end_line = start_line - 1 instruction');
unlike($main, qr/edit_file supports `target`/i, 'main prompt removes stale target instruction');

# Per-session scratch directory: prompt rule and placement at end of effective prompt
like($_, qr/Scratch directory.*instead of the workspace/, 'RW prompt directs temp scripts to Scratch directory') for ($main, $build);
unlike($plan, qr/Scratch directory/, 'read-only plan prompt omits Scratch directory rule');
{
    our $CURRENT_SESSION;
    local $CURRENT_SESSION = { id => 'test-scratch-1234' };
    my $sdir = get_session_scratch_dir();
    like($sdir, qr{/code-agent-test-scratch-1234$}, 'get_session_scratch_dir builds per-session path');
    my $eff = get_effective_system_prompt("BASE", '/nonexistent', '/nonexistent', 0, 0);
    like($eff, qr/\nScratch directory: \Q$sdir\E\n\z/, 'Scratch directory is appended at the very end of effective prompt');
}

done_testing();
