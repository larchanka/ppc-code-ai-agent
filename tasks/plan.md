# Implementation Plan: Generic Environment Variable Migration (CLAUDE_* to CODE_*)

## Overview
The codebase currently uses legacy `CLAUDE_*` environment variable prefixes (e.g. `CLAUDE_MODEL`, `CLAUDE_PROVIDER`, `CLAUDE_CURL`, `CLAUDE_CACERT`, `CLAUDE_AUTO_MODE`, etc.) dating back to when the project was named `claude-agent`. Since the agent was generalized to `code-agent` supporting Anthropic, Gemini, and OpenAI-compatible local endpoints, generic environment variables must use the `CODE_*` prefix instead of `CLAUDE_*`. At the same time, vendor-specific variables must retain vendor names (`ANTHROPIC_API_KEY`, `ANTHROPIC_VERSION`, `GEMINI_API_KEY`, `OPENAI_API_KEY`, `OPENAI_BASE_URL`), and provider-specific variables like Gemini's thinking configuration must be normalized to vendor-aligned naming (`GEMINI_THINKING`).

To prevent breaking existing user setups, automated tests, and deployment scripts, all code changes will support a graceful fallback mechanism: prioritize `CODE_*` (and `GEMINI_THINKING`), falling back to `CLAUDE_*` if the modern variable is not set.

---

## Architecture Decisions

### 1. Scope & Categorization of Variables

#### A. Generic Environment Variables (`CLAUDE_*` -> `CODE_*`)
All runtime configuration and testing variables that apply across providers or to the agent runtime itself will be renamed to `CODE_*`:
- **Core Runtime & Network**:
  - `CLAUDE_PROVIDER` -> `CODE_PROVIDER` (default: anthropic/gemini)
  - `CLAUDE_MODEL` -> `CODE_MODEL`
  - `CLAUDE_CURL` -> `CODE_CURL`
  - `CLAUDE_CACERT` -> `CODE_CACERT`
  - `CLAUDE_TMPDIR` -> `CODE_TMPDIR`
- **Execution & Safety Modes**:
  - `CLAUDE_AUTO_MODE` -> `CODE_AUTO_MODE`
  - `CLAUDE_SHELL_TIMEOUT` -> `CODE_SHELL_TIMEOUT`
  - `CLAUDE_SHELL_MAX_OUTPUT` -> `CODE_SHELL_MAX_OUTPUT`
  - `CLAUDE_FETCH_MAX_OUTPUT` -> `CODE_FETCH_MAX_OUTPUT`
- **API Tuning & Limits**:
  - `CLAUDE_MAX_TOKENS` -> `CODE_MAX_TOKENS`
  - `CLAUDE_CONTEXT` -> `CODE_CONTEXT`
  - `CLAUDE_MAX_RETRIES` -> `CODE_MAX_RETRIES`
  - `CLAUDE_RETRY_DELAY` -> `CODE_RETRY_DELAY`
- **Session Lifecycle & Compaction**:
  - `CLAUDE_SESSIONS_DIR` -> `CODE_SESSIONS_DIR`
  - `CLAUDE_MAX_SESSIONS` -> `CODE_MAX_SESSIONS`
  - `CLAUDE_SESSION_AUTO_TITLE` -> `CODE_SESSION_AUTO_TITLE`
  - `CLAUDE_AUTO_COMPACT` -> `CODE_AUTO_COMPACT`
  - `CLAUDE_COMPACT_THRESHOLD_CHARS` -> `CODE_COMPACT_THRESHOLD_CHARS`
  - `CLAUDE_COMPACT_THRESHOLD_TURNS` -> `CODE_COMPACT_THRESHOLD_TURNS`
  - `CLAUDE_COMPACT_KEEP_TURNS` -> `CODE_COMPACT_KEEP_TURNS`
  - `CLAUDE_COMPACT_MAX_LINES` -> `CODE_COMPACT_MAX_LINES`
  - `CLAUDE_COMPACT_MAX_BYTES` -> `CODE_COMPACT_MAX_BYTES`
- **Environment & UI**:
  - `CLAUDE_SYSTEM_INFO_FILE` -> `CODE_SYSTEM_INFO_FILE`
  - `CLAUDE_TYPE_DELAY` -> `CODE_TYPE_DELAY`
- **MCP Integration**:
  - `CLAUDE_MCP_CONFIG` -> `CODE_MCP_CONFIG`
  - `CLAUDE_MCP_SERVERS` -> `CODE_MCP_SERVERS`
- **Test & Debug Harness**:
  - `CLAUDE_TEST_TTY` -> `CODE_TEST_TTY`
  - `CLAUDE_TEST_RAW` -> `CODE_TEST_RAW`
  - `CLAUDE_TEST_FORK_FAIL` -> `CODE_TEST_FORK_FAIL`
  - `CLAUDE_DEBUG_INPUT` -> `CODE_DEBUG_INPUT`

#### B. Vendor-Specific Environment Variables (Retained with Vendor Name)
These variables are specific to an individual AI provider and must remain vendor-branded:
- Anthropic: `ANTHROPIC_API_KEY`, `ANTHROPIC_VERSION`
- Google Gemini: `GEMINI_API_KEY`
- OpenAI / Local: `OPENAI_API_KEY`, `OPENAI_BASE_URL`
- Vendor Tuning: `CLAUDE_GEMINI_THINKING` will be modernized to `GEMINI_THINKING` (with fallback to `CODE_GEMINI_THINKING` and `CLAUDE_GEMINI_THINKING`).

### 2. Backward Compatibility & Resolution Strategy
In all Perl modules (`src/*.pl`):
- Read operations will check `CODE_<VAR>` first; if undefined or empty, check legacy `CLAUDE_<VAR>`.
- In cases where a generic fallback exists (e.g. `SHELL_TIMEOUT`, `SHELL_MAX_OUTPUT`, `FETCH_MAX_OUTPUT`), the resolution order will be:
  1. `CODE_<NAME>`
  2. `CLAUDE_<NAME>`
  3. `<NAME>`
  4. Default constant
- Dynamic runtime setting and persistence (e.g., in `src/session.pl`, `src/main.pl`, and installer scripts):
  - Set both `$ENV{CODE_<VAR>}` and `$ENV{CLAUDE_<VAR>}` during runtime so child processes/subshells and legacy callers retain visibility.
  - Persist modern `export CODE_<VAR>=...` into `~/.code-agent/env`.

### 3. Tiger System Prompt & Scripting Directives
In `src/prompts.pl` and `src/system_info.pl`:
- Update the system instructions regarding vintage Tiger TLS curl:
  `always use \`"$CODE_CURL" --cacert "$CODE_CACERT" ...\``
  (replacing `"$CLAUDE_CURL" --cacert "$CLAUDE_CACERT"`).

---

## Task Details & Breakdown

### Phase 1: Foundation & Core Configuration Modules

#### Task 1: Update Core Configuration & Helpers in `src/header.pl`
**Description:** Update `src/header.pl` to prioritize `CODE_*` environment variables for curl, cacert, max tokens, retries, auto mode, shell timeout, output limits, and provider configuration while gracefully falling back to legacy `CLAUDE_*` variables.

**Acceptance criteria:**
- [ ] `$CURL` and `$CACERT` resolve from `CODE_CURL` / `CODE_CACERT`, then `CLAUDE_CURL` / `CLAUDE_CACERT`.
- [ ] `init_max_tokens()` checks `CODE_MAX_TOKENS`, `CLAUDE_MAX_TOKENS`, `CODE_CONTEXT`, `CLAUDE_CONTEXT`.
- [ ] `get_max_retries()` and `get_retry_delay()` check `CODE_MAX_RETRIES` and `CODE_RETRY_DELAY` with `CLAUDE_*` fallback.
- [ ] `$AUTO_MODE`, `$SHELL_TIMEOUT`, `$SHELL_MAX_OUTPUT`, `$FETCH_MAX_OUTPUT` check `CODE_*`, then `CLAUDE_*`, then standard fallbacks.
- [ ] `configure_provider()` resolves `$MODEL` from `CODE_MODEL` with fallback to `CLAUDE_MODEL`.
- [ ] `cursor_hide()` and `cursor_show()` check `CODE_TEST_TTY` with fallback to `CLAUDE_TEST_TTY`.

**Verification:**
- [ ] Syntax check: `perl -c src/header.pl`
- [ ] Compatibility check: `perl scripts/check_minimum_version.pl --perl 5.008006 src/header.pl`

**Dependencies:** None

**Files likely touched:**
- `src/header.pl`

**Estimated scope:** Small (1 file)

---

#### Task 2: Update Low-Level Runtime Modules (`src/transport.pl`, `src/terminal.pl`, `src/ui.pl`)
**Description:** Update transport curl execution, terminal input debugging, and UI typewriter delay / TTY checks to use `CODE_*` variables with `CLAUDE_*` fallbacks.

**Acceptance criteria:**
- [ ] `src/transport.pl` checks `CODE_TEST_TTY`, `CODE_TMPDIR`, and `CODE_TEST_FORK_FAIL` with `CLAUDE_*` fallback.
- [ ] `src/terminal.pl` checks `CODE_DEBUG_INPUT` with `CLAUDE_DEBUG_INPUT` fallback.
- [ ] `src/ui.pl` checks `CODE_TEST_TTY` and `CODE_TYPE_DELAY` with `CLAUDE_*` fallback.

**Verification:**
- [ ] Syntax check: `perl -c src/transport.pl`, `perl -c src/terminal.pl`, `perl -c src/ui.pl`
- [ ] Compatibility check: `perl scripts/check_minimum_version.pl --perl 5.008006 src/transport.pl src/terminal.pl src/ui.pl`

**Dependencies:** Task 1

**Files likely touched:**
- `src/transport.pl`
- `src/terminal.pl`
- `src/ui.pl`

**Estimated scope:** Medium (3 files)

---

### Checkpoint: Foundation
- [ ] All updated foundation source files pass syntax check (`perl -c`).
- [ ] Zero Perl 5.8.6 compatibility violations.

---

### Phase 2: Domain Modules & Subsystems

#### Task 3: Update Tools, System Info, and Dynamic Prompts (`src/tools.pl`, `src/system_info.pl`, `src/prompts.pl`)
**Description:** Update tool execution parameters, custom system info file overrides, and curl TLS directives in system prompt rules to use `CODE_*` variables and instructions.

**Acceptance criteria:**
- [x] `src/tools.pl` checks `CODE_SHELL_TIMEOUT`, `CODE_SHELL_MAX_OUTPUT`, `CODE_FETCH_MAX_OUTPUT`, `CODE_CURL`, `CODE_CACERT` with `CLAUDE_*` fallback.
- [x] `src/system_info.pl` checks `CODE_SYSTEM_INFO_FILE` with fallback to `CLAUDE_SYSTEM_INFO_FILE`.
- [x] TLS prompt instruction in `src/system_info.pl` and `src/prompts.pl` outputs `"$CODE_CURL" --cacert "$CODE_CACERT"`.

**Verification:**
- [x] Syntax check: `perl -c src/tools.pl`, `perl -c src/system_info.pl`, `perl -c src/prompts.pl`
- [x] Existing prompt tests pass: `prove -I. t/system_info_prompts.t`

**Dependencies:** Task 1, Task 2

**Files likely touched:**
- `src/tools.pl`
- `src/system_info.pl`
- `src/prompts.pl`

**Estimated scope:** Medium (3 files)

---

#### Task 4: Modernize Providers and MCP Client (`src/providers.pl`, `src/mcp.pl`)
**Description:** Modernize Gemini thinking variable to vendor-branded `GEMINI_THINKING` (with fallbacks) and update MCP server discovery and transport configuration to `CODE_*` variables.

**Acceptance criteria:**
- [x] `src/providers.pl` checks `GEMINI_THINKING`, then `CODE_GEMINI_THINKING`, then `CLAUDE_GEMINI_THINKING`.
- [x] `src/mcp.pl` checks `CODE_MCP_CONFIG` and `CODE_MCP_SERVERS` with `CLAUDE_*` fallback.
- [x] `src/mcp.pl` checks `CODE_CURL` and `CODE_CACERT` with `CLAUDE_*` fallback.

**Verification:**
- [x] Syntax check: `perl -c src/providers.pl`, `perl -c src/mcp.pl`
- [x] MCP and provider tests pass: `prove -I. t/mcp.t t/thinking_visuals.t`

**Dependencies:** Task 1

**Files likely touched:**
- `src/providers.pl`
- `src/mcp.pl`

**Estimated scope:** Small (2 files)

---

#### Task 5: Modernize Session Management, Menus, and REPL Entrypoint
**Description:** Update session storage parameters, auto-compaction triggers, interactive raw menus, and the main REPL entrypoint to use `CODE_*` variables, while setting both modern and legacy variables upon model/session updates.

**Acceptance criteria:**
- [x] `src/session_store.pl` checks `CODE_SESSIONS_DIR` and `CODE_MAX_SESSIONS` with `CLAUDE_*` fallback.
- [x] `src/session.pl` checks `CODE_COMPACT_MAX_LINES`, `CODE_COMPACT_MAX_BYTES`, `CODE_COMPACT_KEEP_TURNS`, `CODE_AUTO_COMPACT`, `CODE_COMPACT_THRESHOLD_CHARS`, `CODE_COMPACT_THRESHOLD_TURNS`, `CODE_SESSION_AUTO_TITLE` with `CLAUDE_*` fallback.
- [x] When updating max tokens or model in `src/session.pl`, sets both `CODE_*` and `CLAUDE_*` in `%ENV`.
- [x] `src/sessions_menu.pl` and `src/models_menu.pl` check `CODE_TEST_RAW` with `CLAUDE_TEST_RAW` fallback.
- [x] `src/main.pl` checks `CODE_PROVIDER` and `CODE_MODEL` with fallback to `CLAUDE_*`, and sets `to_save{CODE_MODEL}`.

**Verification:**
- [x] Assemble artifact: `perl build.pl`
- [x] Syntax check: `perl -c code-agent.pl`
- [x] Session tests pass: `prove -I. t/session_*.t t/models_command.t`

**Dependencies:** Tasks 1-4

**Files likely touched:**
- `src/session_store.pl`
- `src/session.pl`
- `src/sessions_menu.pl`
- `src/models_menu.pl`
- `src/main.pl`

**Estimated scope:** Medium (5 files)

---

### Checkpoint: Domain Modules
- [x] `perl build.pl` regenerates `code-agent.pl` without errors.
- [x] `perl -c code-agent.pl` passes.

---

### Phase 3: Installers & Installation Scripts

#### Task 6: Modernize Installation Scripts (`Install.command`, `modern-install.command`)
**Description:** Update both installer scripts to write `export CODE_PROVIDER=...`, `export CODE_CURL=...`, and `export CODE_CACERT=...` into `~/.code-agent/env`, and resolve runtime provider/model defaults using `CODE_*` with fallback to `CLAUDE_*`.

**Acceptance criteria:**
- [x] `Install.command` exports `CODE_PROVIDER`, `CODE_CURL`, `CODE_CACERT`.
- [x] `Install.command` checks `CODE_PROVIDER` / `CODE_MODEL` with `CLAUDE_*` fallback during installation verification.
- [x] `modern-install.command` exports `CODE_PROVIDER`, `CODE_CURL`, `CODE_CACERT`.
- [x] `modern-install.command` checks `CODE_PROVIDER` / `CODE_MODEL` with `CLAUDE_*` fallback.

**Verification:**
- [x] Shell script syntax validation: `bash -n Install.command && bash -n modern-install.command`
- [x] Installer tests pass: `prove -I. t/installer_sysinfo.t t/env_config.t`

**Dependencies:** Task 5

**Files likely touched:**
- `Install.command`
- `modern-install.command`

**Estimated scope:** Small (2 files)

---

### Phase 4: Test Suite & Backward-Compatibility Verification

#### Task 7: Update Test Suite & Add Dedicated Fallback Tests
**Description:** Update test files to use and verify `CODE_*` variables, while adding explicit test assertions in `t/env_config.t` or dedicated test verifying that legacy `CLAUDE_*` variables continue to function as fallbacks.

**Acceptance criteria:**
- [x] Test harness mock setups use `CODE_CURL` and `CODE_CACERT`.
- [x] Specific tests for `CODE_SHELL_MAX_OUTPUT`, `CODE_FETCH_MAX_OUTPUT`, `CODE_AUTO_MODE`, `CODE_MAX_RETRIES`, `CODE_RETRY_DELAY`, `CODE_AUTO_COMPACT`, `CODE_SESSIONS_DIR` updated and passing.
- [x] Explicit fallback tests verify that if only `CLAUDE_<VAR>` is defined, the agent correctly reads and respects it.
- [x] Explicit test verifies that `CODE_<VAR>` takes precedence when both `CODE_<VAR>` and `CLAUDE_<VAR>` are defined.
- [x] All 44 test files pass.

**Verification:**
- [x] Run full test suite: `prove -I. t/*.t`

**Dependencies:** Tasks 1-6

**Files likely touched:**
- `t/env_config.t`
- `t/retry.t`
- `t/auto_manual_commands.t`
- `t/shell_timeout_truncation.t`
- `t/tool_fetch_url.t`
- `t/system_info_prompts.t`
- Other `t/*.t` test files as needed

**Estimated scope:** Medium (4-6 test files)

---

### Checkpoint: Test Suite
- [x] `prove -I. t/*.t` reports 100% test success.

---

### Phase 5: Documentation & Context Synchronization

#### Task 8: Update Documentation (`README.md`, `README.txt`, `AGENTS.md`)
**Description:** Update documentation tables, code snippets, and environment variable lists to show `CODE_*` as the primary configuration variables, while noting legacy `CLAUDE_*` compatibility.

**Acceptance criteria:**
- [x] `README.md` environment variable table and examples updated to `CODE_*` (and `GEMINI_THINKING`).
- [x] `README.txt` environment variable section updated to `CODE_*`.
- [x] `AGENTS.md` instructions and variable catalog updated to `CODE_*`.

**Verification:**
- [x] Documentation tests pass: `t/retry.t` checks for documented variables.

**Dependencies:** Task 7

**Files likely touched:**
- `README.md`
- `README.txt`
- `AGENTS.md`

**Estimated scope:** Small (3 files)

---

#### Task 9: Static Syntax Verification & Context Graph Synchronization
**Description:** Run Perl 5.8.6 static syntax check across all Perl scripts and regenerate the codebase context and symbol graphs as required by AGENTS.md.

**Acceptance criteria:**
- [x] `scripts/check_minimum_version.pl --perl 5.008006` passes with zero errors on all files.
- [x] `build.pl --check` confirms `code-agent.pl` is strictly in sync with `src/*.pl`.
- [x] AST scanner, dependency graph, and symbol graph regenerated.
- [x] `verify_context.py` passes without errors.

**Verification:**
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`
- [x] `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .`

**Dependencies:** Tasks 1-8

**Files likely touched:**
- `context/signatures.md`
- `.context_cache/*`

**Estimated scope:** Small (generated context artifacts)

---

### Checkpoint: Complete
- [x] 100% test suite passing (`prove -I. t/*.t`).
- [x] Clean build and sync verified (`perl build.pl --check`).
- [x] Zero Perl 5.8.6 syntax incompatibilities.
- [x] Context documentation verified.

---

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Existing user setups with `~/.code-agent/env` break | High | Read helpers check `CODE_*` first and fall back to `CLAUDE_*`. |
| Sub-processes expecting `CLAUDE_CURL` in system prompts break | Medium | System prompts advertise `$CODE_CURL` while code ensures both are populated or supported in scripts. |
| Test suite failures due to hardcoded `CLAUDE_*` in mock configurations | Medium | Systematically update tests and add fallback assertions. |

---

## Open Questions
- None. Requirements are clear: modernize generic `CLAUDE_*` variables to `CODE_*`, normalize `GEMINI_THINKING`, retain vendor-specific API credentials, and preserve fallback compatibility.
