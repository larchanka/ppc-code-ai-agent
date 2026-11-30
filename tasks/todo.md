# TODO: Generic Environment Variable Migration (CLAUDE_* to CODE_*)

## Phase 1: Foundation & Core Configuration Modules
- [x] **Task 1**: Modernize core configuration & helpers in `src/header.pl` (`CODE_CURL`, `CODE_CACERT`, `CODE_MAX_TOKENS`, `CODE_CONTEXT`, `CODE_MAX_RETRIES`, `CODE_RETRY_DELAY`, `CODE_TEST_TTY`, `CODE_AUTO_MODE`, `CODE_SHELL_TIMEOUT`, `CODE_SHELL_MAX_OUTPUT`, `CODE_FETCH_MAX_OUTPUT`, `CODE_MODEL`)
- [x] **Task 2**: Modernize low-level runtime modules (`src/transport.pl`, `src/terminal.pl`, `src/ui.pl` for `CODE_TEST_TTY`, `CODE_TMPDIR`, `CODE_TEST_FORK_FAIL`, `CODE_DEBUG_INPUT`, `CODE_TYPE_DELAY`)
- [x] **Checkpoint 1**: Pure Perl 5.8.6 syntax check on modified foundation files

## Phase 2: Domain Modules & Subsystems
- [x] **Task 3**: Modernize tools, system info, and prompts (`src/tools.pl`, `src/system_info.pl`, `src/prompts.pl` for `CODE_SHELL_TIMEOUT`, `CODE_SHELL_MAX_OUTPUT`, `CODE_FETCH_MAX_OUTPUT`, `CODE_CURL`, `CODE_CACERT`, `CODE_SYSTEM_INFO_FILE`, prompt TLS directives)
- [x] **Task 4**: Modernize providers and MCP client (`src/providers.pl`, `src/mcp.pl` for `GEMINI_THINKING`, `CODE_MCP_CONFIG`, `CODE_MCP_SERVERS`, `CODE_CURL`, `CODE_CACERT`)
- [x] **Task 5**: Modernize session management, menus, and REPL entrypoint (`src/session.pl`, `src/session_store.pl`, `src/sessions_menu.pl`, `src/models_menu.pl`, `src/main.pl` for `CODE_SESSIONS_DIR`, `CODE_MAX_SESSIONS`, `CODE_SESSION_AUTO_TITLE`, `CODE_AUTO_COMPACT`, `CODE_COMPACT_*`, `CODE_TEST_RAW`, `CODE_PROVIDER`, `CODE_MODEL`)
- [x] **Checkpoint 2**: Standalone artifact assembled and syntax verified (`perl build.pl && perl -c code-agent.pl`)

## Phase 3: Installers & Installation Scripts
- [x] **Task 6**: Modernize installation scripts (`Install.command`, `modern-install.command` for `CODE_PROVIDER`, `CODE_CURL`, `CODE_CACERT`, `CODE_MODEL` with fallback)
- [x] **Checkpoint 3**: Shell script syntax check on `Install.command` and `modern-install.command`

## Phase 4: Test Suite & Backward-Compatibility Verification
- [x] **Task 7**: Update test suite harness & add backward compatibility tests (`t/*.t` updated for `CODE_*` variables, fallback test in `t/env_config.t`)
- [x] **Checkpoint 4**: Full test suite passes 100% (`prove -I. t/*.t`)

## Phase 5: Documentation & Context Synchronization
- [x] **Task 8**: Update documentation and context artifacts (`README.md`, `README.txt`, `AGENTS.md`, `context/`)
- [x] **Task 9**: Run Perl 5.8.6 static syntax checker and codebase context synchronization (`scripts/check_minimum_version.pl`, `ast_scanner.py`, `dependency_graph.py`, `symbol_graph.py`, `verify_context.py`)
- [x] **Checkpoint 5**: 100% test pass, strict Perl 5.8.6 compliance verified, context artifacts up to date
