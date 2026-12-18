# Implementation Plan: Terminal Session Status Reporting (OSC 7501)

## Overview
Add opt-in terminal session status reporting to `code-agent.pl` using **OSC 7501** (Program Status Protocol: `\033]7501;state=<state>:app=code-agent...\033\\`), compatible with iTerm2 (3.7.5+), Ghostty, and agent orchestrators such as Herdr. The feature is **OFF by default** and activates only when `CODE_TERM_STATUS` is enabled in `~/.code-agent/env` or the process environment, running interactively on a TTY (`-t STDOUT`, not `-p`/`--print` headless mode, and `$ENV{TERM} ne 'dumb'`), so vintage Mac OS X 10.4/10.5 Terminal.app and minimal Linux consoles remain completely unaffected.

## Architecture Decisions
1. **Dedicated module `src/term_status.pl` (registered right after `src/header.pl` in `build.pl`)**:
   - Keeps `src/main.pl` (currently 450 lines) and `src/ui.pl` (373 lines) well below the 500-line file limit.
   - Placing `src/term_status.pl` immediately after `src/header.pl` makes `term_status_*` helpers available to all downstream modules (`tools.pl`, `mcp_exec.pl`, `main.pl`).
   - Requires updating `t/build.t` (module count `37 -> 38` and `@manifest` list).
2. **Strict Multi-Condition Gating (`term_status_enabled()`)**:
   - Evaluates dynamically (not at compile time) so `load_env_file()` in `init_application()` takes effect before first emission.
   - Requires all of:
     1. `$$ == $TERM_STATUS_OWNER_PID` (prevents forked child processes in `transport.pl`, `tools_exec.pl`, `hooks.pl` from emitting or clearing the parent's terminal status).
     2. `!$TERM_STATUS_HEADLESS` (disabled in `-p`/`--print` headless mode).
     3. `env_lookup('CODE_TERM_STATUS')` matches `/^(?:1|true|yes|on)$/i` (OFF by default; `0`/`false`/`no`/`off`/unset disables).
     4. `!defined $ENV{TERM} || $ENV{TERM} ne 'dumb'`.
     5. Interactive TTY: `CODE_TEST_TTY` if defined (for unit tests), otherwise `-t STDOUT`.
3. **OSC 7501 Wire Format**:
   - Sequence: `"\x1b]7501;" . join(':', @kv_pairs) . "\x1b\\"` (ST terminator `\033\\`, colon-separated `key=value` pairs).
   - Always includes `app=code-agent`.
   - Valid `state` values: `idle`, `working`, `blocked`, `done`, `error`, `clear`.
   - Optional `kind=` for `blocked`: `permission` (tool confirmations via `confirm_tool()`) or `question` (direct `confirm()` prompts and MCP elicitation).
   - Optional `msg=`: sanitized single-line summary (max 120 chars), UTF-8 encoded to raw bytes (`Encode::encode('UTF-8', ...)` when `is_utf8`), then base64-encoded via Perl 5.8.6 core `MIME::Base64::encode_base64($bytes, '')` (zero external dependencies).
4. **Lifecycle State Machine & State Restoration**:
   - Startup (interactive): `idle` after `init_application()` completes.
   - User turn start (`execute_user_turn()`): `working`.
   - Blocking user prompt (`confirm_tool` -> `blocked:kind=permission`; `confirm` / `mcp_handle_elicitation` -> `blocked:kind=question`): saves previous state (`working` or `idle`) and restores it when the prompt returns (unless interrupted).
   - Turn completion: `done` on success (`$loop_ok`), `error` on non-interrupt failure or hook rejection, `clear` on interrupt (`_handle_request_interrupt`).
   - Note on `done` / `error` visibility: after a turn finishes with `done` or `error`, the REPL loop does **not** immediately overwrite it with `idle` before the next `read_line_interactive` prompt, so iTerm2/Herdr can display the `done`/`error` state until the user starts the next turn (or exits).
   - Exit / Signals: `term_status_clear()` called on normal REPL exit, in `END` (guarded by `$TERM_STATUS_EMITTED && $$ == $TERM_STATUS_OWNER_PID`), and in `SIGINT`/`SIGTERM` handlers installed when `term_status_enabled()` is active in `main.pl`.

## Task List

### Phase 1: Foundation
- [ ] Task 1: Create `src/term_status.pl` and register in `build.pl` & `t/build.t`
- [ ] Task 2: Add unit tests for OSC 7501 formatting and gating in `t/term_status.t`

### Checkpoint: Foundation
- [ ] `perl build.pl` succeeds, `perl -c code-agent.pl` passes, `prove -I. t/build.t t/term_status.t` passes

### Phase 2: Lifecycle Integration
- [ ] Task 3: Integrate `term_status_*` lifecycle transitions into `src/main.pl`
- [ ] Task 4: Integrate `blocked` (`permission`/`question`) and state restoration into `src/tools.pl` and `src/mcp_exec.pl`

### Checkpoint: Lifecycle Integration
- [ ] `perl build.pl` succeeds, `prove -I. t/term_status.t t/cli_print_mode.t t/interrupt_double_esc.t t/mcp_20_elicitation.t` pass

### Phase 3: Integration Tests, Docs & Full Verification
- [ ] Task 5: Add end-to-end lifecycle tests in `t/term_status.t` (turn, tool confirm, error, interrupt, headless, default-off)
- [ ] Task 6: Document `CODE_TERM_STATUS` in `README.md` and refresh `context/` symbol graph

### Checkpoint: Complete
- [ ] All acceptance criteria met
- [ ] `perl build.pl --check`, `check_minimum_version.pl`, `check_line_limit.pl`, and full `prove -I. t/*.t` pass

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Forked child processes (`transport.pl`, `tools_exec.pl`, `hooks.pl`) trigger `END` and emit `state=clear` | Med | Guard all emissions and `END` cleanup with `$$ == $TERM_STATUS_OWNER_PID` |
| `MIME::Base64::encode_base64` dies on wide UTF-8 characters | Med | Explicitly convert `Encode::is_utf8($msg)` to UTF-8 bytes before encoding |
| `done` / `error` immediately overwritten by `idle` at REPL prompt | Med | Only emit `idle` at startup and `/new`, not after each turn |
| `t/build.t` fails due to hardcoded module count `37` | Low | Update `t/build.t` to `38` and include `term_status.pl` in `@manifest` |
| `src/main.pl` approaches 500-line limit (currently 450 lines) | Low | Keep `src/main.pl` edits minimal (~15 lines) and verify with `check_line_limit.pl` |
