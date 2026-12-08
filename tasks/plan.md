# Implementation Plan: Custom Model Support for Sub-Agents (Issue #42)

## Overview
Add optional `model` parameter support to `invoke_subagent` and `run_subagent` so a sub-agent can be invoked with a custom model ID when specified, while defaulting to the main agent's active `$MODEL` (and `$API_URL`) when omitted or blank.

## Architecture Decisions
- **Package-scoped `$MODEL` and `$API_URL` with Perl `local`**: In `src/header.pl`, `$PROVIDER`, `$API_KEY`, `$MODEL`, `$API_URL`, and `$ANTHROPIC_VERSION` are currently declared with `my`, which prevents `local` scoping. Changing this declaration to `our` allows `run_subagent` in `src/tools.pl` to use `local $MODEL` and `local $API_URL`. This guarantees:
  1. All provider request builders (`build_request_anthropic`, `build_request_openai`, `build_request_gemini`, and `_gemini_thinking_config`) automatically use the sub-agent's model without changing their signatures.
  2. The main agent's `$MODEL` and `$API_URL` are automatically restored when `run_subagent` returns or exits early on error.
- **Provider-aware Gemini URL resolution**: Anthropic and OpenAI use static `$API_URL` endpoints with the model in the JSON body, whereas Gemini embeds `$MODEL` in `$API_URL` (`https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent`). When `$PROVIDER eq 'gemini'` and a custom model is provided, `run_subagent` will strip any leading `models/` prefix and localize `$API_URL` accordingly.
- **Graceful default fallback**: If `model` is `undef`, empty, or whitespace-only, `run_subagent` leaves `$MODEL` and `$API_URL` inherited from the main agent.
- **Non-breaking UI display**: `format_subagent_start` and `_summary_invoke_subagent` in `src/ui.pl` will display the custom model only when one is explicitly provided, keeping existing output identical when omitted.
- **Perl 5.8.6 & zero-dependency compliance**: All changes use pure Perl 5.8.6 syntax (no `//`, `say`, `state`, or external modules).

## Task List

### Phase 1: Core Implementation & UI

- [ ] **Task 1: Add custom `model` support to `invoke_subagent` and `run_subagent`**
  - **Description:** Promote provider globals in `src/header.pl` from `my` to `our`, add the optional `model` property to the `invoke_subagent` tool schema in `src/tools.pl`, pass it from `_tool_invoke_subagent` to `run_subagent`, and localize `$MODEL` (and `$API_URL` for Gemini) inside `run_subagent` when a non-empty model is provided.
  - **Acceptance criteria:**
    - [ ] `invoke_subagent` schema in `@TOOLS` includes optional `model` (`type => 'string'`) and keeps `required => ['task']`.
    - [ ] `_tool_invoke_subagent` trims `model` and forwards it to `run_subagent($task, $subagent_type, $model)`.
    - [ ] `run_subagent` uses the custom model (and updated Gemini `$API_URL`) when `model` is non-empty, falls back to main `$MODEL`/`$API_URL` when `undef`/blank, and restores main `$MODEL`/`$API_URL` on return or error.
  - **Verification:**
    - [ ] `perl build.pl && perl -c code-agent.pl`
    - [ ] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl src/*.pl`
  - **Dependencies:** None
  - **Files likely touched:** `src/header.pl`, `src/tools.pl`
  - **Estimated scope:** Small (2 files)

- [ ] **Task 2: Display custom model in sub-agent UI summaries and start banner**
  - **Description:** Update `_summary_invoke_subagent` and `format_subagent_start` in `src/ui.pl` to optionally show the custom model when provided, and pass the custom model from `run_subagent` in `src/tools.pl` to `format_subagent_start`.
  - **Acceptance criteria:**
    - [ ] `format_tool_summary('invoke_subagent', { task => '...', model => 'claude-haiku-4-5-20251001' })` includes the model name, while calls without `model` produce unchanged output.
    - [ ] `format_subagent_start('plan', '...', 'claude-haiku-4-5-20251001')` includes `(claude-haiku-4-5-20251001)` in the header, while calls without `model` produce unchanged output.
  - **Verification:**
    - [ ] `perl build.pl && prove -I. t/subagents.t`
  - **Dependencies:** Task 1
  - **Files likely touched:** `src/ui.pl`, `src/tools.pl`
  - **Estimated scope:** Small (2 files)

### Checkpoint: After Tasks 1-2
- [ ] `perl build.pl && perl build.pl --check` passes
- [ ] `perl -c code-agent.pl` passes
- [ ] Existing `prove -I. t/subagents.t` tests pass without regressions

### Phase 2: Verification & Testing

- [ ] **Task 3: Add unit tests for custom sub-agent model support**
  - **Description:** Extend `t/subagents.t` to cover schema validation, UI formatting with/without `model`, custom model routing across Anthropic, OpenAI, and Gemini (including Gemini URL and thinking config branching), restoration of main `$MODEL`/`$API_URL` after completion and error, and fallback on `undef`/empty/whitespace `model`.
  - **Acceptance criteria:**
    - [ ] Schema test verifies `model` property exists and is optional.
    - [ ] Provider tests verify custom model is sent in Anthropic/OpenAI payloads and Gemini URL, and main `$MODEL`/`$API_URL` are unchanged afterward.
    - [ ] Fallback tests verify omitted, empty, and whitespace-only `model` use main agent's `$MODEL`.
  - **Verification:**
    - [ ] `prove -I. t/subagents.t` passes all tests
    - [ ] `prove -I. t/*.t` passes full test suite
  - **Dependencies:** Task 1, Task 2
  - **Files likely touched:** `t/subagents.t`
  - **Estimated scope:** Small (1 file)

### Checkpoint: Complete
- [ ] `perl build.pl && perl build.pl --check` succeeds
- [ ] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` succeeds
- [ ] Full test suite `prove -I. t/*.t` passes
- [ ] Context & symbol graphs refreshed and `verify_context.py --root .` passes

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| `local $MODEL` fails if declared with `my` | High | Explicitly change `my ($PROVIDER, ...)` to `our (...)` in `src/header.pl` in Task 1 and verify with `perl -c`. |
| Gemini `$API_URL` out of sync with custom `$MODEL` | High | Localize `$API_URL` in `run_subagent` whenever `$PROVIDER eq 'gemini'` and a custom model is used; test explicitly in `t/subagents.t`. |
| `src/tools.pl` is at 1000 lines | Low | Keep changes in `src/tools.pl` minimal (~10 lines); no new abstractions or helper bloat. |

## Open Questions
- None. Requirements are clear and self-contained.
