# Implementation Plan: Multiline Input, Reliable Long-Line Wrapping, and Shift+Enter Support

## Overview
Upgrade the pure-Perl interactive line editor (`src/terminal_geometry.pl` and `src/terminal.pl`) so lines longer than the terminal width always wrap visibly onto subsequent lines without disappearing or corrupting cursor tracking, and so pressing **Shift+Enter** (as well as Alt/Option+Enter fallback on terminals that do not distinguish Shift+Enter) inserts a newline into a multiline buffer instead of submitting the message.

## Architecture Decisions
- **Unified Multiline & Soft-Wrap Layout (`src/terminal_geometry.pl`)**:
  - Extend `_walk_position($text, $cols)` to handle embedded `"\n"` characters (incrementing `$row` and resetting `$used = 0`) alongside soft-wrapping at `$cols` and East Asian double-width characters.
  - Add `_wrap_editor_text($text, $cols)` using the exact same character-width walk as `_walk_position`, emitting explicit `"\r\n"` at both explicit `"\n"` bytes and soft-wrap boundaries (while preserving ANSI escape sequences verbatim). This guarantees wrapped text is visible even in `-opost` raw mode and on terminals without auto-wrap, eliminates `-opost` staircase output for embedded newlines, and keeps rendered rows 100% aligned with `_walk_position`.
  - Add `_move_cursor_vertical($prefix, $buf, $pos, $cols, $delta)` to map Up (`-1`) / Down (`+1`) cursor movement across visual rows (both explicit newlines and soft-wrapped rows), preserving column position as closely as possible and returning `undef` at the top/bottom visual row so the editor falls back to history navigation seamlessly.
- **Extended Keyboard Protocol & CSI Decoding (`src/terminal_geometry.pl`, `src/terminal.pl`)**:
  - Add `_decode_csi_key($params, $final)` to decode Kitty keyboard protocol (`CSI u`, including `:1`/`:2` press/repeat sub-parameters and ignoring `:3` release), xterm `modifyOtherKeys` (`CSI 27;mod;13~`), and standard Delete (`CSI 3~`), returning semantic actions (`newline`, `submit`, `delete`, `ctrl_c`, `ctrl_d`, `esc`, `backspace`, `ignore`).
  - Update the CSI parameter reader in `read_line_interactive` to consume `[0-9;:]` so Kitty sub-parameters are never split.
  - Recognize `\x1b\r` and `\x1b\n` (Alt/Option+Enter / Esc+Enter) as `'newline'` for universal fallback on terminals where Shift+Enter sends plain `\r` (such as default macOS Terminal.app and Mac OS X 10.4 Tiger Terminal.app).
  - Add `_enable_extended_keys()` / `_disable_extended_keys()` emitting `\x1b[>4;1m\x1b[>1u` on entry and `\x1b[<u\x1b[>4;0m` on exit, strictly gated on `-t STDIN && -t STDOUT && !_is_legacy_darwin()` so piped tests and legacy Tiger/Leopard Terminal.app are completely unaffected.
- **Terminal Geometry & Redraw Reliability (`src/terminal.pl`, `src/terminal_geometry.pl`)**:
  - Adjust `$start_row` after `_resolve_terminal_geometry` by the number of leading `\n` characters in `$prompt` (clamped to `$term_rows`) so bottom-of-screen headroom calculations match the actual prompt row.
  - Fix lazy bottom-of-screen headroom scrolling to account for the distance from the current cursor row to `$term_rows` (`$to_bottom = $term_rows - ($start_row + $cursor_display_row)`), ensuring the screen actually scrolls `$overflow` lines even when the cursor is above the bottom row.
  - Handle `SIGWINCH` inside `read_line_interactive`: retry `sysread` on `POSIX::EINTR` instead of treating resize as EOF, refresh `($term_rows, $term_cols)`, and trigger a redraw.
  - Use `$pos < length($buf)` (instead of `$cursor_width < $full_width`) in `$redraw` to decide whether caret repositioning (`CUU` + `CHA`) is needed.
  - Move the cursor down to the last visual row (`$rows_used - 1 - $cursor_display_row`) before emitting `$COLOR_RESET` and `"\r\n"` on Enter and Ctrl+C so subsequent output never overwrites lower lines of multiline input.
- **Perl 5.8.6 & 500-Line Constraints**:
  - Place layout, vertical movement, resize tracking, and CSI key decoding helpers in `src/terminal_geometry.pl` (~420 lines) so both `src/terminal_geometry.pl` and `src/terminal.pl` (~470 lines) remain well under the 500-line limit without needing to alter `build.pl` or `t/build.t`.
  - Keep all code 100% pure Perl 5.8.6 with zero external dependencies and preserve raw-byte STDIN handling.

## Task List

### Phase 1: Foundation — Geometry, Wrapping, Vertical Navigation & CSI Key Decoding
- [x] Task 1: Extend `src/terminal_geometry.pl` with multiline `_walk_position`, `_wrap_editor_text`, `_move_cursor_vertical`, `_consume_term_resized`, `_decode_csi_key`, and extended-key TTY helpers

### Checkpoint: Foundation
- [x] `perl build.pl` succeeds cleanly
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` passes
- [x] `perl scripts/check_line_limit.pl` passes

### Phase 2: Core Editor — Multiline Rendering, Shift+Enter, Navigation & Resize Resilience
- [x] Task 2: Update `read_line_interactive` in `src/terminal.pl` for multiline rendering (`_wrap_editor_text`), `$start_row`/headroom fixes, `SIGWINCH`/`EINTR` handling, Shift+Enter / Alt+Enter newline insertion, vertical Up/Down navigation, and cursor-to-bottom on submit/cancel

### Checkpoint: Core Editor
- [x] `perl build.pl` succeeds cleanly
- [x] Existing terminal tests pass (`prove -I. t/line_editor_cursor.t t/terminal_size_probe.t`)

### Phase 3: Tests, Verification & Context Maintenance
- [x] Task 3: Add comprehensive unit and end-to-end tests in `t/multiline_input.t` and update `t/line_editor_cursor.t` Test 2 for post-Enter cursor-to-bottom movement
- [x] Task 4: Rebuild `code-agent.pl`, refresh `context/` symbol graph/signatures, and run full verification suite

### Checkpoint: Complete
- [x] All tests pass (`prove -I. t/*.t`)
- [x] `perl build.pl --check`, `perl scripts/check_line_limit.pl`, and `perl scripts/check_minimum_version.pl` pass
- [x] Ready for review

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Sending `\x1b[>4;1m` (modifyOtherKeys) on Mac OS X 10.4 Tiger Terminal.app could be misparsed as SGR `4;1m` (bold + underline) | High | Gate `_enable_extended_keys()` / `_disable_extended_keys()` on `-t STDIN && -t STDOUT && !_is_legacy_darwin()`. Tiger users still have Alt/Option+Enter (`\x1b\r`) fallback. |
| Existing `t/line_editor_cursor.t` Test 2 asserts `\x1b[1A\x1b[19G\r\n\z` without cursor-down before `\r\n` on Enter | Medium | Update Test 2 to assert the expected `\x1b[1B` cursor-to-bottom move before `\r\n\z` while preserving all SGR-7, CHA, and CUU assertions. |
| `src/terminal.pl` (421 lines) exceeds 500-line limit | Medium | Place pure helpers (`_wrap_editor_text`, `_move_cursor_vertical`, `_decode_csi_key`, extended-key helpers) in `src/terminal_geometry.pl` and verify with `perl scripts/check_line_limit.pl` after each phase. |
| Kitty keyboard protocol flag 1 encodes Ctrl+C / Ctrl+D / Esc as CSI-u sequences | High | Explicitly decode `\x1b[99;5u` (Ctrl+C), `\x1b[100;5u` (Ctrl+D), `\x1b[27u` (Esc), `\x1b[13u` (Enter), and `\x1b[127u`/`\x1b[8u` (Backspace) in `_decode_csi_key` and wire them in `read_line_interactive`. |
| Plain `\n` (`0x0a`) in piped input / `t/terminal_size_probe.t` must still submit | High | Keep raw `0x0d` and `0x0a` as Submit; only Shift+Enter (`\x1b[13;2u`, `\x1b[27;2;13~`), Alt/Ctrl+Enter (`\x1b[13;3u`, `\x1b[13;5u`, `\x1b[27;3;13~`, `\x1b[27;5;13~`), and `\x1b\r` / `\x1b\n` insert a newline. |
