# Task Checklist: Custom Model Support for Sub-Agents (Issue #42)

## Phase 1: Core Implementation & UI
- [x] **Task 1:** Add custom `model` support to `invoke_subagent` and `run_subagent` (`src/header.pl`, `src/tools.pl`)
- [x] **Task 2:** Display custom model in sub-agent UI summaries and start banner (`src/ui.pl`, `src/tools.pl`)
- [x] **Checkpoint 1:** Run `perl build.pl`, `perl build.pl --check`, `perl -c code-agent.pl`, `check_minimum_version.pl`, and `prove -I. t/subagents.t`

## Phase 2: Verification & Testing
- [x] **Task 3:** Add unit tests for custom sub-agent model support across providers, fallback, restoration, and UI (`t/subagents.t`)
- [x] **Checkpoint 2:** Run `perl build.pl --check`, `check_minimum_version.pl`, full `prove -I. t/*.t`, and refresh context/symbol graphs (`verify_context.py --root .`)
