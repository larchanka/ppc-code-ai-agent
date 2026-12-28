# Implementation Plan: Redesign `edit_file` to Match Claude Code `Edit` API

## Overview
Redesign the `edit_file` tool in `ppc-code-ai-agent` to use Claude Code's `Edit` API (`path`, `old_string`, `new_string`, `replace_all`) as its primary schema and behavior, fixing the schema/implementation mismatch, adding `replace_all` support, rejecting empty `old_string` / missing `new_string` / no-op edits, and preserving CRLF line endings. Backward-compatible runtime support for `target`/`content`/`replacement`/`new_text` and line-range (`start_line`/`end_line`) editing is retained so existing callers and tests continue to work.

## Architecture Decisions
- **Primary Schema (`src/tools.pl`)**: Expose `path`, `old_string`, `new_string`, and optional `replace_all` (boolean) in `@TOOLS`, with `required => ['path', 'old_string', 'new_string']`. Remove `start_line`, `end_line`, `target`, and `content` from the schema so the model uses exact string replacement unambiguously.
- **Backward-Compatible Dispatch (`src/tools_file.pl`)**:
  - In `_tool_edit_file`, resolve `old_string` (or `target` alias) and `new_string` (or `content`/`replacement`/`new_text` aliases).
  - If `old_string`/`target` is present without both `start_line` and `end_line`, run exact-string replacement (`_edit_file_by_target`).
  - If `start_line` or `end_line` is present (legacy line-range mode), delegate to `_edit_file_by_range`.
  - If neither `old_string`/`target` nor `start_line`/`end_line` is present, return `"Error: missing required 'old_string' parameter"` before opening the file or prompting `confirm_tool`.
- **String Replacement Semantics (`_edit_file_by_target`)**:
  - Reject empty `old_string` (`"Error: 'old_string' must be a non-empty string"`), missing `new_string` (`"Error: missing required 'new_string' parameter"`), and identical `old_string eq new_string` (`"Error: 'new_string' must be different from 'old_string'"`).
  - Preserve file line endings: try exact match in raw file content first; if not found and the file contains `\r\n`, convert `\r?\n` to `\r\n` in `old_string`/`new_string` and match directly in raw content so surrounding lines (and mixed line endings) remain untouched.
  - Support `replace_all`: when false/omitted, require uniqueness (error with count and hint to provide more context or set `replace_all`); when true, replace all non-overlapping occurrences left-to-right using `index` + `substr` (advancing past `length($new_string)` to prevent infinite loops when `new_string` contains `old_string`).
- **UI & Prompts (`src/ui.pl`, `src/prompts.pl`)**:
  - Update `_summary_edit_file` to recognize `new_string` (and `replace_all`).
  - Update `$FILE_EDITING_RULES` in `src/prompts.pl` to document `old_string`, `new_string`, and `replace_all` instead of `target` and `end_line = start_line - 1`.
- **Perl 5.8.6 & 500-Line Constraints**: Keep all changes pure Perl 5.8.6 and ensure every hand-maintained `.pl`/`.t` file stays under 500 lines.

## Task List

### Phase 1: Schema, Core Logic & UI Summary
- [ ] Task 1: Update `edit_file` schema in `src/tools.pl` to `path`, `old_string`, `new_string`, `replace_all`
- [ ] Task 2: Redesign `_tool_edit_file` and `_edit_file_by_target` in `src/tools_file.pl` (validation, `replace_all`, CRLF preservation, backward-compatible aliases/line-range)
- [ ] Task 3: Update `_summary_edit_file` in `src/ui.pl` and `$FILE_EDITING_RULES` in `src/prompts.pl`

### Checkpoint: Core Implementation
- [ ] `perl build.pl` succeeds cleanly
- [ ] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` passes
- [ ] `perl scripts/check_line_limit.pl` passes

### Phase 2: Tests & Documentation
- [ ] Task 4: Update `t/tool_edit_file.t`, `t/tool_edit_file_target.t`, and `t/tool_call_visuals.t` for new schema, `replace_all`, edge cases, and UI summary
- [ ] Task 5: Update `README.md` and `context/` docs, rebuild `code-agent.pl`, and run full verification suite

### Checkpoint: Complete
- [ ] All tests pass (`prove -I. t/*.t`)
- [ ] `perl build.pl --check`, line-limit check, and Perl 5.8.6 check pass
- [ ] Ready for review

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Existing tests assert old schema (`start_line`, `end_line`, `content` in `required`) or old error text (`target text not found`) | Medium | Update `t/tool_edit_file.t` and `t/tool_edit_file_target.t` in Task 4 to match the new API while keeping line-range fallback tests intact. |
| `replace_all` infinite loop if `new_string` contains `old_string` | High | Advance search offset by `length($new_string)` after each replacement in the `index` loop, and add a dedicated regression test. |
| File exceeds 500-line limit (`t/tool_edit_file_target.t` is 373 lines, `src/tools_file.pl` is 370 lines) | Medium | Keep edits concise; verify with `perl scripts/check_line_limit.pl` after each phase. |
