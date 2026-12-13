# Tasks: Interrupt with Double `Esc` (Issue #48)

## Task 1: Create `src/interrupt.pl` and register in `build.pl`

**Description:** Implement the core double-`Esc` interrupt module in `src/interrupt.pl` (state machine with `0.5s` window, CSI/escape-sequence filtering, `stty -icanon -echo` save/restore with `END` guard, non-blocking `select()` polling, `interruptible_sleep()`, and `__INTERRUPTED__` helpers) and register it in `build.pl` and `t/build.t`.

**Acceptance criteria:**
- [x] `src/interrupt.pl` implements `begin_interrupt_watch`, `end_interrupt_watch`, `is_interrupt_watch_active`, `is_interrupted`, `trigger_interrupt`, `check_interrupt`, `die_if_interrupted`, `is_interrupt_error`, and `interruptible_sleep` in strict Perl 5.8.6.
- [x] `build.pl` includes `src/interrupt.pl` in `@MODULES`, and `t/build.t` is updated for 36 modules.
- [x] Terminal `stty` state is only modified when `-t STDIN` is true and is always restored on `end_interrupt_watch` or process exit.

**Verification:**
- [x] Build succeeds: `perl build.pl && perl build.pl --check`
- [x] Tests pass: `prove -I. t/build.t t/file_line_limit.t t/minimum_version.t`

**Dependencies:** None

**Files likely touched:**
- `src/interrupt.pl` (new)
- `build.pl`
- `t/build.t`

**Estimated scope:** Medium (3 files)

---

## Checkpoint: After Task 1
- [x] `perl build.pl --check` passes
- [x] `t/build.t`, `t/file_line_limit.t`, `t/minimum_version.t` pass

---

## Task 2: Make API transport and `slow_print` interruptible

**Description:** Poll `check_interrupt()` in `_wait_curl_timer` (`src/transport.pl`) every `0.05s` (while still updating the thinking status every `1s`), kill the `curl` child and die with `__INTERRUPTED__` if triggered, avoid retrying on interrupt errors in `call_api`, use `interruptible_sleep()` for retry delays, and check `check_interrupt()` in `slow_print` (`src/ui.pl`).

**Acceptance criteria:**
- [x] `_wait_curl_timer` kills the forked `curl` process and throws `__INTERRUPTED__` within ~50ms of double-`Esc`.
- [x] `call_api` does not retry when `_call_api_once` throws an interrupt error, and retry backoff uses `interruptible_sleep`.
- [x] `slow_print` stops printing and calls `die_if_interrupted()` if interrupted mid-output.

**Verification:**
- [x] Build succeeds: `perl build.pl`
- [x] Existing transport/UI tests pass: `prove -I. t/call_api.t t/retry.t t/thinking_visuals.t`

**Dependencies:** Task 1

**Files likely touched:**
- `src/transport.pl`
- `src/ui.pl`

**Estimated scope:** Small (2 files)

---

## Task 3: Make shell execution, `fetch_url`, and MCP task polling interruptible

**Description:** Check `check_interrupt()` in `_execute_shell_command` (`src/tools_exec.pl`) to kill the child process tree and throw `__INTERRUPTED__`, refactor `_tool_fetch_url` (`src/tools_exec.pl`) to fork `curl` and poll `waitpid` + `check_interrupt()`, and replace `select()` in `_mcp_poll_task` (`src/mcp_exec.pl`) with `interruptible_sleep()` (cancelling the remote MCP task on interrupt).

**Acceptance criteria:**
- [x] `_execute_shell_command` kills the child process group via `_kill_process_tree($pid)` and throws `__INTERRUPTED__` when double-`Esc` is pressed.
- [x] `_tool_fetch_url` forks `curl`, respects timeout, kills child on double-`Esc`, and throws `__INTERRUPTED__`.
- [x] `_mcp_poll_task` uses `interruptible_sleep()` and attempts `tasks/cancel` before throwing `__INTERRUPTED__`.

**Verification:**
- [x] Build succeeds: `perl build.pl`
- [x] Existing tool/MCP tests pass: `prove -I. t/shell_timeout_truncation.t t/tool_fetch_url.t t/mcp_20_tasks.t`

**Dependencies:** Task 1

**Files likely touched:**
- `src/tools_exec.pl`
- `src/mcp_exec.pl`

**Estimated scope:** Small (2 files)

---

## Task 4: Support double-`Esc` in confirmation prompts and sub-agents

**Description:** Update `read_line_interactive` (`src/terminal.pl`) so consecutive `\x1b` bytes during an active interrupt watch trigger interrupt and return `undef`, ensure `confirm_tool` (`src/tools.pl`) calls `die_if_interrupted()`, and update `run_subagent` (`src/subagents.pl`) to catch/propagate interrupts with `format_subagent_finish(..., "Interrupted")`.

**Acceptance criteria:**
- [x] Pressing `Esc` twice at a `confirm_tool` prompt aborts the entire request instead of only cancelling that single tool.
- [x] `run_subagent` stops immediately on double-`Esc` during API calls or tool calls, prints `"Interrupted"` status, and propagates `__INTERRUPTED__` to the caller.

**Verification:**
- [x] Build succeeds: `perl build.pl`
- [x] Existing subagent/tool tests pass: `prove -I. t/subagents.t t/subagents_tools.t`

**Dependencies:** Task 1, Task 2, Task 3

**Files likely touched:**
- `src/terminal.pl`
- `src/tools.pl`
- `src/subagents.pl`

**Estimated scope:** Medium (3 files)

---

## Checkpoint: After Tasks 2-4
- [x] `perl build.pl` succeeds
- [x] Existing test suite passes with no regressions

---

## Task 5: Integrate interrupt lifecycle and session cleanup in `src/main.pl`

**Description:** Wrap the request execution loop in `src/main.pl` with `begin_interrupt_watch()` / `end_interrupt_watch()`, catch `__INTERRUPTED__` around `auto_compact_session_if_needed`, `call_api`, `slow_print`, and `run_tool`, fill `"Interrupted by user."` `tool_result` blocks for any uncompleted `tool_use` blocks in the current assistant message, print a clean interrupt notice, save the session, and return to the `User>` prompt.

**Acceptance criteria:**
- [x] Pressing `Esc` twice during a request stops execution immediately, restores terminal state and cursor, prints `* Interrupted by user.`, saves the session, and returns to `User>`.
- [x] Every `tool_use` block in `$session->{messages}` has a matching `tool_result` block after interruption.
- [x] `src/main.pl` remains under 500 lines.

**Verification:**
- [x] Build succeeds: `perl build.pl && perl build.pl --check`
- [x] Line limit check passes: `perl scripts/check_line_limit.pl`

**Dependencies:** Task 1, Task 2, Task 3, Task 4

**Files likely touched:**
- `src/main.pl`

**Estimated scope:** Small (1 file)

---

## Task 6: Add tests in `t/interrupt_double_esc.t` and run full verification

**Description:** Create `t/interrupt_double_esc.t` covering double-`Esc` timing, CSI escape sequence filtering, `interruptible_sleep()`, `call_api` child termination without retry, `_execute_shell_command` child-tree termination, `run_subagent` propagation, and `tool_use`/`tool_result` pairing cleanup. Run full build, syntax, Perl 5.8.6 compatibility, line-limit, and `prove` test suite, plus post-change context graph refresh.

**Acceptance criteria:**
- [x] `t/interrupt_double_esc.t` passes all unit and integration tests.
- [x] `perl build.pl --check`, `perl -c code-agent.pl`, `check_minimum_version.pl`, `check_line_limit.pl`, and `prove -I. t/*.t` all pass.
- [x] Context symbol graph and `verify_context.py` pass after changes.

**Verification:**
- [x] `prove -I. t/interrupt_double_esc.t`
- [x] `prove -I. t/*.t`
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`
- [x] `perl scripts/check_line_limit.pl`
- [x] `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .`

**Dependencies:** Task 5

**Files likely touched:**
- `t/interrupt_double_esc.t` (new)
- `context/signatures.md` (via `symbol_graph.py`)

**Estimated scope:** Small (2 files)

---

## Checkpoint: Complete
- [x] All acceptance criteria met
- [x] Full test suite and verification scripts pass
- [x] Ready for review
