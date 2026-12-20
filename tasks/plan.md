# Implementation Plan: Prevent Doom Loop Tool Calls

## Overview
Add consecutive identical tool-call ("doom loop") detection and prevention to both the main agent request loop (`run_request_loop` in `src/main.pl`) and the sub-agent loop (`run_subagent` in `src/subagents.pl`). Using default thresholds of **warn at 3, block at 4 (`w3 b4`)**, the guard warns both the user and the model on the 3rd identical call, and performs a **headless hard stop** on the 4th identical call—blocking execution before `run_tool` / `confirm_tool`, preserving strict `tool_use`/`tool_result` message pairing, and breaking out cleanly to return control to the caller without any interactive confirmation prompt.

## Architecture Decisions
- **Dedicated `src/doom_loop.pl` module**: `src/main.pl` is already 468 lines (near the 500-line limit enforced by `scripts/check_line_limit.pl` and `t/file_line_limit.t`). Isolating tracker state, canonical signature generation, thresholds, and message builders in `src/doom_loop.pl` keeps `src/main.pl` and `src/subagents.pl` small, readable, and well under 500 lines. Register `src/doom_loop.pl` in `build.pl` (right before `src/tools.pl`) and update `t/build.t` manifest assertions.
- **Canonical signatures via `MiniJSON::encode`**: `MiniJSON::encode` recursively sorts hash keys (`sort keys %$v`), providing deterministic Perl 5.8.6-compatible canonicalization of tool inputs (`"$name:" . MiniJSON::encode($input)`).
- **Per-loop tracker isolation**: Each `run_request_loop` and `run_subagent` invocation creates its own fresh tracker via `doom_loop_init()`, preventing cross-turn or parent/sub-agent state leakage.
- **Headless Tier 3 hard stop with intact message pairing**: On the 4th consecutive identical call (`block`), execution halts before `run_tool`, a blocked `tool_result` is recorded for the triggering `tool_use`, any remaining unexecuted `tool_use` blocks in the same turn receive skipped `tool_result` entries (reusing a shared helper with `complete_interrupted_tool_results`), and the loop exits cleanly (`return 0` in `run_request_loop`, returning a descriptive summary string in `run_subagent`).
- **Warning placement outside untrusted fences**: At Tier 2 (`warn`, count 3), the model-facing warning is appended *after* `format_tool_result(...)` (`</untrusted_tool_output>`) so it is treated as harness feedback rather than untrusted tool data.

## Task List

### Phase 1: Foundation (`src/doom_loop.pl` & `src/ui.pl`)
- [ ] Task 1: Create `src/doom_loop.pl` with tracker state, canonical signatures, thresholds (`w3 b4`), and message helpers, and register in `build.pl` / `t/build.t`
- [ ] Task 2: Add doom-loop terminal formatting helpers (`format_doom_loop_warning`, `format_doom_loop_stop`) in `src/ui.pl`

### Checkpoint: Foundation
- [ ] `perl build.pl` succeeds and `perl -c code-agent.pl` passes
- [ ] `t/build.t` and `t/file_line_limit.t` pass

### Phase 2: Loop Integration (`src/main.pl` & `src/subagents.pl`)
- [ ] Task 3: Integrate doom-loop guard into `run_request_loop` / `_execute_response_blocks` in `src/main.pl`
- [ ] Task 4: Integrate doom-loop guard into `run_subagent` / `_run_subagent_tool_calls` in `src/subagents.pl`

### Checkpoint: Loop Integration
- [ ] `perl build.pl` succeeds and `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` passes
- [ ] Existing loop/subagent tests (`t/cli_print_mode.t`, `t/interrupt_double_esc.t`, `t/tool_call_visuals.t`, `t/subagents.t`) pass

### Phase 3: Verification & Context Refresh
- [ ] Task 5: Add comprehensive unit and integration tests in `t/doom_loop.t`
- [ ] Task 6: Run full test suite (`prove -I. t/*.t`), line-limit check, and refresh context/symbol graph

### Checkpoint: Complete
- [ ] All acceptance criteria met
- [ ] Full `prove -I. t/*.t` passes with zero failures

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| `t/build.t` hardcodes module count (38) and manifest array | High | Update `t/build.t` in Task 1 alongside `build.pl` |
| `src/main.pl` approaching 500-line limit (currently 468 lines) | Medium | Keep logic in `src/doom_loop.pl` and `src/ui.pl`; keep `src/main.pl` diff minimal (~15-20 lines) |
| Corrupting session history when blocking mid-turn with multiple `tool_use` blocks | High | Complete `tool_result` entries for all remaining `tool_use` blocks in the turn before breaking out |
| `t/tool_call_visuals.t` regex matching `execute_user_turn` | Medium | Keep `execute_user_turn` call to `run_request_loop($session)` unchanged |
