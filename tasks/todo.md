# Task Checklist: Prevent Doom Loop Tool Calls

## Task 1: Create `src/doom_loop.pl` and register in build manifest

**Description:** Create `src/doom_loop.pl` implementing `doom_loop_thresholds()` (default `warn=3`, `block=4`, overridable via `CODE_DOOM_LOOP_WARN` / `CODE_DOOM_LOOP_BLOCK` with `CLAUDE_*` fallbacks), `doom_loop_init(%opts)`, `doom_loop_signature($name, $input)` using `MiniJSON::encode` for key-order-invariant canonicalization, `doom_loop_record($tracker, $name, $input)` returning `($action, $count, $sig)` (`ok` | `warn` | `block`), and message builders (`doom_loop_warning_note`, `doom_loop_block_message`, `doom_loop_skip_message`). Register `src/doom_loop.pl` in `build.pl` right before `src/tools.pl` and update `t/build.t` module count and `@manifest`.

**Acceptance criteria:**
- [x] `doom_loop_init()` defaults to `warn_at => 3`, `block_at => 4`
- [x] `doom_loop_signature($name, $input)` produces identical strings for hash inputs with differently ordered keys
- [x] `doom_loop_record()` returns `'ok'` for counts 1–2, `'warn'` at 3, `'block'` at >=4, and resets count to 1 when tool name or arguments change
- [x] Strict Perl 5.8.6 syntax (no `//`, `say`, `state`, or CPAN deps)

**Verification:**
- [x] `perl build.pl && perl -c code-agent.pl`
- [x] `prove -I. t/build.t t/file_line_limit.t`

**Dependencies:** None

**Files likely touched:**
- `src/doom_loop.pl` (new)
- `build.pl`
- `t/build.t`

**Estimated scope:** Small (3 files)

---

## Task 2: Add doom-loop UI formatting helpers in `src/ui.pl`

**Description:** Add `format_doom_loop_warning($name, $count, $block_at)` and `format_doom_loop_stop($name, $count)` in `src/ui.pl` following existing `$COLOR_DIM` / `$COLOR_RESET` conventions (TTY-safe when colors are empty).

**Acceptance criteria:**
- [x] `format_doom_loop_warning` formats a concise single-line warning including tool name and `$count/$block_at`
- [x] `format_doom_loop_stop` formats a concise headless stop notice including tool name and count
- [x] Both work cleanly with empty `$COLOR_*` globals (non-TTY / `NO_COLOR`)

**Verification:**
- [x] `perl build.pl && perl -c code-agent.pl`

**Dependencies:** None

**Files likely touched:**
- `src/ui.pl`

**Estimated scope:** XS (1 file)

---

## Checkpoint: After Tasks 1-2
- [x] `perl build.pl` succeeds cleanly
- [x] `prove -I. t/build.t t/file_line_limit.t` passes

---

## Task 3: Integrate doom-loop guard into main request loop (`src/main.pl`)

**Description:** Initialize a per-loop tracker `my $doom = doom_loop_init();` in `run_request_loop` and pass it to `_execute_response_blocks`. On `'warn'` (count 3), execute `run_tool`, print `format_doom_loop_warning(...)`, and append `doom_loop_warning_note(...)` outside `format_tool_result(...)`. On `'block'` (count 4), do NOT call `run_tool` or `confirm`, print `format_doom_loop_stop(...)`, record blocked `tool_result`, populate skipped `tool_result` entries for any remaining `tool_use` blocks in the same turn (reusing `complete_interrupted_tool_results` generalized with an optional fallback message), push `@tool_results` to `$session->{messages}`, and break out of `run_request_loop` returning `0` headlessly. Keep `src/main.pl` under 500 lines and preserve `execute_user_turn` structure.

**Acceptance criteria:**
- [x] 3rd consecutive identical tool call executes, prints warning, and appends warning note to `tool_result` outside `<untrusted_tool_output>`
- [x] 4th consecutive identical tool call is blocked before `run_tool`, breaks out headlessly without prompting `confirm()`, returns `0` from `run_request_loop`, and leaves `$session->{messages}` with valid `tool_use`/`tool_result` pairing
- [x] `src/main.pl` remains <= 500 lines

**Verification:**
- [x] `perl build.pl && perl -c code-agent.pl`
- [x] `prove -I. t/cli_print_mode.t t/interrupt_double_esc.t t/tool_call_visuals.t t/file_line_limit.t`

**Dependencies:** Task 1, Task 2

**Files likely touched:**
- `src/main.pl`

**Estimated scope:** Small (1 file)

---

## Task 4: Integrate doom-loop guard into sub-agent loop (`src/subagents.pl`)

**Description:** Initialize an isolated `my $doom = doom_loop_init();` in `run_subagent` and pass it to `_run_subagent_tool_calls`. On `'warn'` (count 3), execute `_execute_subagent_tool_call`, print indented `format_doom_loop_warning(...)` in the sub-agent tree, and append `doom_loop_warning_note(...)` outside `format_tool_result(...)` (before `$countdown_note`). On `'block'` (count 4), do NOT execute `_execute_subagent_tool_call`, record blocked `tool_result` and skipped `tool_result` entries for any remaining `tool_use` blocks in that turn, push to `$sub_session->{messages}`, print `format_subagent_finish($subagent_type, $turn, "Stopped (doom loop)")`, and break out headlessly returning a clear summary string to the parent agent.

**Acceptance criteria:**
- [x] Sub-agent tracker is isolated from parent `run_request_loop` tracker
- [x] 3rd consecutive identical tool call in sub-agent executes with warning printed and warning note injected into `tool_result`
- [x] 4th consecutive identical tool call in sub-agent is blocked before `run_tool`, breaks out headlessly, prints `Stopped (doom loop)`, and returns descriptive summary string to caller

**Verification:**
- [x] `perl build.pl && perl -c code-agent.pl`
- [x] `prove -I. t/subagents.t t/subagents_tools.t t/subagents_models.t`

**Dependencies:** Task 1, Task 2

**Files likely touched:**
- `src/subagents.pl`

**Estimated scope:** Small (1 file)

---

## Checkpoint: After Tasks 3-4
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` passes
- [x] All existing loop and sub-agent tests pass

---

## Task 5: Add unit and integration tests in `t/doom_loop.t`

**Description:** Create `t/doom_loop.t` covering unit tests for `src/doom_loop.pl` (defaults `w3 b4`, env overrides, signature key-order invariance, streak reset on different tool or args) and integration tests with mocked `call_api` for both `run_request_loop` (main loop) and `run_subagent` (sub-agent loop), including multi-tool-per-turn pairing preservation, headless exit without `confirm`, and parent/sub-agent tracker isolation.

**Acceptance criteria:**
- [x] Unit tests verify `w3 b4` thresholds, signature canonicalization, and streak reset
- [x] Integration tests verify main loop warn-at-3, block-at-4, headless break-out, `return 0`, and intact `tool_use`/`tool_result` pairing
- [x] Integration tests verify sub-agent loop warn-at-3, block-at-4, headless break-out, summary return, and tracker isolation
- [x] `t/doom_loop.t` is <= 500 lines and Perl 5.8.6 compatible

**Verification:**
- [x] `prove -I. t/doom_loop.t`

**Dependencies:** Task 3, Task 4

**Files likely touched:**
- `t/doom_loop.t` (new)

**Estimated scope:** Small (1 file)

---

## Task 6: Full verification and context/symbol graph refresh

**Description:** Rebuild `code-agent.pl`, verify `build.pl --check`, run the full test suite, run `check_minimum_version.pl` and `check_line_limit.pl`, and refresh the `context/` symbol graph and verification checks per `AGENTS.md`.

**Acceptance criteria:**
- [x] `perl build.pl --check` exits 0
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` passes
- [x] `perl scripts/check_line_limit.pl build.pl src/*.pl t/*.t scripts/*.pl` passes
- [x] `prove -I. t/*.t` passes 100%
- [x] Context/symbol graph scripts (`ast_scanner.py`, `dependency_graph.py`, `symbol_graph.py`, `verify_context.py`) pass

**Verification:**
- [x] Run all commands listed in `AGENTS.md` sections 2 and 4

**Dependencies:** Task 5

**Files likely touched:**
- `code-agent.pl` (generated)
- `context/signatures.md` (refreshed)
- `.context_cache/*` (refreshed)

**Estimated scope:** Small
