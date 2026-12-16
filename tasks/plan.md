# Implementation Plan: Remove false "selection" highlight on cursor-right in the line editor

## Overview
When the user presses → (Right Arrow) in the `User>` prompt, everything to the right of
the caret is rendered in reverse video (ANSI SGR 7, `\x1b[7m`). Because SGR 7 is also the
selection indicator used by the `/models` and `/sessions` menus, the tail of the input
line looks "selected" even though the editor has no selection concept. The fix removes
the reverse-video tail from the line editor's redraw path so that text renders in the
normal input color and the caret is indicated solely by the (already visible) hardware
cursor, which the editor already repositions precisely after each redraw.

## Root Cause Analysis

### Code path
1. `src/main.pl:321` — REPL calls `read_line_interactive("\n${COLOR_MODEL}> ${COLOR_RESET}", 1, $COLOR_USER)`.
2. `src/terminal.pl:277-282` — `ESC [ C` (→) advances `$pos` by one UTF-8 character and calls `$redraw->()`.
3. `src/terminal.pl:66-155` — `$redraw` closure:
   - Computes `$cursor_width` (prompt + bytes before `$pos`) and `$full_width`.
   - **Lines 121-130**: `if ($cursor_width < $full_width)` → prints
     `"\r\x1b[0J" . $color . $redraw_prompt . $before . "\x1b[7m" . $after . "\x1b[0m" . $color`.
   - Lines 138-150: repositions the real cursor with `CUU` + `CHA` (`\x1b[<n>G`).

### Why it looks like a selection
- `\x1b[7m` is reverse video — the same attribute the menus use for their selection bar:
  `src/models_menu.pl:132` (`"\x1b[1;7m"`), `src/sessions_menu.pl:178` (`"\x1b[1;7m"`).
- The editor state is only `$buf` + `$pos` (`src/terminal.pl:46-47`); there is no mark/anchor,
  so nothing is actually selected. The highlight is a deliberate caret-visibility aid
  (comment at `src/terminal.pl:121-123`) that misreads as selection.
- The fast path (`src/terminal.pl:346-366`) is disabled whenever `$pos != length($buf)`,
  so every keystroke after a → does a full redraw and re-emits the reverse tail, reinforcing
  the "I selected something" impression.

### What is NOT the cause (ruled out)
- No stale SGR: the span is closed with `\x1b[0m` and `$color` is re-applied.
- No cursor save/restore issue: `CUU`/`CHA` at lines 138-150 place the hardware caret correctly.
- No byte-offset/UTF-8 mismatch: `$before`/`$after` are split on the character boundary `$pos`
  and decoded before printing; `_walk_position` / `_display_width_chars` strip CSI
  sequences (`src/terminal_geometry.pl:66, 284`), so layout math is unaffected.

## Architecture Decisions
- **Caret indicator = hardware cursor only.** The editor already calls `cursor_show()` on
  entry (`src/terminal.pl:16`) and commit `7b32fe58` ("Hide cursor while model works and show
  only for user input") guarantees the caret is visible during input. A second, attribute-based
  indicator is redundant and conflicts with the app-wide "reverse video = selection" convention.
- **SGR 7 reserved for menus.** Reverse video remains used exclusively by `models_menu.pl` and
  `sessions_menu.pl` selection rows. The line editor will never emit `\x1b[7m`.
- **Single render branch.** Collapse the two `print` branches in `$redraw` into one, keeping
  the existing CUU/CHA cursor repositioning unchanged. This also removes the `$color` reset /
  re-apply churn mid-line.
- **Keep debug logging.** `_debug_log` lines remain (minus the "reverse-video tail" wording)
  so `CODE_DEBUG_INPUT` diagnostics still show the exact escape sequence sent.

## Task List

### Phase 1: Regression test first (red)
- [ ] Task 1: Add `t/line_editor_cursor.t` asserting → produces no `\x1b[7m` and positions the caret via `\x1b[<col>G`

### Checkpoint: Test fails for the right reason
- [ ] New test fails on current code with a clear "found \x1b[7m" / wrong CHA column diagnostic

### Phase 2: Fix (green)
- [ ] Task 2: Remove the reverse-video tail branch in `$redraw` (`src/terminal.pl:121-134`) and always render `$full_text` in `$color`
- [ ] Task 3: Rebuild artifact (`perl build.pl`) and confirm Task 1 test passes

### Checkpoint: Fix verified
- [ ] `prove -I. t/line_editor_cursor.t t/terminal_size_probe.t` pass
- [ ] `perl build.pl --check` is in sync; `perl -c code-agent.pl` clean
- [ ] Manual: type `hello`, press ← twice, confirm no highlight; press → twice, confirm no highlight; Backspace/Delete at mid-line still correct

### Phase 3: Guards, docs, context
- [ ] Task 4: Add a source-level guard test: `src/terminal.pl` must not contain `\x1b[7m` / `\x1b[1;7m` (prevents reintroduction)
- [ ] Task 5: Update `context/modules.md` line-editor description and `README.md` keyboard table row for Left/Right Arrow (document hardware-cursor-only indication)
- [ ] Task 6: Refresh symbol graph / verify context (AGENTS.md §4) and run the full suite + line-limit + minimum-version checks

### Checkpoint: Complete
- [ ] `prove -I. t/*.t`, `perl scripts/check_line_limit.pl`, `perl scripts/check_minimum_version.pl --perl 5.008006 ...` all pass
- [ ] No file in `src/*.pl`, `t/*.t` exceeds 500 lines

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Caret becomes hard to see on vintage LCD/CRT (original motivation for SGR 7) | Med | Hardware cursor is explicitly shown during input (`cursor_show()` at `src/terminal.pl:16`); Terminal.app's block cursor is prominent. If still needed, prefer a future opt-in env flag (`CODE_CARET_HIGHLIGHT`) — out of scope for this fix. |
| Multiline input (wrapped prompt) cursor repositioning regresses | Low | CUU/CHA logic at lines 138-150 is untouched; Task 1 includes a wrapped-line case asserting the CHA column. |
| `$color` reset changes appearance when `$COLOR_USER` is set | Low | Single `print "\r\x1b[0J", $color, $full_text` keeps the whole line in `$color`, matching the cursor-at-end branch that already exists. |
| `t/terminal_size_probe.t` already ~300 lines; new test must stay under 500 | Low | New assertions live in a dedicated `t/line_editor_cursor.t` reusing the same fake-`stty` harness pattern, not appended. |

## Open Questions
- Should an opt-in caret highlight (e.g. underline `SGR 4` or reverse) be offered via env var for CRT users? Default recommendation: ship without it; add only if a user requests it.
- Should the `Left/Right Arrow` README row mention that there is no text selection in the editor? (Cosmetic; recommended yes.)
