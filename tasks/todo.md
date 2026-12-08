# Implementation Todo: Fix tools and thinking spacing (Issue #57)

Conventions for every task: TDD (test first), Perl 5.8.6 syntax only (no `//`, `say`, `state`), edit `src/*.pl` only, then `perl build.pl && perl build.pl --check && perl -c code-agent.pl && prove -I. t/*.t` and `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`.

## Phase 1: Foundation
- [x] **Task 1 (S): `tool_call_gap` helper.** Add `sub tool_call_gap { my ($prev_kind) = @_; ... }` to `src/ui.pl` next to `format_tool_call`: returns `"\n"` when `$prev_kind eq 'text'`, otherwise `''` (for `'prompt'`, `'thinking'`, `'tool'`, undef, unknown). Write tests first in `t/tool_call_visuals.t`.
  - AC: `tool_call_gap('text') eq "\n"`; `'prompt'`, `'thinking'`, `'tool'`, undef all return `''`; `format_tool_call`/`format_tool_summary` outputs unchanged.
  - Verify: `prove -I. t/tool_call_visuals.t t/thinking_visuals.t`.
  - Deps: none. Files: `src/ui.pl`, `t/tool_call_visuals.t`.
- [ ] **Checkpoint - Helper**: existing visual tests green; min-version check clean.

## Phase 2: Wire into REPL
- [x] **Task 2 (S): blank line after user request.** In `src/main.pl`, after `push @{$session->{messages}}, { role => 'user', ... }` and before `while (1)`, `print "\n";` (once per user turn). Do not print it per loop iteration.
  - AC: `User> ...` is followed by one empty line, then `* Thinking Ns...` (or the first tool line when no thinking). No extra blank between iterations.
  - Verify: add regression test (e.g. `t/tool_call_visuals.t` or new `t/spacing_layout.t`) asserting the loop in `src/main.pl` prints `"\n"` before the first `call_api`; manual TTY check.
  - Deps: none. Files: `src/main.pl`, test file.
- [x] **Task 3 (S): compact tool calls.** In the `tool_use` branch of `src/main.pl`, replace `print "\n" . format_tool_call(...) . "\n"` with `print tool_call_gap($prev_kind) . format_tool_call(...) . "\n"`. Track `my $prev_kind = 'prompt';` per iteration set to `'thinking'` if a thinking line was finalized, `'text'` after a text block, `'tool'` after a tool line.
  - AC: consecutive tool calls print on adjacent lines; text followed by a tool call keeps one blank line; behavior with parallel tool calls (4 in a row, as in the issue) matches the target output.
  - Verify: regression test that `src/main.pl` no longer contains `print "\n" . format_tool_call` and uses `tool_call_gap`; manual TTY check in both auto and manual mode.
  - Deps: 1, 2. Files: `src/main.pl`, test file.
- [x] **Task 4 (S): regenerate and verify.** Run `perl build.pl` to regenerate `code-agent.pl`; confirm `--check` passes; run full test suite; check README/AGENTS.md for any documented sample output that shows the old spacing and update if present.
  - AC: `code-agent.pl` in sync with `src/`; all tests pass; Perl 5.8.6 check clean.
  - Verify: `perl build.pl --check && perl -c code-agent.pl && prove -I. t/*.t`.
  - Deps: 1-3. Files: `code-agent.pl` (generated), docs if needed.
- [ ] **Checkpoint - Complete**: full suite green; manual run of `perl code-agent.pl` with a prompt that triggers several `read_file`/`list_dir` calls shows the exact target layout from the issue (blank after `User>`, no blank between tool lines).
