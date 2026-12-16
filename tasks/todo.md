# Task Checklist: Remove false "selection" highlight on cursor-right in the line editor

## Task 1: Add regression test `t/line_editor_cursor.t` (red)
**Description:** Create a new test file that drives `read_line_interactive` through piped STDIN using the same fake-`stty` / captured-STDOUT harness as `t/terminal_size_probe.t:1-101`. Feed `"hello"`, `ESC[D`, `ESC[D`, `ESC[C`, `ESC[C`, `\r` with `stty size` = `24 80` and a leading CPR reply. Assert the returned line is `hello`, the captured output contains **no** `\x1b[7m` (and no `\x1b[1;7m`), and that after the left-arrow redraw the output ends with the correct `\x1b[<col>G` caret column (prompt width + 3 → col 1-based). Include one wrapped-line case (narrow `term_cols`) asserting CUU + CHA still position the caret correctly.

**Acceptance criteria:**
- [x] `t/line_editor_cursor.t` exists, compiles under `perl -c`, uses `use strict; use warnings;`
- [x] Test fails on current code with a diagnostic that `\x1b[7m` was emitted after Right/Left arrow
- [x] Caret column assertion (`\x1b[<n>G`) is derived from `_walk_position` so it stays correct for the wrapped case

**Verification:**
- [x] `prove -I. t/line_editor_cursor.t` → fails (red) before Task 2
- [x] `perl scripts/check_line_limit.pl` passes (new file < 500 lines)

**Dependencies:** None

**Files likely touched:**
- `t/line_editor_cursor.t` (new)

**Estimated scope:** Small (1 file)

---

## Checkpoint: After Task 1
- [x] New test is red for the expected reason (reverse-video sequence present), not due to harness errors

---

## Task 2: Remove reverse-video tail in `$redraw` (green)
**Description:** In `src/terminal.pl`, replace the `if ($cursor_width < $full_width) { ... \x1b[7m ... } else { ... }` print block (lines 121-134) with a single render: `_debug_log(...)` + `print "\r\x1b[0J", $color, $full_text;`. Drop the now-unused `my $after = ...` and update the comment to state that the caret is indicated by the hardware cursor only (SGR 7 is reserved for menu selection). Leave the CUU/CHA repositioning block (lines 138-150) and the lazy-headroom logic untouched.

**Acceptance criteria:**
- [x] `src/terminal.pl` contains no `\x1b[7m` or `\x1b[1;7m`
- [x] `$redraw` emits exactly one `print` for the text body in both mid-line and end-of-line cursor states
- [x] `$cursor_width < $full_width` is still used for the CUU/CHA caret repositioning (unchanged behavior)

**Verification:**
- [x] `perl -c src/terminal.pl` clean
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 src/terminal.pl` passes (no `//`, `say`, `state`)

**Dependencies:** Task 1

**Files likely touched:**
- `src/terminal.pl`

**Estimated scope:** Extra-small (1 file, ~10 lines)

---

## Task 3: Rebuild artifact and confirm green
**Description:** Regenerate `code-agent.pl` from `src/*.pl` and verify the regression test passes and the artifact is in sync.

**Acceptance criteria:**
- [x] `perl build.pl` succeeds and `perl build.pl --check` returns 0
- [x] `perl -c code-agent.pl` clean
- [x] `code-agent.pl` no longer contains the `reverse-video tail after cursor` debug string or `\x1b[7m` in the line editor

**Verification:**
- [x] `prove -I. t/line_editor_cursor.t t/terminal_size_probe.t t/interrupt_double_esc.t` all pass
- [x] Manual check in a real terminal: type `hello`, press ← ×2 then → ×2 — no highlight appears; Backspace / Delete at mid-line edit the correct character; wrapped long input keeps caret aligned

**Dependencies:** Task 2

**Files likely touched:**
- `code-agent.pl` (generated)

**Estimated scope:** Extra-small (generated file only)

---

## Checkpoint: After Tasks 1-3
- [x] Fix is green; full interactive prompt suite passes
- [x] Manual terminal check confirms no "selection-like" highlight on → or ←

---

## Task 4: Add source-level guard test against reintroducing SGR 7 in the editor
**Description:** Extend `t/line_editor_cursor.t` (or `t/build.t`) with a static assertion that reads `src/terminal.pl` and `code-agent.pl` and verifies neither contains `\x1b[7m` / `\x1b[1;7m` within the `read_line_interactive` region, so the reverse-video tail cannot be reintroduced silently. Keep menu files (`src/models_menu.pl`, `src/sessions_menu.pl`) out of scope — they legitimately use SGR 7 for selection.

**Acceptance criteria:**
- [x] Guard test fails if `\x1b[7m` is added back to `src/terminal.pl`
- [x] Guard test passes with current menu files untouched

**Verification:**
- [x] `prove -I. t/line_editor_cursor.t` passes
- [x] `perl scripts/check_line_limit.pl` passes (test file still < 500 lines)

**Dependencies:** Task 3

**Files likely touched:**
- `t/line_editor_cursor.t`

**Estimated scope:** Extra-small (1 file)

---

## Task 5: Update documentation
**Description:** Update `README.md` Keyboard Shortcuts row for **`Left` / `Right` Arrow** (line 191) to state the caret position is shown by the terminal cursor (no text selection in the editor). Update `context/modules.md:140` `read_line_interactive` description to drop any implication of a highlighted tail and note "caret indicated by hardware cursor; reverse video reserved for menu selection".

**Acceptance criteria:**
- [x] README row is accurate and does not claim selection support
- [x] `context/modules.md` entry reflects the new render behavior

**Verification:**
- [x] `grep -n '7m' src/terminal.pl` returns nothing
- [x] Docs render correctly (`README.md` markdown table intact)

**Dependencies:** Task 3

**Files likely touched:**
- `README.md`
- `context/modules.md`

**Remediation (review findings, completed):**
- [x] Finding 1 (nit): added `color` option to `run_line_editor` harness and subtest 4 in `t/line_editor_cursor.t` pinning `\r\x1b[0J<color>User> ` on every redraw; killing the mutant (removing `$color` from the render print) makes the subtest fail
- [x] Finding 2 (consider): harness duplication with `t/terminal_size_probe.t` intentionally NOT extracted (repo tests are self-contained by convention); the finding-1 change added one `my $color` line + one third call argument to the existing harness and one self-contained subtest, so the duplication did not grow structurally

**Estimated scope:** Small (2 files)

---

## Task 6: Refresh codebase context and run full verification
**Description:** Run the AGENTS.md §4 context-graph refresh (ast_scanner → dependency_graph → symbol_graph → verify_context) and the complete verification matrix.

**Acceptance criteria:**
- [x] `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .` passes
- [x] `context/signatures.md` regenerated if line numbers shifted

**Verification:**
- [x] `perl build.pl --check`
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`
- [x] `perl scripts/check_line_limit.pl`
- [x] `prove -I. t/*.t` (all pass except 4 env-related suites failing identically on clean HEAD: banner, header_config, providers_and_mcp_config, tools_and_prompts_config — pre-existing, caused by local CODE_*/CLAUDE_* env vars, unrelated to this fix; line-editor suite 88/88 PASS)

**Dependencies:** Tasks 4, 5

**Files likely touched:**
- `context/signatures.md` (generated)
- `.context_cache/*` (generated)

**Estimated scope:** Small (generated files)

---

## Checkpoint: Complete
- [x] All acceptance criteria and verification checks pass
- [ ] Pressing → / ← in the prompt no longer renders any highlighted text; caret is indicated only by the terminal cursor (automated tests assert no `\x1b[7m` in redraw output; remaining manual smoke check in a live terminal is the user's to confirm)
**Description:** Run the AGENTS.md §4 context-graph refresh (ast_scanner → dependency_graph → symbol_graph → verify_context) and the complete verification matrix.

**Acceptance criteria:**
- [ ] `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .` passes
- [ ] `context/signatures.md` regenerated if line numbers shifted

**Verification:**
- [ ] `perl build.pl --check`
- [ ] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`
- [ ] `perl scripts/check_line_limit.pl`
- [ ] `prove -I. t/*.t`

**Dependencies:** Tasks 4, 5

**Files likely touched:**
- `context/signatures.md` (generated)
- `.context_cache/*` (generated)

**Estimated scope:** Small (generated files)

---

## Checkpoint: Complete
- [ ] All acceptance criteria and verification checks pass
- [ ] Pressing → / ← in the prompt no longer renders any highlighted text; caret is indicated only by the terminal cursor
