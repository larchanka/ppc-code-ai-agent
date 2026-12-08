# Implementation Plan: Fix tools and thinking spacing (Issue #57)

## Overview
Two cosmetic REPL output fixes in the main loop (`src/main.pl`):
1. Consecutive tool-call lines must be compact (no blank line between them).
2. A blank line must separate the `User>` request from the first output that follows (the `* Thinking Ns...` status, or the first tool-call line when there is no thinking).

Target output:
```
User> what can u say about this project?

* Thinking 1s...
read_file   README.md
read_file   docker-compose.yml
list_dir   backend
list_dir   frontend
```

## Codebase findings
- Perl 5.8.6, zero CPAN. `code-agent.pl` is generated from `src/*.pl` (`perl build.pl`; CI runs `perl build.pl --check`). Never edit `code-agent.pl` by hand.
- Cause of problem 1: `src/main.pl` (tool_use branch, ~line 388) does `print "\n" . format_tool_call(...) . "\n"`. The leading `"\n"` produces a blank line before every tool call.
- Cause of problem 2: the user-input line ends with Enter; the live thinking timer (`_wait_curl_timer` in `src/transport.pl`, `"\r\033[K" . format_thinking_status`) is painted on the very next line, so there is no gap. The same applies when a tool call is the first output (no thinking block).
- The leading `"\n"` on tool calls is currently also what separates a tool call from preceding model text (`Code AI> ...`) and from a finalized thinking line. That separation must be decided explicitly, not lost by accident.
- `format_tool_call` / `format_tool_summary` (`src/ui.pl`) are pure and unit-tested in `t/tool_call_visuals.t`; their return values (no leading/trailing newline) must stay unchanged. Thinking helpers (`format_thinking_status`, `finalize_thinking_line`, `clear_thinking_line`) are tested in `t/thinking_visuals.t` and also stay unchanged.
- The REPL loop in `src/main.pl` runs inside `unless (caller)` and is not unit-testable, so spacing decisions must live in a small pure function in `src/ui.pl` that the loop calls thinly.
- Sub-agents use `format_subagent_start/tool_call/finish` (`src/ui.pl`); their boxed output already starts with its own `"\n"` and is out of scope. `confirm_tool` in `src/tools.pl` prints its own leading `"\n[Confirm] ..."`; unchanged.

## Architecture Decisions
- **Pure spacing helper** in `src/ui.pl`: `tool_call_gap($prev_kind)` returns `"\n"` only when the previous output kind is `'text'` (model prose just printed, keep a visual break) and `''` for `'prompt'`, `'thinking'`, `'tool'`, or undef. Main loop tracks `$prev_kind` (`'prompt'` at turn start, `'thinking'` after a finalized thinking line, `'text'` after a text block, `'tool'` after a tool line) and prints `tool_call_gap($prev_kind) . format_tool_call(...) . "\n"`.
- **Blank line after the user prompt** is emitted once per user turn, before the first `call_api` in the `while (1)` loop (a single `print "\n"` placed right after the user message is pushed, before the loop; not per iteration). Subsequent iterations (after tool results) get no extra blank line, so tool-call groups stay compact. Output is not TTY-gated: a blank line is harmless when piped and keeps behavior simple.
- Decision (documented, easy to flip): no blank between a finalized `* Thinking` line and the tool calls that follow, matching the issue's compact target. Text -> tool keeps a blank line.
- Do not change `format_tool_call`, thinking formatters, or the transport timer; minimal blast radius.
- No `build.pl` manifest change (no new module).

## Task List

### Phase 1: Spacing helper (foundation)
- [ ] Task 1: `tool_call_gap` in `src/ui.pl` + unit tests in `t/tool_call_visuals.t`

### Checkpoint: Helper
- [ ] `prove -I. t/tool_call_visuals.t t/thinking_visuals.t` green; 5.8.6 syntax check clean

### Phase 2: Wire into the REPL
- [ ] Task 2: Blank line between `User>` request and first thinking/tool output
- [ ] Task 3: Compact consecutive tool calls (use `tool_call_gap` in `src/main.pl`)
- [ ] Task 4: Regenerate `code-agent.pl`, regression test against generated file, docs check

### Checkpoint: Complete
- [ ] `perl build.pl && perl build.pl --check`, `perl -c code-agent.pl`, full `prove -I. t/*.t` green
- [ ] Manual run reproduces the target output from the issue

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Main loop not unit-testable | Med | Keep logic in pure `tool_call_gap`; add a source-level regression test asserting `src/main.pl`/generated file no longer contains `print "\n" . format_tool_call` and does call `tool_call_gap`; do one manual TTY run |
| Losing the text -> tool visual break | Low | `'text'` prev_kind keeps a blank line; covered by unit test |
| Perl 5.8.6 incompatibility | Med | No `//`, `say`, `state`; run `scripts/check_minimum_version.pl` |
| `code-agent.pl` drifts from `src/` | Med | Always run `perl build.pl` and `--check` |
| Tool output/confirm prompts (`[Confirm]` starts with `"\n"`) sit between tool lines in manual mode | Low | Intended; only tool-call-to-tool-call spacing from the loop is changed. Verify manually in manual (non-auto) mode |

## Open Questions
- None blocking. Assumed: blank between thinking line and first tool call is NOT wanted (compact, as in the issue example).
