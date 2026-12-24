# Implementation Plan: Uniform Color for the User Prompt Line

## Overview
Make the interactive REPL user prompt — the `>` prefix and the typed text — render in a single
color: magenta (`$COLOR_MODEL`, `\x1b[35m`), the color currently used for the `>` prefix. Today
`src/main.pl:362` passes a *pre-colored* prompt string (`"\n${COLOR_MODEL}> ${COLOR_RESET}"`) plus
`$COLOR_USER` (gray, `\x1b[90m`) as the input color; the prompt's embedded `ESC[0m` resets SGR
right after `> `, so typed text renders in the terminal default color while `>` is magenta.
The fix is a one-line call-site change: pass a plain prompt and use `$COLOR_MODEL` as the editor's
input-color argument, letting `read_line_interactive()` color the entire line (prefix + text).

## Current Behavior (verified empirically)
Probe of the live byte stream (fake `stty` harness, same pattern as `t/line_editor_cursor.t`):

```
CURRENT   (main.pl:362): ESC[90m ESC[35m "> " ESC[0m "hi" \r\n
PROPOSED  (this change): ESC[35m "> hi" \r\n   (reset printed by editor on Enter)
```

Key facts established during exploration:

- **Rendering site**: `src/main.pl:362` —
  `read_line_interactive("\n${COLOR_MODEL}> ${COLOR_RESET}", 1, $COLOR_USER)`
  (the only interactive user-prompt call; other `read_line_interactive('', 0)` call sites in
  `providers.pl`, `mcp_exec.pl`, `tools.pl` are confirmations/API-key entries, not the user prompt).
- **Color constants**: `src/header.pl:236-237` — `$COLOR_USER = "\x1b[90m"` (gray),
  `$COLOR_MODEL = "\x1b[35m"` (magenta). Both are blanked when `!-t STDOUT || NO_COLOR`
  (`src/header.pl:244-255`).
- **Editor already supports full-line coloring**: `read_line_interactive($prompt, $use_history, $color)`
  in `src/terminal.pl:11`:
  - Initial print (`src/terminal.pl:146-153`): leading `\n` then `$color` then the prompt remainder.
  - Every redraw (`src/terminal.pl:126`): `print "\r\x1b[0J", $color, $full_text` — prompt + buffer.
  - Fast-path append (`src/terminal.pl:330`) inherits the active SGR, so appended chars stay colored.
  - Reset on all exit paths — Enter (`terminal.pl:180`), Ctrl-C (`terminal.pl:188`), EOF
    (`terminal.pl:196`, and final `terminal.pl:352`) — so nothing after the prompt leaks magenta.
- **Width/cursor math is escape-safe**: `_walk_position` and `_display_width_chars`
  (`src/terminal_geometry.pl:64,280`) strip `ESC[...letter` sequences, so a plain prompt (fewer
  embedded escapes than today) cannot change wrapping or caret placement.
- **No test pins the prompt wiring**: no test asserts `main.pl:362`'s string. `t/line_editor_cursor.t`
  subtest 4 ("redraw renders the line prefixed by the input $color escape") pins the *editor
  mechanism* with its own `"\nUser> "` prompt and `\x1b[90m` color — unaffected by this change.
  `t/banner.t:150-155` pins `$COLOR_GRAY`'s definition in `src/header.pl` (untouched).
  `t/screenshots_svg.t` checks hand-made marketing SVGs, not runtime output.

## Architecture Decisions
- **Change the call site, not the editor**: `read_line_interactive()`'s `$color` argument is the
  designed mechanism for whole-line coloring (and is regression-pinned by
  `t/line_editor_cursor.t` subtest 4). Passing `$COLOR_MODEL` as the color and a plain `"\n> "`
  prompt reuses that mechanism with zero new code paths — the minimal, first-principles-correct
  wiring.
- **Remove the embedded SGR escapes from the prompt string**: keeping `ESC[35m...ESC[0m` inside
  the prompt would defeat the goal (the embedded reset cancels the input color after `>` — exactly
  today's bug). A plain prompt also keeps `_walk_position` input simpler.
- **Other color constants are unchanged**: `$COLOR_USER` (gray) lost its last runtime caller with
  this rewiring, so it was removed from `src/header.pl` during PR review (the retired gray input
  color is still regression-guarded by its `\x1b[90m` literal in `t/line_editor_cursor.t`).
  `$COLOR_MODEL` keeps its value, so banner/model-switch rendering is untouched.
- **Preserve the reset-on-exit contract**: the editor already emits `$COLOR_RESET` whenever a color
  is active on every exit path; switching gray → magenta changes no reset behavior.
- **NO_COLOR / non-TTY safety**: with colors blanked, the call degrades to
  `read_line_interactive("\n> ", 1, '')` → plain prompt, no escapes — identical to today's
  non-color output.

## Task List

### Phase 1: The Change
- [x] Task 1: Rewire the REPL prompt call in `src/main.pl` to color the whole line magenta

### Checkpoint: The Change
- [x] `perl build.pl` succeeds; `perl -c code-agent.pl` passes
- [ ] Manual smoke: prompt line renders `> ` and typed text uniformly magenta; output after
      submission is uncolored
### Phase 2: Regression Coverage
- [ ] Task 2: Pin the new wiring in `t/line_editor_cursor.t`

### Checkpoint: Regression Coverage
- [ ] `prove -I. t/line_editor_cursor.t` passes; full suite green

### Phase 3: Build, Verify, Context Refresh
- [ ] Task 3: Full verification sweep and context-graph refresh

### Checkpoint: Complete
- [ ] All acceptance criteria met; ready for review

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Color leaks past the prompt into assistant output | Med | Editor prints `$COLOR_RESET` on Enter/Ctrl-C/EOF/final-exit (verified at `src/terminal.pl:180,188,196,352`); probe shows `\x1b[0m` before `\r\n` |
| Line-wrap/caret math changes due to prompt contents | Low | `_walk_position`/`_display_width_chars` strip ANSI escapes; new prompt has *fewer* escapes than the old one |
| `src/main.pl` exceeds 500 lines | Low | File is 493/500; the change replaces one line with one line (no growth) |
| Hidden test pins the old prompt string | Low | Exhaustive grep found no test asserting `main.pl:362`'s composition; `line_editor_cursor.t` uses its own prompt |
| Non-TTY / `NO_COLOR` regression | Low | Constants blank to `''`; call degrades to plain prompt — same bytes as before |
| Magenta typing is lower-contrast than default text on light terminals | Low | `$COLOR_MODEL` is already the profile-adaptive "theme-safe" constant used for the `>`; user explicitly requested this color for the whole line |

## Open Questions
- None blocking. (Optional, out-of-scope nit: the `$COLOR_MODEL` comment in `src/header.pl:237`
  says "Bold" but the value is magenta `35m`; fixing the stale comment is cosmetic and not
  required by this change.)

## Out of Scope
- `read_line_or_cancel("> ")` call sites (`src/main.pl:15,35,45`) — API-key entry prompts, not the
  user chat prompt.
- `format_session_resume_summary` in `src/ui_session.pl` ("User:" label, bold) — session summary,
  not the input line.
- `assets/screenshots/*.svg` — hand-authored marketing assets, not runtime output.
