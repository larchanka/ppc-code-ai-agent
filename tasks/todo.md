# Task Checklist: Refactor `env_lookup()` Helper in `src/header.pl` (Issue #44)

## Phase 1: Foundation
- [x] **Task 1**: Add pure Perl 5.8.6 `sub env_lookup` (multi-key, no prototype) in `src/header.pl`, refactor all 12 env fallback sites in `src/header.pl`, and add unit tests for `env_lookup()` in `t/header_config.t`
  - Verify: `perl build.pl && perl -c code-agent.pl && prove -I. t/header_config.t t/retry.t t/ctx_command.t t/auto_manual_commands.t`

### Checkpoint: Foundation
- [x] `env_lookup()` unit tests and header config suites pass; build is clean

## Phase 2: Migrate Subsystem Modules
- [x] **Task 2**: Refactor low-level runtime modules (`src/transport.pl`, `src/terminal.pl`, `src/ui.pl` — 6 sites) to use `env_lookup(...)`
  - Verify: `perl build.pl && prove -I. t/low_level_runtime_config.t t/call_api.t t/startup_status.t t/thinking_visuals.t`
- [x] **Task 3**: Refactor tools, providers, and MCP client (`src/tools.pl`, `src/providers.pl`, `src/mcp.pl` — 10 sites, preserving `CODE_CACERT=''` `exists` semantics in `_tool_fetch_url`) to use `env_lookup(...)`
  - Verify: `perl -c src/mcp.pl && perl build.pl && prove -I. t/tools_and_prompts_config.t t/providers_and_mcp_config.t t/tool_fetch_url.t t/shell_timeout_truncation.t t/mcp.t`
- [x] **Task 4**: Refactor session, menu, and main entrypoint modules (`src/session_store.pl`, `src/session.pl`, `src/models_menu.pl`, `src/sessions_menu.pl`, `src/main.pl` — 13 sites) to use `env_lookup(...)`
  - Verify: `perl -c src/session_store.pl && perl build.pl && prove -I. t/session_and_repl_config.t t/session_store.t t/compact_context.t t/session_title.t t/sessions_menu.t t/select_model_interactive.t t/openai_switch.t`

### Checkpoint: All Modules Refactored
- [x] Zero remaining repetitive `CODE_*`/`CLAUDE_*` fallback blocks in the 12 refactored `src/*.pl` modules
- [x] Standalone `src/system_info.pl` remains intact (`perl scripts/detect_system_info.pl --plain` and `prove -I. t/system_info.t t/system_info_prompts.t` pass)

## Phase 3: Build, Compatibility, Context Sync & Full Verification
- [x] **Task 5**: Rebuild `code-agent.pl`, verify `build.pl --check` and Perl 5.8.6 minimum version compliance, update `context/modules.md`, refresh AST/dependency/symbol graphs + `context/signatures.md`, run `verify_context.py`, and run full test suite (`prove -I. t/*.t`)
  - Verify: `perl build.pl && perl build.pl --check && perl -c code-agent.pl && perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl && prove -I. t/*.t`

### Checkpoint: Complete
- [x] All acceptance criteria met and full suite green; ready for review
