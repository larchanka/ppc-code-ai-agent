# Task Checklist: Redesign `edit_file` to Match Claude Code `Edit` API

## Task 1: Update `edit_file` schema in `src/tools.pl`
**Description:** Update the `edit_file` entry in `@TOOLS` in `src/tools.pl` to expose Claude Code's `Edit` API: `path`, `old_string`, `new_string`, and `replace_all` (boolean), with `required => ['path', 'old_string', 'new_string']`.
**Acceptance criteria:**
- [x] `edit_file` schema in `@TOOLS` has `properties`: `path` (string), `old_string` (string), `new_string` (string), `replace_all` (boolean).
- [x] `edit_file` `required` array is `['path', 'old_string', 'new_string']`.
- [x] `start_line`, `end_line`, `target`, and `content` are removed from the `edit_file` schema.
**Verification:**
- [x] `perl -c src/tools.pl` (or `perl build.pl && perl -c code-agent.pl`) passes.
**Dependencies:** None
**Files likely touched:** `src/tools.pl`
**Estimated scope:** XS

## Task 2: Redesign `_tool_edit_file` and `_edit_file_by_target` in `src/tools_file.pl`
**Description:** Update `_tool_edit_file` to resolve `old_string` (with `target` alias) and `new_string` (with `content`, `replacement`, `new_text` aliases) and `replace_all` boolean. Validate non-empty `old_string`, defined `new_string`, and `old_string ne new_string` before `confirm_tool`. Update `_edit_file_by_target` to support `replace_all` (non-overlapping left-to-right replacement) and preserve CRLF line endings without corrupting the rest of the file. Keep `_edit_file_by_range` fallback when `start_line` or `end_line` is passed.
**Acceptance criteria:**
- [x] Empty `old_string` returns `"Error: 'old_string' must be a non-empty string"`.
- [x] Missing `new_string` (and no `content`/`replacement`/`new_text`) returns `"Error: missing required 'new_string' parameter"`.
- [x] Identical `old_string` and `new_string` returns `"Error: 'new_string' must be different from 'old_string'"`.
- [x] Missing `old_string` without line-range params returns `"Error: missing required 'old_string' parameter"` before `confirm_tool`.
- [x] Multiple occurrences fail with actionable error when `replace_all` is false/omitted, and all occurrences are replaced when `replace_all` is true (including when `new_string` contains `old_string`).
- [x] CRLF files preserve `\r\n` line endings even when `old_string`/`new_string` use `\n`.
- [x] Legacy line-range calls (`start_line`/`end_line`) continue to work via `_edit_file_by_range`.
**Verification:**
- [x] `perl build.pl && perl -c code-agent.pl` passes.
- [x] `perl scripts/check_line_limit.pl` passes (`src/tools_file.pl` <= 500 lines).
**Dependencies:** Task 1
**Files likely touched:** `src/tools_file.pl`
**Estimated scope:** S

## Task 3: Update `_summary_edit_file` in `src/ui.pl` and `$FILE_EDITING_RULES` in `src/prompts.pl`
**Description:** Update `_summary_edit_file` in `src/ui.pl` to resolve `new_string` (in addition to `content`/`replacement`/`new_text`) and indicate `replace_all` when set. Update `$FILE_EDITING_RULES` in `src/prompts.pl` to instruct the model to use `old_string`, `new_string`, and `replace_all` with `edit_file`.
**Acceptance criteria:**
- [x] `_summary_edit_file` formats `edit_file` calls using `new_string` and optionally `replace_all`, without breaking existing line-range summary formatting.
- [x] `$FILE_EDITING_RULES` in `src/prompts.pl` documents `old_string`, `new_string`, and `replace_all` and removes stale `end_line = start_line - 1` / `target` instructions for `edit_file`.
- [x] `$SYSTEM_PROMPT` still passes existing prompt structure checks (including `read_file` `start_line`..`end_line` slice docs).
**Verification:**
- [x] `perl build.pl && perl -c code-agent.pl` passes.
**Dependencies:** Task 2
**Files likely touched:** `src/ui.pl`, `src/prompts.pl`
**Estimated scope:** S

## Checkpoint: After Tasks 1-3
- [x] `perl build.pl` succeeds
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` passes
- [x] `perl scripts/check_line_limit.pl` passes

## Task 4: Update test suite for redesigned `edit_file` API
**Description:** Update `t/tool_edit_file.t`, `t/tool_edit_file_target.t`, and `t/tool_call_visuals.t` to verify the new `edit_file` schema, `old_string`/`new_string`/`replace_all` behavior, validation errors (empty `old_string`, missing `new_string`, no-op edit), CRLF preservation, `new_string` containing `old_string` under `replace_all`, backward-compatible aliases and line-range fallback, and UI summary formatting.
**Acceptance criteria:**
- [x] `t/tool_edit_file.t` verifies new schema (`required => ['path', 'old_string', 'new_string']`, `replace_all` boolean) and all line-range fallback tests pass.
- [x] `t/tool_edit_file_target.t` covers `old_string`/`new_string`, `replace_all => 1` & `0`, empty `old_string`, missing `new_string`, no-op edit, CRLF preservation, self-overlapping `replace_all`, and legacy `target`/`content` aliases.
- [x] `t/tool_call_visuals.t` verifies `_summary_edit_file` with `old_string`/`new_string`/`replace_all`.
**Verification:**
- [x] `prove -I. t/tool_edit_file.t t/tool_edit_file_target.t t/tool_call_visuals.t` passes 100%.
- [x] `perl scripts/check_line_limit.pl` passes.
**Dependencies:** Tasks 1, 2, 3
**Files likely touched:** `t/tool_edit_file.t`, `t/tool_edit_file_target.t`, `t/tool_call_visuals.t`
**Estimated scope:** M

## Task 5: Update docs, rebuild standalone artifact, and run full verification
**Description:** Update `edit_file` documentation in `README.md` (and `context/architecture.md` / `context/conventions.md` if needed), rebuild `code-agent.pl`, refresh context symbol graphs, and run the entire test and compatibility suite.
**Acceptance criteria:**
- [x] `README.md` accurately describes `edit_file` (`old_string`, `new_string`, `replace_all`).
- [x] `perl build.pl --check` passes.
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` passes.
- [x] `perl scripts/check_line_limit.pl` passes.
- [x] `prove -I. t/*.t` passes all test files.
**Verification:**
- [x] All commands above exit with status 0.
**Dependencies:** Task 4
**Files likely touched:** `README.md`, `code-agent.pl`, `context/*`
**Estimated scope:** S
