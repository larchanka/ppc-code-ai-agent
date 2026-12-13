# Implementation Plan: Interrupt with Double `Esc` (Issue #48)

## Overview
Add support for interrupting an in-progress request at any point by quickly pressing `Esc` twice (within 0.5 seconds). When triggered during API calls, retry backoffs, shell commands, URL fetches, MCP task polling, sub-agent turns, tool confirmations, or slow-printed output, execution stops immediately, any spawned child process is terminated, terminal state is restored, session message invariants (`tool_use` / `tool_result` pairing) are preserved, and control returns cleanly to the `User>` prompt.

## Architecture Decisions
1. **Dedicated `src/interrupt.pl` module (36th module in `build.pl`)**:
   - `src/main.pl` (434 lines) and `src/terminal.pl` (422 lines) are close to the 500-line file limit. Isolating the double-`Esc` state machine, `stty -icanon -echo` lifecycle, non-blocking `select()` polling, and `interruptible_sleep()` in `src/interrupt.pl` keeps all files well under 500 lines and makes the logic unit-testable.
   - Requires updating `build.pl` (`@MODULES`) and `t/build.t` (module count 35 -> 36).
2. **`stty -icanon -echo` during request execution (not `stty raw -opost`)**:
   - During request execution, `STDIN` must deliver `Esc` (`\x1b`) immediately without waiting for `Enter`, while `STDOUT` must keep `opost` (so `\n` renders properly) and `isig` (so `Ctrl+C` / `SIGINT` continues to work).
   - `begin_interrupt_watch()` saves `stty -g` and sets `-icanon -echo` only when `-t STDIN` is true. `end_interrupt_watch()` (and an `END` safety guard) restores the saved `stty` state.
   - Prompts inside a request (`confirm_tool` -> `read_line_interactive`) already save and restore `stty -g` around their `raw` mode, preserving `-icanon -echo` on return.
3. **Escape-sequence-safe double-`Esc` detection**:
   - Track `$LAST_ESC_TIME` using `Time::HiRes::time()` (core since Perl 5.8.0, with `time()` fallback).
   - Two consecutive standalone `\x1b` bytes within `0.5s` trigger `$INTERRUPTED = 1`.
   - Escape sequences (e.g., `\x1b[A`, `\x1b[32;59R`, `\x1bOP`) where `[` or `O` arrives immediately after `\x1b` clear `$LAST_ESC_TIME` and consume CSI bytes without triggering an interrupt. Any non-`\x1b` key also resets `$LAST_ESC_TIME`.
4. **Exception-based unwinding (`__INTERRUPTED__\n`)**:
   - `die_if_interrupted()` throws `"__INTERRUPTED__\n"`, and `is_interrupt_error($@)` detects it.
   - `call_api` re-throws interrupt errors immediately without retrying.
   - `run_subagent` catches/detects interrupts, prints `format_subagent_finish(..., "Interrupted")`, and re-throws to `main.pl`.
   - `main.pl` catches interrupts around `call_api`, `slow_print`, and `run_tool`, completes any missing `tool_result` blocks for already-pushed `assistant` `tool_use` blocks with `"Interrupted by user."`, saves the session, and returns to `User>`.
5. **Testability without a PTY**:
   - Allow `src/interrupt.pl` to watch a configurable filehandle (default `\*STDIN`) so `t/interrupt_double_esc.t` can feed raw bytes over a `pipe()` and verify timing, CSI filtering, child-process termination, and session pairing deterministically.

## Task List

### Phase 1: Core Interrupt Module & Build Integration
- [ ] Task 1: Create `src/interrupt.pl` with double-`Esc` state machine, `stty` watch lifecycle, `interruptible_sleep()`, and `__INTERRUPTED__` helpers, and register it in `build.pl` and `t/build.t`.

### Checkpoint: Core Module
- [ ] `perl build.pl` succeeds and `prove -I. t/build.t t/file_line_limit.t t/minimum_version.t` passes.

### Phase 2: Interruptible Transport, Tools, UI & Sub-agents
- [ ] Task 2: Wire interrupt polling and child termination into `src/transport.pl` (`_wait_curl_timer`, `call_api` retry sleep) and `src/ui.pl` (`slow_print`).
- [x] Task 3: Wire interrupt polling and child termination into `src/tools_exec.pl` (`_execute_shell_command`, `_tool_fetch_url`) and `src/mcp_exec.pl` (`_mcp_poll_task`).
- [ ] Task 4: Wire double-`Esc` detection into `confirm()` / `read_line_interactive()` (`src/terminal.pl`, `src/tools.pl`) and propagation into `src/subagents.pl`.

### Checkpoint: Subsystem Integration
- [ ] `perl build.pl` succeeds and existing test suite passes.

### Phase 3: Main Request Loop & Verification
- [ ] Task 5: Integrate `begin_interrupt_watch()` / `end_interrupt_watch()`, interrupt unwinding, and `tool_use`/`tool_result` pairing cleanup in `src/main.pl`.
- [ ] Task 6: Add comprehensive unit and integration tests in `t/interrupt_double_esc.t` and run full verification + context graph refresh.

### Checkpoint: Complete
- [ ] All acceptance criteria met, all tests pass, Perl 5.8.6 & 500-line checks pass, and context graph is up to date.

## Risks and Mitigations
| Risk | Impact | Mitigation |
|---|---|---|
| Terminal left in `-icanon -echo` on unexpected exit | High | Restore `stty` in `end_interrupt_watch()` and in an `END` block when `$INTERRUPT_WATCH_ACTIVE` is set. |
| Arrow keys or delayed CPR (`\x1b[...R`) misdetected as double-`Esc` | Medium | Reset `$LAST_ESC_TIME` when `[` or `O` follows `\x1b` within 50ms and consume CSI sequence bytes. |
| Incomplete `tool_use` / `tool_result` pair corrupting session | High | Helper in `main.pl` fills `"Interrupted by user."` `tool_result` for every uncompleted `tool_use` in the current assistant message before saving. |
| File exceeding 500-line limit (`src/main.pl` is 434 lines) | Medium | Keep interrupt logic in `src/interrupt.pl` and keep `src/main.pl` changes minimal (~30 lines). |
