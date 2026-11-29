# TODO: Top 3 ROI Improvements for ppc-code-ai-agent

## Phase 1: Shell Execution Hardening (Timeout & Output Cap)
- [x] **Task 1**: Shell execution timeout & process group management (`src/tools.pl`, `src/header.pl`, `t/shell_timeout_truncation.t`)
- [x] **Task 2**: Output buffer cap & safe truncation (`src/tools.pl`, `t/shell_timeout_truncation.t`)
- [x] **Checkpoint 1**: Shell timeout & truncation tests pass, no regression in `t/auto_manual_commands.t` and `t/tool_read_edit_file.t`

## Phase 2: Dedicated Pure-Perl File Search Tools (grep & glob)
- [x] **Task 3**: Pure-Perl `grep` tool with regex matching & line numbers (`src/tools.pl`, `src/ui.pl`, `t/tool_search.t`)
- [x] **Task 4**: Pure-Perl `glob` tool & 'plan' sub-agent permissions (`src/tools.pl`, `src/ui.pl`, `src/prompts.pl`, `t/subagents.t`, `t/tool_search.t`)
- [x] **Checkpoint 2**: Search tools work in main agent and 'plan' subagent; subagent tests updated

## Phase 3: Dedicated `fetch_url` Tool
- [x] **Task 5**: Toolchain curl integration & URL validation (`src/tools.pl`, `src/ui.pl`, `t/tool_fetch_url.t`)
- [x] **Task 6**: Prompt injection defense & size truncation for `fetch_url` (`src/tools.pl`, `t/tool_fetch_url.t`, `t/prompt_injection.t`)
- [x] **Checkpoint 3**: URL fetching verified with mock curl, TLS cert passed, prompt injection fenced

## Phase 4: Integration, Build Sync & Context Maintenance
- [x] **Task 7**: Update user documentation, system prompts, and rebuild standalone agent (`README.md`, `README.txt`, `src/prompts.pl`, `build.pl`, `code-agent.pl`)
- [x] **Task 8**: Verification suite & context/symbol graph synchronization (`scripts/check_minimum_version.pl`, `prove -I. t/*.t`, `context/`)
- [x] **Checkpoint 4**: Zero test failures, AST/symbol graphs clean, 100% Tiger compatible
