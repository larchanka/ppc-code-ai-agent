# Implementation Checklist: Terminal Session Status (OSC 7501)

## Task 1: Create `src/term_status.pl` and register in `build.pl` & `t/build.t`
**Description:** Implement the standalone OSC 7501 status module in `src/term_status.pl` with Perl 5.8.6 compatibility, zero external dependencies (using core `MIME::Base64` + `Encode`), strict gating (`CODE_TERM_STATUS`, interactive TTY, non-headless, `TERM ne 'dumb'`, owner PID check), `format_osc_7501`, `term_status_set`, convenience state helpers (`idle`, `working`, `blocked`, `done`, `error`, `clear`), and `END` cleanup. Register `src/term_status.pl` after `src/header.pl` in `build.pl` and update `t/build.t` module count (`37 -> 38`) and `@manifest`.

**Acceptance criteria:**
- [x] `term_status_enabled()` returns `0` by default and when `CODE_TERM_STATUS` is `0`/`false`/`off`, when headless, when `TERM=dumb`, when not a TTY, or in a forked child PID.
- [x] `format_osc_7501(...)` outputs `\x1b]7501;state=<state>:app=code-agent...\x1b\\` with colon-separated pairs, ST terminator, and UTF-8-safe base64 `msg=` when provided.
- [x] `perl build.pl` builds `code-agent.pl` cleanly and `perl -c code-agent.pl` passes.

**Verification:**
- [x] `perl build.pl && perl -c code-agent.pl`
- [x] `prove -I. t/build.t`

**Dependencies:** None
**Files likely touched:** `src/term_status.pl`, `build.pl`, `t/build.t`
**Estimated scope:** Medium (3 files)

---

## Task 2: Add unit tests for OSC 7501 formatting and gating in `t/term_status.t`
**Description:** Create `t/term_status.t` testing `term_status_enabled()`, `format_osc_7501()`, `term_status_set()`, `term_status_clear()`, and `END`/PID isolation using an in-memory output handle and `CODE_TEST_TTY`.

**Acceptance criteria:**
- [x] Tests verify default OFF behavior (zero bytes emitted when `CODE_TERM_STATUS` is unset).
- [x] Tests verify gating for `CODE_TERM_STATUS=1/true/yes/on`, `0/false/off`, `TERM=dumb`, headless mode, and non-TTY.
- [x] Tests verify exact OSC 7501 sequences (`\x1b]7501;... \x1b\\`), `app=code-agent`, `kind=permission|question`, and UTF-8 base64 `msg=`.

**Verification:**
- [x] `prove -I. t/term_status.t`

**Dependencies:** Task 1
**Files likely touched:** `t/term_status.t`
**Estimated scope:** Small (1 file)

---

## Checkpoint: After Tasks 1-2
- [x] `perl build.pl` succeeds without errors
- [x] `prove -I. t/build.t t/term_status.t` passes

---

## Task 3: Integrate `term_status_*` lifecycle transitions into `src/main.pl`
**Description:** Wire terminal status transitions into `src/main.pl`: set headless mode from `$headless` in `init_application()`, emit `idle` at interactive startup (and `/new` if applicable), `working` when `execute_user_turn()` starts, `clear` in `_handle_request_interrupt()`, `error` on non-interrupt turn/hook failure, `done` on successful turn completion, `clear` on REPL exit, and `SIGINT`/`SIGTERM` cleanup when `term_status_enabled()` is active. Keep `src/main.pl` under 500 lines.

**Acceptance criteria:**
- [x] Interactive startup emits `idle`; user turn emits `working` -> `done` (or `error` on failure, `clear` on interrupt).
- [x] Headless `-p`/`--print` mode never emits OSC 7501 even if `CODE_TERM_STATUS=1`.
- [x] `src/main.pl` remains <= 500 lines.

**Verification:**
- [x] `perl build.pl && perl scripts/check_line_limit.pl src/main.pl`
- [x] `prove -I. t/cli_print_mode.t t/interrupt_double_esc.t`

**Dependencies:** Task 1
**Files likely touched:** `src/main.pl`
**Estimated scope:** Small (1 file)

---

## Task 4: Integrate `blocked` (`permission`/`question`) into `src/tools.pl` and `src/mcp_exec.pl`
**Description:** Emit `blocked` (`kind=permission`) in `confirm_tool()` (`src/tools.pl`) and `blocked` (`kind=question`) in `confirm()` (`src/tools.pl`) and `mcp_handle_elicitation()` (`src/mcp_exec.pl`), restoring the previous state (`working` or `idle`) when the prompt completes (unless interrupted).

**Acceptance criteria:**
- [x] `confirm_tool()` emits `state=blocked:kind=permission:app=code-agent...` when `$AUTO_MODE` is off, then restores `working`.
- [x] Direct `confirm()` and interactive `mcp_handle_elicitation()` emit `state=blocked:kind=question:app=code-agent...`, then restore previous state.
- [x] `$AUTO_MODE == 1` does not emit `blocked` when skipping confirmation.

**Verification:**
- [x] `perl build.pl && perl scripts/check_line_limit.pl src/tools.pl src/mcp_exec.pl`
- [x] `prove -I. t/mcp_20_elicitation.t t/auto_manual_commands.t`

**Dependencies:** Task 1
**Files likely touched:** `src/tools.pl`, `src/mcp_exec.pl`
**Estimated scope:** Small (2 files)

---

## Checkpoint: After Tasks 3-4
- [x] `perl build.pl` succeeds
- [x] `prove -I. t/term_status.t t/cli_print_mode.t t/interrupt_double_esc.t t/mcp_20_elicitation.t` pass

---

## Task 5: Add end-to-end lifecycle tests in `t/term_status.t` (placed in `t/term_status_lifecycle.t`)
**Description:** Extend `t/term_status.t` (placed in `t/term_status_lifecycle.t` to stay well under the 500-line limit) with integration tests exercising `execute_user_turn()` + `confirm_tool()` + `run_request_loop()` (mocked API responses, tool confirmation `working -> blocked(permission) -> working -> done`, API error -> `error`, interrupt -> `clear`, headless `-p` -> no output, default OFF -> no output).

**Acceptance criteria:**
- [x] Full turn with tool confirmation verifies exact state sequence `working -> blocked(permission) -> working -> done`.
- [x] Error and interrupt paths emit `error` and `clear` respectively.
- [x] `t/term_status.t` (and `t/term_status_lifecycle.t`) remains <= 500 lines.

**Verification:**
- [x] `prove -I. t/term_status_lifecycle.t`

**Dependencies:** Tasks 2, 3, 4
**Files likely touched:** `t/term_status.t`
**Estimated scope:** Small (1 file)

---

## Task 6: Document `CODE_TERM_STATUS` in `README.md` and refresh `context/`
**Description:** Document `CODE_TERM_STATUS` in `README.md` (environment variables table/section) and run the post-change context & symbol graph refresh scripts from `AGENTS.md`.

**Acceptance criteria:**
- [x] `README.md` clearly documents `CODE_TERM_STATUS` (default off, requires interactive TTY + `TERM != dumb`, emits OSC 7501).
- [x] `verify_context.py --root .` passes.

**Verification:**
- [x] `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .`

**Dependencies:** Tasks 3, 4
**Files likely touched:** `README.md`, `context/signatures.md`
**Estimated scope:** Small (2 files)

---

## Checkpoint: Complete
- [x] `perl build.pl --check`
- [x] `perl -c code-agent.pl`
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`
- [x] `perl scripts/check_line_limit.pl` (via `t/file_line_limit.t`)
- [x] `prove -I. t/*.t` (100% passing)
