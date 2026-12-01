# Implementation Plan: Refactor `env_lookup()` Helper in `src/header.pl` (Issue #44)

## Overview
Introduce a pure Perl 5.8.6 multi-key environment lookup helper `env_lookup(@keys)` in `src/header.pl` to replace ~40 repetitive `defined $ENV{...} && length $ENV{...}` fallback expressions across 12 source modules. This centralizes precedence resolution (`CODE_*` → `CLAUDE_*` → legacy/unprefixed fallbacks), structurally enforces the `defined && length` rule (so `'0'` is preserved while empty strings fall through cleanly), and eliminates duplicated boilerplate while preserving standalone compatibility for `src/system_info.pl`.

## Architecture Decisions
- **Multi-key `env_lookup(@keys)` over 2-key `env_fallback($$)`**: Seven call sites require 3 or 4 fallback keys (`init_max_tokens` has 4 keys; `SHELL_TIMEOUT`, `SHELL_MAX_OUTPUT`, `FETCH_MAX_OUTPUT`, and `GEMINI_THINKING` each have 3 keys). A variadic `env_lookup(@keys)` handles 1, 2, 3, 4, or N keys in a single flat call with zero nesting.
- **No Perl prototype (`sub env_lookup { ... }`)**: Matches 100% of existing repository conventions (zero subroutines in `src/*.pl` use prototypes), avoids Perl 5.8.6 `called too early to check prototype` warnings when individual modules are syntax-checked standalone (e.g., `perl -c src/mcp.pl` in `t/mcp.t`), and allows passing lists or `qw(...)` naturally.
- **Strict `defined && length` semantics with safe key handling**:
  ```perl
  sub env_lookup {
      for my $key (@_) {
          next unless defined $key;
          return $ENV{$key} if defined $ENV{$key} && length $ENV{$key};
      }
      return undef;
  }
  ```
  - Preserves falsy non-empty values like `'0'` (`length('0') == 1`).
  - Falls through on `undef` or empty string `''`.
  - Skips `undef` key arguments safely without warnings and avoids `%ENV` autovivification.
  - Pure Perl 5.8.6 (no `//`, `state`, `say`, or external modules).
- **Keep `src/system_info.pl` standalone**: `scripts/detect_system_info.pl`, `t/system_info.t`, and `t/system_info_prompts.t` directly `require src/system_info.pl` without `src/header.pl`. Requiring `src/header.pl` there would introduce unwanted top-level side effects (such as `END { cursor_show(); }` emitting ANSI escape codes on TTY stdout during `--json`/`--plain` CLI runs). Keeping `get_system_info_file()` self-contained preserves standalone execution while refactoring all 12 header-backed modules.
- **Preserve explicit empty-string `CODE_CACERT` / `CLAUDE_CACERT` disable semantics in `src/tools.pl`**: `_tool_fetch_url()` explicitly checks `exists $ENV{CODE_CACERT} || exists $ENV{CLAUDE_CACERT}` so setting an empty string disables `--cacert` instead of falling back to `$CACERT`. Using `my $env_cacert = env_lookup('CODE_CACERT', 'CLAUDE_CACERT');` followed by the existing `exists` check retains exact behavior.
- **Uniform validation precedence in `src/session_store.pl` (`get_max_saved_sessions`)**: Resolving via `env_lookup('CODE_MAX_SESSIONS', 'CLAUDE_MAX_SESSIONS')` before positive-integer validation aligns it with `get_max_retries`, `get_retry_delay`, `$SHELL_TIMEOUT`, `$SHELL_MAX_OUTPUT`, `$FETCH_MAX_OUTPUT`, and `init_max_tokens` (explicit invalid modern `CODE_MAX_SESSIONS` falls back to default `100` rather than silently inheriting a stale legacy `CLAUDE_MAX_SESSIONS`, while empty `CODE_MAX_SESSIONS=''` still falls back to `CLAUDE_MAX_SESSIONS`).
- **Uniform `defined && length` for test flags (`CODE_TEST_TTY`, `CODE_TEST_FORK_FAIL`, `CODE_TEST_RAW`)**: Replacing `defined $ENV{CODE_*} ? ... : ...` with `env_lookup(...)` preserves `'0'` and `'1'` overrides identically while ensuring empty strings fall through consistently across all variables.

## Dependency Graph
```
src/header.pl (define sub env_lookup + refactor 12 sites)
    ├── t/header_config.t (unit tests for env_lookup edge cases)
    ├── Low-level runtime: src/transport.pl, src/terminal.pl, src/ui.pl
    ├── Tools / Providers / MCP: src/tools.pl, src/providers.pl, src/mcp.pl
    └── Sessions / Menus / Main: src/session_store.pl, src/session.pl,
                                 src/models_menu.pl, src/sessions_menu.pl, src/main.pl
            │
            └── build.pl → code-agent.pl → Perl 5.8.6 check + Context sync + Full test suite
```

## Task List

### Phase 1: Foundation

## Task 1: Add `env_lookup` helper to `src/header.pl` and refactor header lookups

**Description:** Define `sub env_lookup` near the top of `# --- Configuration ---` in `src/header.pl` and replace all 12 repetitive environment variable fallback expressions in `src/header.pl` (`$CURL`, `$CACERT`, `init_max_tokens`, `get_max_retries`, `get_retry_delay`, `cursor_hide`, `cursor_show`, `$AUTO_MODE`, `$SHELL_TIMEOUT`, `$SHELL_MAX_OUTPUT`, `$FETCH_MAX_OUTPUT`, and `configure_provider`). Add comprehensive unit tests for `env_lookup()` directly in `t/header_config.t`.

**Acceptance criteria:**
- [ ] `sub env_lookup` is defined in `src/header.pl` without Perl prototypes and using strict Perl 5.8.6 syntax.
- [ ] All 12 fallback sites in `src/header.pl` use `env_lookup(...)` with zero behavior regressions (including 4-key `init_max_tokens` and 3-key shell/fetch limits).
- [ ] `t/header_config.t` includes unit tests verifying `env_lookup()` for: single key, 2/3/4-key precedence, empty string `''` fallback, `'0'` non-empty preservation, `undef` key handling, all-unset returning `undef`, and no `%ENV` autovivification.

**Verification:**
- [ ] Tests pass: `prove -I. t/header_config.t t/retry.t t/ctx_command.t t/auto_manual_commands.t`
- [ ] Build succeeds: `perl build.pl && perl -c code-agent.pl`
- [ ] Compatibility check passes: `perl scripts/check_minimum_version.pl --perl 5.008006 src/header.pl`

**Dependencies:** None

**Files likely touched:**
- `src/header.pl`
- `t/header_config.t`

**Estimated scope:** Small (2 files)

---

### Checkpoint: Foundation
- [ ] `env_lookup()` unit tests pass in `t/header_config.t`
- [ ] `perl build.pl` succeeds cleanly
- [ ] Header-related test suites pass

---

### Phase 2: Migrate Subsystem Modules

## Task 2: Refactor low-level runtime modules to use `env_lookup`

**Description:** Replace repetitive environment variable fallback checks in `src/transport.pl` (`_is_tty_active`, `_create_secure_tempfile`, `_execute_curl`), `src/terminal.pl` (`_debug_log`), and `src/ui.pl` (`_can_show_startup_status`, `slow_print`) with `env_lookup(...)`.

**Acceptance criteria:**
- [ ] All 6 fallback sites across `src/transport.pl`, `src/terminal.pl`, and `src/ui.pl` call `env_lookup(...)`.
- [ ] Zero remaining inline `CODE_*` / `CLAUDE_*` ternary fallback blocks in these 3 files.
- [ ] `'0'` overrides (`CODE_TEST_TTY=0`, `CODE_TEST_FORK_FAIL=0`, `CODE_TYPE_DELAY=0`) continue to take precedence over legacy `CLAUDE_*` values.

**Verification:**
- [ ] Build succeeds: `perl build.pl`
- [ ] Tests pass: `prove -I. t/low_level_runtime_config.t t/call_api.t t/startup_status.t t/thinking_visuals.t`

**Dependencies:** Task 1

**Files likely touched:**
- `src/transport.pl`
- `src/terminal.pl`
- `src/ui.pl`

**Estimated scope:** Medium (3 files)

---

## Task 3: Refactor tools, providers, and MCP client to use `env_lookup`

**Description:** Replace repetitive environment variable fallback checks in `src/tools.pl` (`_tool_run_shell`, `_tool_fetch_url`), `src/providers.pl` (`_gemini_thinking_config`), and `src/mcp.pl` (`get_mcp_config_path`, `load_mcp_servers`, `_mcp_get_curl`, `_mcp_get_cacert`) with `env_lookup(...)`, while preserving explicit empty-string `CODE_CACERT`/`CLAUDE_CACERT` disable semantics in `_tool_fetch_url`.

**Acceptance criteria:**
- [ ] All 10 fallback sites across `src/tools.pl` (5), `src/providers.pl` (1 three-key lookup), and `src/mcp.pl` (4) call `env_lookup(...)`.
- [ ] `_tool_fetch_url()` still omits `--cacert` when `CODE_CACERT=''` or `CLAUDE_CACERT=''` is explicitly present in `%ENV`.
- [ ] Standalone syntax check `perl -c src/mcp.pl` passes cleanly without warnings.

**Verification:**
- [ ] Standalone syntax check: `perl -c src/mcp.pl`
- [ ] Build succeeds: `perl build.pl`
- [ ] Tests pass: `prove -I. t/tools_and_prompts_config.t t/providers_and_mcp_config.t t/tool_fetch_url.t t/shell_timeout_truncation.t t/mcp.t`

**Dependencies:** Task 1

**Files likely touched:**
- `src/tools.pl`
- `src/providers.pl`
- `src/mcp.pl`

**Estimated scope:** Medium (3 files)

---

## Task 4: Refactor session, menu, and main entrypoint modules to use `env_lookup`

**Description:** Replace repetitive environment variable fallback checks in `src/session_store.pl` (`get_sessions_dir`, `get_max_saved_sessions`), `src/session.pl` (compaction limits, keep turns, auto-compact thresholds, and auto-title), `src/models_menu.pl` (`select_model_interactive`), `src/sessions_menu.pl` (`select_session_interactive`), and `src/main.pl` (`handle_openai_switch`, startup provider lookup) with `env_lookup(...)`.

**Acceptance criteria:**
- [ ] All 13 fallback sites across `src/session_store.pl` (2), `src/session.pl` (7), `src/models_menu.pl` (1), `src/sessions_menu.pl` (1), and `src/main.pl` (2) call `env_lookup(...)`.
- [ ] `perl -c src/session_store.pl` passes cleanly with `use strict; use warnings;`.
- [ ] Empty legacy compaction env vars (e.g., `CLAUDE_COMPACT_MAX_LINES=''`) return `undef` from `env_lookup` and fall back cleanly to defaults without numeric warnings.

**Verification:**
- [ ] Standalone syntax check: `perl -c src/session_store.pl`
- [ ] Build succeeds: `perl build.pl`
- [ ] Tests pass: `prove -I. t/session_and_repl_config.t t/session_store.t t/compact_context.t t/session_title.t t/sessions_menu.t t/select_model_interactive.t t/openai_switch.t`

**Dependencies:** Task 1

**Files likely touched:**
- `src/session_store.pl`
- `src/session.pl`
- `src/models_menu.pl`
- `src/sessions_menu.pl`
- `src/main.pl`

**Estimated scope:** Medium (5 files)

---

### Checkpoint: All Modules Refactored
- [ ] Zero remaining repetitive `CODE_*`/`CLAUDE_*` fallback expressions in the 12 refactored `src/*.pl` modules
- [ ] `src/system_info.pl` remains self-contained and standalone CLI/tests (`perl scripts/detect_system_info.pl --plain`, `prove -I. t/system_info.t t/system_info_prompts.t`) pass

---

### Phase 3: Build, Compatibility, Context Sync & Full Verification

## Task 5: Rebuild artifact, verify Perl 5.8.6 compatibility, refresh context docs, and run full test suite

**Description:** Assemble `code-agent.pl`, verify source-to-artifact sync and strict Perl 5.8.6 syntax compatibility across all Perl files, document `env_lookup(@keys)` in `context/modules.md`, regenerate AST/dependency/symbol graphs and `context/signatures.md`, verify context integrity, and run the complete test suite.

**Acceptance criteria:**
- [ ] `perl build.pl --check` exits 0 and `perl -c code-agent.pl` passes cleanly.
- [ ] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` exits 0.
- [ ] `context/modules.md` documents `env_lookup(@keys)`, symbol graphs and `context/signatures.md` are regenerated, and `verify_context.py --root .` passes.
- [ ] Entire test suite (`prove -I. t/*.t`) passes 100%, and `perl scripts/detect_system_info.pl --plain` exits 0.

**Verification:**
- [ ] Build & sync: `perl build.pl && perl build.pl --check && perl -c code-agent.pl`
- [ ] Minimum Perl version: `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`
- [ ] Context sync: `ast_scanner.py`, `dependency_graph.py`, `symbol_graph.py --export-signatures context/signatures.md`, `verify_context.py --root .`
- [ ] Full test suite: `prove -I. t/*.t`
- [ ] Standalone CLI check: `perl scripts/detect_system_info.pl --plain`

**Dependencies:** Tasks 2, 3, 4

**Files likely touched:**
- `code-agent.pl`
- `context/modules.md`
- `context/signatures.md`
- `.context_cache/ast_manifest.json`
- `.context_cache/symbol_graph.json`

**Estimated scope:** Medium (5 files, mostly generated)

---

### Checkpoint: Complete
- [ ] All acceptance criteria met
- [ ] All tests pass with zero warnings/regressions
- [ ] Ready for code review

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Breaking standalone `require src/system_info.pl` in `scripts/detect_system_info.pl`, `t/system_info.t`, or `t/system_info_prompts.t` | High | Keep `src/system_info.pl` self-contained (do not depend on `src/header.pl`'s `env_lookup`); verify standalone CLI and tests explicitly. |
| Perl prototype warning or syntax failure on standalone `perl -c src/mcp.pl` or `perl -c src/session_store.pl` | Medium | Define `sub env_lookup` without prototypes (`sub env_lookup { ... }`) and always invoke with parentheses `env_lookup(...)`. |
| Accidentally changing `_tool_fetch_url()` empty `CODE_CACERT=''` disable behavior | Medium | Preserve the `exists $ENV{CODE_CACERT} || exists $ENV{CLAUDE_CACERT}` branch after calling `env_lookup('CODE_CACERT', 'CLAUDE_CACERT')`. |
| Perl 5.10+ syntax creeping into helper or refactored call sites (e.g., `//`) | High | Run `scripts/check_minimum_version.pl --perl 5.008006` in Task 1 and Task 5. |

## Open Questions
- None — Issue #44 explicitly endorses multi-key `env_lookup` in `src/header.pl`, and all call sites and standalone constraints have been verified directly against the codebase and test suite.
