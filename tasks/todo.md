# Implementation Todo: Live Elapsed Timer During `run_shell`

## Task 1: Add `format_running_status` helper in `src/ui.pl`

**Description:** Add `format_running_status($name, $elapsed)` to `src/ui.pl` to format `* Running <name> <elapsed>s...` with `$COLOR_DIM` / `$COLOR_RESET` when color is enabled, clamping `< 1` or `undef` elapsed seconds to `1`. Extract a small `_format_dim_status($text)` helper shared with `format_thinking_status($elapsed)` to avoid duplicating the color-wrapping logic.

**Acceptance criteria:**
- [x] `format_running_status('run_shell', 12)` returns `* Running run_shell 12s...` (wrapped in `$COLOR_DIM` / `$COLOR_RESET` when `$COLOR_DIM` is non-empty)
- [x] `format_running_status('run_shell', 0)` and `format_running_status('run_shell', undef)` clamp to `1s`
- [x] `format_thinking_status` preserves identical output and shares `_format_dim_status`

**Verification:**
- [x] `perl build.pl && perl -c code-agent.pl`
- [x] `prove -I. t/thinking_visuals.t` passes

**Dependencies:** None

**Files likely touched:**
- `src/ui.pl`

**Estimated scope:** XS (1 file)

---

## Task 2: Add live elapsed timer to `_wait_forked_child` and `_execute_shell_command`

**Description:** Update `_wait_forked_child` in `src/tools_exec.pl` to accept an optional leading options hashref (`{ timer_label => 'run_shell' }`) while keeping backwards compatibility for callers passing `($pid, $timeout_sec, @cleanup_paths)`. When `timer_label` is provided and `_is_tty_active()` is true, flush STDOUT (`local $| = 1`), print `\r\033[K` + `format_running_status($timer_label, $elapsed)` once per second using `_shell_hires_time()`, and clear the line with `clear_thinking_line()` before returning on completion, timeout, or interrupt. Update `_execute_shell_command` to pass `{ timer_label => 'run_shell' }`. Rebuild `code-agent.pl` with `perl build.pl`.

**Acceptance criteria:**
- [x] `_wait_forked_child` remains backwards-compatible when no options hashref is passed (e.g. `_tool_fetch_url`)
- [x] During `_execute_shell_command` with `_is_tty_active()` true, STDOUT receives `\r\033[K* Running run_shell 1s...` (and subsequent seconds) and is cleared with `\r\033[K` before returning
- [x] When `_is_tty_active()` is false, no timer output is printed to STDOUT
- [x] On timeout or double-Esc interrupt, the timer line is cleared cleanly before returning or throwing `__INTERRUPTED__`
- [x] `code-agent.pl` is rebuilt via `perl build.pl`

**Verification:**
- [x] `perl build.pl && perl build.pl --check && perl -c code-agent.pl`
- [x] `prove -I. t/shell_timeout_truncation.t t/interrupt_double_esc.t t/auto_manual_commands.t`

**Dependencies:** Task 1

**Files likely touched:**
- `src/tools_exec.pl`
- `code-agent.pl` (generated via `perl build.pl`)

**Estimated scope:** S (1 source file + generated artifact)

---

## Checkpoint: After Tasks 1-2
- [x] `perl build.pl --check` passes
- [x] `perl -c code-agent.pl` passes
- [x] Existing shell, interrupt, and UI tests pass

---

## Task 3: Add `t/run_shell_timer.t` and run full verification

**Description:** Create `t/run_shell_timer.t` to test `format_running_status` (color/no-color, clamping), live TTY timer emission and cleanup during `_execute_shell_command` (`CODE_TEST_TTY=1`), non-TTY suppression (`CODE_TEST_TTY=0`), timeout line cleanup, and double-Esc interrupt line cleanup. Run the full test suite, Perl 5.8.6 compatibility check, 500-line limit check, and post-change context graph refresh.

**Acceptance criteria:**
- [x] `t/run_shell_timer.t` passes all assertions and stays under 500 lines
- [x] `prove -I. t/*.t` passes with 0 failures
- [x] `scripts/check_minimum_version.pl --perl 5.008006` and `scripts/check_line_limit.pl` pass
- [x] Context graph and `context/signatures.md` refreshed cleanly

**Verification:**
- [x] `prove -I. t/*.t`
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`
- [x] `perl scripts/check_line_limit.pl`
- [x] `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .`

**Dependencies:** Task 2

**Files likely touched:**
- `t/run_shell_timer.t`
- `context/signatures.md` (via symbol_graph.py)

**Estimated scope:** S (1 new test file + context refresh)
