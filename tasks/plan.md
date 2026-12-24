# Implementation Plan: Live Elapsed Timer During `run_shell`

## Overview
Add a live, single-line elapsed timer (`* Running run_shell <N>s...`) to `run_shell` execution in `ppc-claude-agent` when running in an interactive TTY. The timer mirrors the existing API thinking timer (`* Thinking <N>s...` in `src/transport.pl` and `src/ui.pl`), activates only after user confirmation (during actual command execution in `_execute_shell_command` / `_wait_forked_child`), updates once per second in-place via `\r\033[K`, and clears the line cleanly upon completion, timeout, or double-Esc interrupt.

## Architecture Decisions
- **Reuse UI dimming/clearing conventions (`src/ui.pl`):** Add `format_running_status($name, $elapsed)` in `src/ui.pl` using the same `$COLOR_DIM` / `$COLOR_RESET` wrapping and `elapsed < 1` clamping to `1` as `format_thinking_status($elapsed)`. Extract a small shared `_format_dim_status($text)` helper so both `format_thinking_status` and `format_running_status` share the ANSI dim-wrapping logic without duplication.
- **Integrate timer into `_wait_forked_child` (`src/tools_exec.pl`):** `_execute_shell_command` already forks a child process and polls `waitpid($pid, WNOHANG)` every 50ms in `_wait_forked_child`. Accepting an optional leading options hashref (`{ timer_label => 'run_shell' }`) in `_wait_forked_child` keeps existing callers (like `_tool_fetch_url`) backwards-compatible while letting `run_shell` drive the live timer in the existing poll loop.
- **Post-confirmation scope:** Placing the timer in `_execute_shell_command` (after `confirm_tool()` returns) ensures the elapsed timer only counts actual shell execution time and never interferes with interactive `y/N` confirmation prompts.
- **TTY gating & testability:** Gate timer output on `_is_tty_active()` (which honors `CODE_TEST_TTY` / `CLAUDE_TEST_TTY` before `-t STDOUT`), matching `call_api` and `startup_status`. Set `local $| = 1;` while polling so updates flush immediately.
- **Clean line teardown:** Track whether the timer was printed (`$printed_timer`) and emit `clear_thinking_line()` (`\r\033[K`) before returning on normal exit, timeout, or interrupt (`check_interrupt()`).
- **Perl 5.8.6 & 500-line compliance:** All changes stay in `src/ui.pl` (366 lines) and `src/tools_exec.pl` (243 lines), well under the 500-line limit, with zero external dependencies and strict Perl 5.8.6 syntax. Rebuild `code-agent.pl` via `perl build.pl`.

## Task List

### Phase 1: UI Formatting Helper
- [ ] Task 1: Add `format_running_status` and shared dim-status helper in `src/ui.pl`

### Phase 2: Shell Execution Live Timer
- [ ] Task 2: Add live elapsed timer support to `_wait_forked_child` and `_execute_shell_command` in `src/tools_exec.pl`, then rebuild `code-agent.pl`

### Checkpoint: Build & Core Verification
- [ ] `perl build.pl` succeeds and `perl build.pl --check` passes
- [ ] `perl -c code-agent.pl` passes
- [ ] Existing shell and UI tests pass (`prove -I. t/shell_timeout_truncation.t t/thinking_visuals.t t/tool_call_visuals.t t/interrupt_double_esc.t`)

### Phase 3: Tests & Full Suite Verification
- [ ] Task 3: Create `t/run_shell_timer.t` covering formatting, live TTY timer output, non-TTY suppression, timeout cleanup, and interrupt cleanup
- [ ] Checkpoint: Full verification (`prove -I. t/*.t`, `check_minimum_version.pl`, `check_line_limit.pl`, and context graph refresh)

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Fast shell commands (< 50ms) briefly flash and clear `1s...` | Low | `waitpid($pid, WNOHANG)` is checked *before* printing the timer on each iteration, so commands that exit immediately never print the timer; anything still running clears cleanly on exit. |
| Leftover timer text on timeout or double-Esc interrupt | Medium | Clear the timer line (`\r\033[K`) in `_wait_forked_child` on every exit path (normal return, timeout, and before `die_if_interrupted()`). |
| `fork()` unavailable fallback (`_execute_shell_fallback`) | Low | Backtick fallback blocks synchronously and cannot poll; timer is naturally skipped when `fork()` fails, preserving fallback behavior. |
| Module load order between `src/tools_exec.pl` and `src/ui.pl` | Low | `build.pl` concatenates `tools_exec.pl` before `ui.pl`, but `format_running_status` and `clear_thinking_line` are only invoked at runtime after all modules are loaded; guard with `defined &format_running_status` if needed. |
