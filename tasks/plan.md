# Implementation Plan: Enforce 500-Line Maximum File Size Rule

## Overview
Introduce and enforce a repository-wide rule that Perl source, test, script, and example files must not exceed 500 lines (`build.pl`, `src/*.pl`, `t/*.t`, `scripts/*.pl`, `examples/**/*.pl`), while excluding the generated single-file distribution artifact `code-agent.pl` and non-Perl assets (`curl`, `cacert.pem`, docs, `context/signatures.md`). We will document the rule in `AGENTS.md`, build a pure Perl 5.8.6 line-limit checker (`scripts/check_line_limit.pl`) + test suite (`t/file_line_limit.t`) so `prove -I. t/*.t` and all CI jobs enforce it automatically, and split the 10 oversized `src/*.pl` modules and 5 oversized `t/*.t` test files along their existing functional boundaries without altering any observable behavior.

## Architecture Decisions
- **Scope of the 500-line rule**: Applies to all Perl code files maintained by hand: `build.pl`, `src/*.pl`, `t/*.t`, `scripts/*.pl`, and `examples/hooks/*.pl`. Excludes `code-agent.pl` (concatenated distribution artifact built by `build.pl`), binary/external assets (`curl`, `cacert.pem`), and generated/markdown docs (`context/signatures.md`, `README.md`, `promo/index.html`).
- **Automated enforcement via `scripts/check_line_limit.pl` + `t/file_line_limit.t`**: Placing the check in `t/file_line_limit.t` guarantees it runs in `prove -I. t/*.t` locally and across all 3 CI jobs in `.github/workflows/test.yml` (`static-compatibility`, `test`, `test-perl-58`) with zero new CI dependencies. `scripts/check_line_limit.pl` will also be added to `t/minimum_version.t` and `.github/workflows/test.yml` static-compatibility checks to guarantee Perl 5.8.6 compliance.
- **Concatenated build preservation (`build.pl`)**: `build.pl` concatenates `@MODULES` in manifest order into `code-agent.pl`. Splitting a `src/*.pl` module into two or more `src/*.pl` files preserves 100% identical runtime symbols in `code-agent.pl` as long as `@MODULES` lists dependencies before dependents.
- **Direct-require test seams (`t/*.t`)**: Several tests `require "$root_dir/src/<module>.pl"` directly instead of loading `code-agent.pl`. Whenever a `src/*.pl` module is split, any test that `require`s it directly will be updated to `require` its split companion file(s) as well. For `src/markdown.pl` standalone CLI mode (`perl src/markdown.pl`), `src/markdown.pl` will conditionally `require` `src/markdown_table.pl` only when invoked directly (`!caller && !defined &_render_markdown_table`).
- **Lexical state in `src/terminal.pl`**: `src/terminal.pl` wraps its helpers in a `{ ... }` lexical block where `read_line_interactive()` reads `$_cached_term_valid`. Splitting out `src/terminal_geometry.pl` will expose a small accessor `_is_cached_term_valid()` so no lexical variable is shared across files.

## Dependency Graph
```
AGENTS.md rule + scripts/check_line_limit.pl + t/file_line_limit.t (Foundation)
    │
    ├── Phase 2: Split small/medium src/*.pl (header, prompts, markdown, system_info, ui)
    │       └── Update build.pl, t/build.t, and direct-require tests
    │
    ├── Phase 3: Split larger src/*.pl (session, terminal, tools, providers)
    │       └── Update build.pl, t/build.t, and direct-require tests
    │
    ├── Phase 4: Split src/mcp.pl into 5 focused modules
    │       └── Update build.pl, t/build.t, and MCP direct-require tests
    │
    ├── Phase 5: Split 5 oversized t/*.t test files
    │
    └── Phase 6: Rebuild code-agent.pl, run full verification & refresh context graphs
```

## Task List

### Phase 1: Rule Definition & Enforcement Tooling
- [ ] Task 1: Document 500-line rule in `AGENTS.md` and create `scripts/check_line_limit.pl`
- [ ] Task 2: Add `t/file_line_limit.t` and register `scripts/check_line_limit.pl` in `t/minimum_version.t` & CI

### Checkpoint: Foundation
- [ ] `perl -c scripts/check_line_limit.pl` passes and `prove -I. t/minimum_version.t` passes
- [ ] `t/file_line_limit.t` unit tests pass (and currently reports the 15 oversized files as expected until Phases 2–5 complete)

### Phase 2: Split Small/Medium `src/*.pl` Modules (501–641 lines)
- [ ] Task 3: Split `src/header.pl` (501) into `src/header.pl` + `src/tool_params.pl`, and `src/prompts.pl` (530) into `src/prompts.pl` + `src/prompts_context.pl`
- [ ] Task 4: Split `src/markdown.pl` (613) into `src/markdown_table.pl` + `src/markdown.pl`, and `src/system_info.pl` (632) into `src/system_info_detect.pl` + `src/system_info.pl`
- [ ] Task 5: Split `src/ui.pl` (641) into `src/ui.pl` + `src/ui_session.pl`

### Checkpoint: Phase 2
- [ ] `perl build.pl` and `perl build.pl --check` succeed
- [ ] Affected tests (`t/header_config.t`, `t/tools_and_prompts_config.t`, `t/agents_context.t`, `t/skills_context.t`, `t/markdown.t`, `t/system_info.t`, `t/system_info_prompts.t`, `t/sysinfo_command.t`, `t/banner.t`, `t/tool_call_visuals.t`, `t/stats_command.t`, `t/build.t`) pass

### Phase 3: Split Large `src/*.pl` Modules (764–922 lines)
- [ ] Task 6: Split `src/session.pl` (764) into `src/session.pl` + `src/session_compact.pl` + `src/session_title.pl`
- [ ] Task 7: Split `src/terminal.pl` (764) into `src/terminal_geometry.pl` + `src/terminal.pl`
- [ ] Task 8: Split `src/tools.pl` (842) into `src/tools_file.pl` + `src/tools_exec.pl` + `src/tools.pl`
- [ ] Task 9: Split `src/providers.pl` (922) into `src/providers_request.pl` + `src/providers_response.pl` + `src/providers.pl`

### Checkpoint: Phase 3
- [ ] `perl build.pl` and `perl build.pl --check` succeed
- [ ] Affected tests (`t/session_*.t`, `t/compact_context.t`, `t/terminal_size_probe.t`, `t/low_level_runtime_config.t`, `t/tool_*.t`, `t/shell_timeout_truncation.t`, `t/providers_and_mcp_config.t`, `t/call_api.t`, `t/fetch_models.t`, `t/retry.t`, `t/build.t`) pass

### Phase 4: Split `src/mcp.pl` (1676 lines)
- [ ] Task 10: Split `src/mcp.pl` into `src/mcp_config.pl`, `src/mcp_protocol.pl`, `src/mcp_transport.pl`, `src/mcp_client.pl`, `src/mcp_exec.pl`, and `src/mcp.pl`

### Checkpoint: Phase 4
- [ ] `perl build.pl` and `perl build.pl --check` succeed
- [ ] `prove -I. t/mcp.t t/providers_and_mcp_config.t t/build.t` pass

### Phase 5: Split Oversized `t/*.t` Test Files
- [ ] Task 11: Split `t/thinking_visuals.t` (523) and `t/session_and_repl_config.t` (579)
- [ ] Task 12: Split `t/tool_read_edit_file.t` (756) and `t/subagents.t` (1088)
- [ ] Task 13: Split `t/mcp.t` (2763) into focused `t/mcp_*.t` test files (all <= 500 lines)

### Checkpoint: Phase 5
- [ ] `prove -I. t/file_line_limit.t` passes with 0 violations across all repo Perl files

### Phase 6: Final Verification & Context Maintenance
- [ ] Task 14: Run full verification suite (`perl build.pl --check`, `check_minimum_version.pl`, `prove -I. t/*.t`) and refresh `.context_cache` / `context/signatures.md`

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Direct `require "src/<mod>.pl"` in tests misses newly split companion file | High | Grep all `src/` references before editing; update every affected test file and verify each checkpoint with `prove` |
| `t/build.t` hardcodes 18 modules and `@manifest` | Med | Update `t/build.t` module count and `@manifest` in sync with `build.pl` (or derive expected list cleanly) |
| Perl 5.8.6 incompatibility in new `scripts/check_line_limit.pl` or split files | High | Include `scripts/check_line_limit.pl` and all new `src/*.pl` in `check_minimum_version.pl` / `t/minimum_version.t` |
| Lexical state in `src/terminal.pl` (`$_cached_term_valid`) breaks when split | Med | Expose `_is_cached_term_valid()` accessor in `src/terminal_geometry.pl` |
| `perl src/markdown.pl` standalone CLI fails if `markdown_table.pl` is separate | Med | Conditionally `require` `src/markdown_table.pl` inside the `if (!caller && $0 =~ /markdown\.pl$/)` CLI guard |
