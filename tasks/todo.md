# Todo Checklist: Enforce 500-Line Maximum File Size Rule

## Phase 1: Rule Definition & Enforcement Tooling

### Task 1: Document 500-line rule in `AGENTS.md` and create `scripts/check_line_limit.pl`
**Description:** Add the 500-line maximum file size rule to `AGENTS.md` (Section 4) and update the stale 1000-line note in the Lifecycle Hooks section. Create a pure Perl 5.8.6 script `scripts/check_line_limit.pl` that accepts `--max-lines N` (default `500`) and file paths, counts lines in each file, reports any violations (`<file>: <N> lines (max <limit>)`), and exits non-zero if any file exceeds the limit.
**Acceptance criteria:**
- [x] `AGENTS.md` Section 4 documents the 500-line limit for Perl source, test, script, and example files (excluding generated `code-agent.pl`), and removes the stale 1000-line note.
- [x] `scripts/check_line_limit.pl` uses only Perl 5.8.6 core modules and passes `perl -c` and `scripts/check_minimum_version.pl --perl 5.008006`.
- [x] `scripts/check_line_limit.pl` exits 0 when all given files are `<= max-lines` and exits non-zero with file + line count diagnostics when any file exceeds `max-lines`.
**Verification:**
- [x] `perl -c scripts/check_line_limit.pl`
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 scripts/check_line_limit.pl`
**Dependencies:** None
**Files likely touched:**
- `AGENTS.md`
- `scripts/check_line_limit.pl`
**Estimated scope:** Small (2 files)

### Task 2: Add `t/file_line_limit.t` and register `scripts/check_line_limit.pl` in `t/minimum_version.t` & CI
**Description:** Create `t/file_line_limit.t` to unit-test `scripts/check_line_limit.pl` (pass on `<= 500` lines, fail on `> 500` lines, custom `--max-lines`) and enforce the 500-line limit across all repository Perl files (`build.pl`, `src/*.pl`, `t/*.t`, `scripts/*.pl`, `examples/hooks/*.pl`, excluding generated `code-agent.pl`). Add `scripts/check_line_limit.pl` to `t/minimum_version.t` and `.github/workflows/test.yml` static-compatibility check.
**Acceptance criteria:**
- [x] `t/file_line_limit.t` tests both temp-file pass/fail cases and all repo Perl files (`build.pl`, `src/*.pl`, `t/*.t`, `scripts/*.pl`, `examples/hooks/*.pl`).
- [x] `t/minimum_version.t` includes `scripts/check_line_limit.pl` in its compatibility check.
- [x] `.github/workflows/test.yml` includes `scripts/check_line_limit.pl` in the `check_minimum_version.pl` invocation.
**Verification:**
- [x] `prove -I. t/minimum_version.t`
- [x] `perl -c t/file_line_limit.t`
**Dependencies:** Task 1
**Files likely touched:**
- `t/file_line_limit.t`
- `t/minimum_version.t`
- `.github/workflows/test.yml`
**Estimated scope:** Small (3 files)

## Checkpoint: Foundation
- [x] `perl -c scripts/check_line_limit.pl` and `prove -I. t/minimum_version.t` pass
- [x] `t/file_line_limit.t` runs cleanly (temp-file checks pass; repo scan lists the 15 oversized files to be split in Phases 2–5)

---

## Phase 2: Split Small/Medium `src/*.pl` Modules (501–641 lines)

### Task 3: Split `src/header.pl` (501) and `src/prompts.pl` (530)
**Description:** Move tool parameter & search helpers (`_first_nonempty_param` through `_compile_search_regex`) from `src/header.pl` into `src/tool_params.pl`. Split `src/prompts.pl` by moving `AGENTS.md` discovery, skills discovery, datetime, and `get_effective_system_prompt()` into `src/prompts_context.pl`. Update `build.pl` `@MODULES`, `t/build.t`, and any direct-require tests (`t/system_info_prompts.t`, `t/tools_and_prompts_config.t`).
**Acceptance criteria:**
- [x] `src/header.pl`, `src/tool_params.pl`, `src/prompts.pl`, and `src/prompts_context.pl` are each `<= 500` lines.
- [x] `build.pl` `@MODULES` includes `src/tool_params.pl` and `src/prompts_context.pl` in dependency order; `t/build.t` matches.
- [x] All direct-require tests load the new companion modules and pass.
**Verification:**
- [x] `perl build.pl && perl build.pl --check`
- [x] `prove -I. t/build.t t/header_config.t t/tools_and_prompts_config.t t/agents_context.t t/skills_context.t t/system_info_prompts.t`
**Dependencies:** Task 2
**Files likely touched:**
- `src/header.pl`, `src/tool_params.pl`, `src/prompts.pl`, `src/prompts_context.pl`
- `build.pl`, `t/build.t`, `t/system_info_prompts.t`, `t/tools_and_prompts_config.t`
**Estimated scope:** Medium (6–8 files)

### Task 4: Split `src/markdown.pl` (613) and `src/system_info.pl` (632)
**Description:** Move markdown table width allocation and rendering helpers (`_visible_width` through `_render_markdown_table`) from `src/markdown.pl` into `src/markdown_table.pl`, keeping a conditional `require` in `src/markdown.pl`'s standalone CLI guard (`!caller && $0 =~ /markdown\.pl$/`). Move hardware/OS detection helpers (`_format_ram` through `clear_system_info_cache`) from `src/system_info.pl` into `src/system_info_detect.pl`. Update `build.pl`, `t/build.t`, and direct-require tests (`t/markdown.t`, `t/system_info.t`, `t/system_info_prompts.t`, `t/sysinfo_command.t`, `t/tools_and_prompts_config.t`).
**Acceptance criteria:**
- [x] `src/markdown.pl`, `src/markdown_table.pl`, `src/system_info.pl`, and `src/system_info_detect.pl` are each `<= 500` lines.
- [x] Standalone `perl src/markdown.pl` CLI execution continues to work.
- [x] `build.pl` `@MODULES` and `t/build.t` are updated and in sync.
**Verification:**
- [x] `perl build.pl && perl build.pl --check`
- [x] `prove -I. t/build.t t/markdown.t t/system_info.t t/system_info_prompts.t t/sysinfo_command.t t/tools_and_prompts_config.t`
**Dependencies:** Task 3
**Files likely touched:**
- `src/markdown.pl`, `src/markdown_table.pl`, `src/system_info.pl`, `src/system_info_detect.pl`
- `build.pl`, `t/build.t`, `t/markdown.t`, `t/system_info.t`, `t/system_info_prompts.t`, `t/sysinfo_command.t`, `t/tools_and_prompts_config.t`
**Estimated scope:** Medium (5–10 files)

### Task 5: Split `src/ui.pl` (641)
**Description:** Move session statistics and resume summary formatting helpers (`format_duration` through `format_session_resume_summary`) from `src/ui.pl` into `src/ui_session.pl`. Update `build.pl` `@MODULES` and `t/build.t`.
**Acceptance criteria:**
- [x] `src/ui.pl` and `src/ui_session.pl` are each `<= 500` lines.
- [x] `build.pl` `@MODULES` and `t/build.t` are updated and in sync.
**Verification:**
- [x] `perl build.pl && perl build.pl --check`
- [x] `prove -I. t/build.t t/banner.t t/tool_call_visuals.t t/stats_command.t t/startup_status.t t/low_level_runtime_config.t`
**Dependencies:** Task 4
**Files likely touched:**
- `src/ui.pl`, `src/ui_session.pl`, `build.pl`, `t/build.t`
**Estimated scope:** Small (4 files)

## Checkpoint: Phase 2
- [x] `perl build.pl --check` passes
- [x] All tests touched in Phase 2 pass

---

## Phase 3: Split Large `src/*.pl` Modules (764–922 lines)

### Task 6: Split `src/session.pl` (764)
**Description:** Split `src/session.pl` into three cohesive modules: `src/session.pl` (accessors, stats recording, session init/archive, `/new`, `/help`, `/ctx`, `/auto`, `/manual`, `/models`, `/stats`, `/sysinfo`), `src/session_compact.pl` (`compact_tool_result_content`, `estimate_session_chars`, turn counting, `compact_session_history`, `auto_compact_session_if_needed`, `handle_compact_command`), and `src/session_title.pl` (title sanitization/generation, `switch_to_session`, `delete_session_command`, `handle_session_command`). Update `build.pl`, `t/build.t`, and direct-require tests (`t/session_and_repl_config.t`, `t/sysinfo_command.t`).
**Acceptance criteria:**
- [x] `src/session.pl`, `src/session_compact.pl`, and `src/session_title.pl` are each `<= 500` lines.
- [x] `build.pl` `@MODULES` and `t/build.t` are updated and in sync.
**Verification:**
- [x] `perl build.pl && perl build.pl --check`
- [x] `prove -I. t/build.t t/session_*.t t/compact_context.t t/ctx_command.t t/stats_command.t t/new_command.t t/sysinfo_command.t`
**Dependencies:** Task 5
**Files likely touched:**
- `src/session.pl`, `src/session_compact.pl`, `src/session_title.pl`
- `build.pl`, `t/build.t`, `t/session_and_repl_config.t`, `t/sysinfo_command.t`
**Estimated scope:** Medium (5–7 files)

### Task 7: Split `src/terminal.pl` (764)
**Description:** Move terminal timing, debug logging, UTF-8/width calculations, `_term_size`, CPR queries, size probing, and `_walk_position` into `src/terminal_geometry.pl`, exposing `_is_cached_term_valid()` so `read_line_interactive()` in `src/terminal.pl` does not rely on a shared lexical variable across files. Keep `read_line_interactive`, `read_secret_or_cancel`, `read_line_or_cancel`, and `_read_prompt_or_cancel` in `src/terminal.pl`. Update `build.pl`, `t/build.t`, and `t/low_level_runtime_config.t` if needed.
**Acceptance criteria:**
- [x] `src/terminal_geometry.pl` and `src/terminal.pl` are each `<= 500` lines.
- [x] No shared lexical state leaks across file boundaries.
- [x] `build.pl` `@MODULES` and `t/build.t` are updated and in sync.
**Verification:**
- [x] `perl build.pl && perl build.pl --check`
- [x] `prove -I. t/build.t t/terminal_size_probe.t t/low_level_runtime_config.t`
**Dependencies:** Task 6
**Files likely touched:**
- `src/terminal_geometry.pl`, `src/terminal.pl`, `build.pl`, `t/build.t`, `t/low_level_runtime_config.t`
**Estimated scope:** Medium (4–5 files)

### Task 8: Split `src/tools.pl` (842)
**Description:** Split `src/tools.pl` into `src/tools_file.pl` (file read/write/edit/list_dir/grep/glob implementations), `src/tools_exec.pl` (shell execution, process tree kill, truncation, `fetch_url`), and `src/tools.pl` (`@TOOLS` definitions, `confirm`, `confirm_tool`, `get_subagent_tools`, `format_tool_result`, `run_tool`, `_dispatch_tool`). Update `build.pl`, `t/build.t`, and direct-require tests (`t/tools_and_prompts_config.t`, `t/providers_and_mcp_config.t`).
**Acceptance criteria:**
- [x] `src/tools_file.pl`, `src/tools_exec.pl`, and `src/tools.pl` are each `<= 500` lines.
- [x] `build.pl` `@MODULES` and `t/build.t` are updated and in sync.
**Verification:**
- [x] `perl build.pl && perl build.pl --check`
- [x] `prove -I. t/build.t t/tool_*.t t/tools_and_prompts_config.t t/shell_timeout_truncation.t t/hooks_tools.t`
**Dependencies:** Task 7
**Files likely touched:**
- `src/tools_file.pl`, `src/tools_exec.pl`, `src/tools.pl`
- `build.pl`, `t/build.t`, `t/tools_and_prompts_config.t`, `t/providers_and_mcp_config.t`
**Estimated scope:** Medium (5–7 files)

### Task 9: Split `src/providers.pl` (922)
**Description:** Split `src/providers.pl` into `src/providers_request.pl` (`build_headers`, `build_request*`, Gemini schema cleaners, thinking config), `src/providers_response.pl` (`parse_response*`, `has_thinking_block`, `is_response_truncated`, `extract_api_usage*`), and `src/providers.pl` (`fetch_models*` and `gemini_key_setup*`). Update `build.pl`, `t/build.t`, and `t/providers_and_mcp_config.t`.
**Acceptance criteria:**
- [x] `src/providers_request.pl`, `src/providers_response.pl`, and `src/providers.pl` are each `<= 500` lines.
- [x] `build.pl` `@MODULES` and `t/build.t` are updated and in sync.
**Verification:**
- [x] `perl build.pl && perl build.pl --check`
- [x] `prove -I. t/build.t t/providers_and_mcp_config.t t/call_api.t t/fetch_models.t t/retry.t t/thinking_visuals.t`
**Dependencies:** Task 8
**Files likely touched:**
- `src/providers_request.pl`, `src/providers_response.pl`, `src/providers.pl`
- `build.pl`, `t/build.t`, `t/providers_and_mcp_config.t`
**Estimated scope:** Medium (5–6 files)

## Checkpoint: Phase 3
- [x] `perl build.pl --check` passes
- [x] All tests touched in Phase 3 pass

---

## Phase 4: Split `src/mcp.pl` (1676 lines)

### Task 10: Split `src/mcp.pl` into 6 focused modules
**Description:** Split `src/mcp.pl` along its existing architectural boundaries:
- `src/mcp_config.pl`: constants/state hashes, config path discovery, parsing, loading, saving
- `src/mcp_protocol.pl`: JSON-RPC 2.0 request/notification builders, SSE extraction, response parsing, schema normalization
- `src/mcp_transport.pl`: curl/cacert resolution, headers, curl config writing, `mcp_http_post`
- `src/mcp_client.pl`: tool/skill unregistration, disconnect, pagination, capability checks, handshake, `mcp_connect_server`
- `src/mcp_exec.pl`: result formatting, elicitation, async task polling, `mcp_execute_tool`, `mcp_read_resource`, `mcp_init_all`
- `src/mcp.pl`: `/mcp` interactive CLI subcommands and `handle_mcp_command`
Update `build.pl`, `t/build.t`, `t/providers_and_mcp_config.t`, and `t/mcp.t`.
**Acceptance criteria:**
- [x] All 6 `src/mcp*.pl` files are each `<= 500` lines.
- [x] `build.pl` `@MODULES` lists all 6 in dependency order; `t/build.t` matches.
- [x] `t/mcp.t` and `t/providers_and_mcp_config.t` pass.
**Verification:**
- [x] `perl build.pl && perl build.pl --check`
- [x] `prove -I. t/build.t t/mcp.t t/providers_and_mcp_config.t`
**Dependencies:** Task 9
**Files likely touched:**
- `src/mcp_config.pl`, `src/mcp_protocol.pl`, `src/mcp_transport.pl`, `src/mcp_client.pl`, `src/mcp_exec.pl`, `src/mcp.pl`
- `build.pl`, `t/build.t`, `t/mcp.t`, `t/providers_and_mcp_config.t`
**Estimated scope:** Medium (5–10 files; clean extraction of existing sections)

## Checkpoint: Phase 4
- [x] `perl build.pl --check` passes
- [x] All `src/*.pl` files are `<= 500` lines
- [x] `t/mcp.t` and `t/providers_and_mcp_config.t` pass

---

## Phase 5: Split Oversized `t/*.t` Test Files

### Task 11: Split `t/thinking_visuals.t` (523) and `t/session_and_repl_config.t` (579)
**Description:** Split `t/thinking_visuals.t` into `t/thinking_visuals.t` (sections 1–6) and `t/thinking_truncation.t` (sections 7–9). Split `t/session_and_repl_config.t` into `t/session_and_repl_config.t` (sections 1–6) and `t/repl_startup_config.t` (sections 7–8).
**Acceptance criteria:**
- [x] Each of the 4 resulting `.t` files is `<= 500` lines and passes `prove`.
- [x] Total test assertions preserved with no dropped test cases.
**Verification:**
- [x] `prove -I. t/thinking_visuals.t t/thinking_truncation.t t/session_and_repl_config.t t/repl_startup_config.t`
**Dependencies:** Task 10
**Files likely touched:**
- `t/thinking_visuals.t`, `t/thinking_truncation.t`, `t/session_and_repl_config.t`, `t/repl_startup_config.t`
**Estimated scope:** Small (4 files)

### Task 12: Split `t/tool_read_edit_file.t` (756) and `t/subagents.t` (1088)
**Description:** Split `t/tool_read_edit_file.t` into `t/tool_read_file.t` (`read_file` tests), `t/tool_edit_file.t` (`edit_file` range/bounds/confirmation tests), and `t/tool_edit_file_target.t` (`edit_file` target/relocation tests). Split `t/subagents.t` into `t/subagents.t`, `t/subagents_models.t`, and `t/subagents_tools.t` along its existing section boundaries.
**Acceptance criteria:**
- [x] Each resulting `.t` file is `<= 500` lines and passes `prove`.
- [x] Total test assertions preserved with no dropped test cases.
**Verification:**
- [x] `prove -I. t/tool_read_file.t t/tool_edit_file.t t/tool_edit_file_target.t t/subagents.t t/subagents_models.t t/subagents_tools.t`
**Dependencies:** Task 11
**Files likely touched:**
- `t/tool_read_edit_file.t` (replaced/split), `t/tool_read_file.t`, `t/tool_edit_file.t`, `t/tool_edit_file_target.t`
- `t/subagents.t`, `t/subagents_models.t`, `t/subagents_tools.t`
**Estimated scope:** Medium (6–7 files)

### Task 13: Split `t/mcp.t` (2763) into focused `t/mcp_*.t` test files
**Description:** Split `t/mcp.t` along its existing numbered sections into focused test files each `<= 500` lines: `t/mcp_config.t`, `t/mcp_protocol.t`, `t/mcp_transport.t`, `t/mcp_lifecycle.t`, `t/mcp_tools_cli.t`, `t/mcp_schema.t`, `t/mcp_20_tasks.t`, `t/mcp_20_elicitation.t`, and `t/mcp_skills_resources.t` (removing the monolithic `t/mcp.t`).
**Acceptance criteria:**
- [x] Every `t/mcp*.t` file is `<= 500` lines.
- [x] Every test case (Tests 1–56 + MCP 2.0 + skills/resources) is preserved and passes `prove`.
**Verification:**
- [x] `prove -I. t/mcp*.t`
- [x] `prove -I. t/file_line_limit.t`
**Dependencies:** Task 12
**Files likely touched:**
- `t/mcp.t` (removed/split into `t/mcp_*.t`)
**Estimated scope:** Medium (8–9 files; clean section splits)

## Checkpoint: Phase 5
- [x] `prove -I. t/file_line_limit.t` passes with 0 violations across all repo Perl files

---

## Phase 6: Final Verification & Context Maintenance

### Task 14: Run full verification suite and refresh context/symbol graphs
**Description:** Run the complete verification suite (`perl build.pl --check`, `scripts/check_minimum_version.pl`, `prove -I. t/*.t`), then run the `codebase-context-generator` scripts to update `.context_cache` and `context/signatures.md` for the newly split modules and verify context integrity.
**Acceptance criteria:**
- [x] `perl build.pl --check` exits 0.
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/*.pl src/*.pl` exits 0.
- [x] `prove -I. t/*.t` passes 100% including `t/file_line_limit.t` and `t/minimum_version.t`.
- [x] Context & symbol graphs updated and `verify_context.py --root .` passes.
**Verification:**
- [x] `perl build.pl --check`
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl scripts/check_line_limit.pl src/*.pl scripts/*.pl`
- [x] `prove -I. t/*.t`
- [x] `python3 ~/.claude/skills/codebase-context-generator/scripts/verify_context.py --root .`
**Dependencies:** Task 13
**Files likely touched:**
- `.context_cache/*`, `context/signatures.md`
**Estimated scope:** Small (automated regeneration & verification)
