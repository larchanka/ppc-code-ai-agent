# Implementation Todo: Multiline Input, Long-Line Wrapping & Shift+Enter

## Phase 1: Foundation — Geometry, Wrapping, Vertical Navigation & CSI Key Decoding

- [x] **Task 1: Extend `src/terminal_geometry.pl` with multiline layout, vertical movement, resize flag, and CSI key decoding**
  - **Description:** Add the pure-Perl foundation helpers in `src/terminal_geometry.pl` needed for multiline editing, explicit soft-wrapping, vertical cursor movement, live terminal resize detection, and Shift+Enter / Kitty CSI-u / xterm modifyOtherKeys decoding.
  - **Acceptance criteria:**
    - `_walk_position($text, $cols)` handles embedded `"\n"` (incrementing `$row` and resetting `$used = 0`) while preserving exact existing behavior for single-line, soft-wrapped, ANSI-colored, and CJK double-width strings.
    - `_wrap_editor_text($text, $cols)` wraps decoded text with explicit `"\r\n"` at both `"\n"` and soft-wrap boundaries using the exact same cell walk as `_walk_position` (preserving ANSI sequences and leaving single-row text unchanged without `"\r\n"`).
    - `_move_cursor_vertical($prefix, $buf, $pos, $cols, $delta)` computes the target UTF-8 byte offset when moving Up (`-1`) or Down (`+1`) across explicit newlines and soft-wrapped rows, returning `undef` if already on the first (Up) or last (Down) visual row.
    - `$SIG{WINCH}` sets a `_term_resized` flag exposed via `_consume_term_resized()`.
    - `_decode_csi_key($params, $final)` decodes Kitty Shift/Alt/Ctrl+Enter (`13;2u`, `13;2:1u`, `13;2:2u`, `13;3u`, `13;5u`), ignores key-release (`:3`), decodes xterm modifyOtherKeys (`27;2;13~`, `27;3;13~`, `27;5;13~`), decodes Kitty plain Enter (`13u`), Ctrl+C (`99;5u`), Ctrl+D (`100;5u`), Esc (`27u`), Backspace (`127u`/`8u`), and Delete (`3~`), returning `'ignore'` for everything else.
    - `_enable_extended_keys()` / `_disable_extended_keys()` emit `\x1b[>4;1m\x1b[>1u` and `\x1b[<u\x1b[>4;0m` only when `-t STDIN && -t STDOUT && !_is_legacy_darwin()`.
  - **Verification:**
    - `perl build.pl`
    - `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`
    - `perl scripts/check_line_limit.pl`
  - **Dependencies:** None
  - **Files likely touched:** `src/terminal_geometry.pl`
  - **Estimated scope:** Small (1 file)

### Checkpoint: Foundation
- [x] `perl build.pl` succeeds cleanly
- [x] Perl 5.8.6 syntax check and 500-line limit check pass

---

## Phase 2: Core Editor — Multiline Rendering, Shift+Enter, Navigation & Resize Resilience

- [x] **Task 2: Upgrade `read_line_interactive` in `src/terminal.pl` for multiline input, reliable wrapping, and Shift+Enter**
  - **Description:** Wire the geometry and key-decoding helpers into `read_line_interactive` so long lines wrap visibly with explicit `\r\n`, Shift+Enter and Alt+Enter insert newlines without submitting, Up/Down arrows move across visual rows before history, terminal resizes redraw cleanly without exiting, and Enter/Ctrl+C move to the bottom row before printing `\r\n`.
  - **Acceptance criteria:**
    - `$redraw` renders `_wrap_editor_text($full_text, $term_cols)` and uses `$pos < length($buf)` for caret repositioning (`CUU` + `CHA`), never emitting SGR 7.
    - `$start_row` is adjusted for leading `\n` in `$prompt` (clamped to `$term_rows`), and lazy headroom scrolling computes `$to_bottom` from `$start_row + $cursor_display_row` so scrolling works even when cursor is above the bottom row.
    - `$read_one_byte` retries `sysread` on `POSIX::EINTR`, refreshes `($term_rows, $term_cols)` when `_consume_term_resized()` is true, and triggers a redraw instead of returning EOF.
    - Extended keyboard mode is enabled on TTY entry (`_enable_extended_keys()`) and always restored on exit (`_disable_extended_keys()`).
    - CSI parameter parsing consumes `[0-9;:]` and dispatches via `_decode_csi_key($params, $final)`; `\x1b\r` and `\x1b\n` also insert `"\n"`.
    - Up/Down arrows call `_move_cursor_vertical` first and fall back to `@HISTORY` only when returning `undef` (at top/bottom row).
    - Plain Enter (`\r`, `\n`, or Kitty `submit`) and Ctrl+C move cursor down `($rows_used - 1 - $cursor_display_row)` rows if `> 0` before printing `$COLOR_RESET` and `"\r\n"`.
    - Fast path is skipped when inserting `"\n"`, wrapping, or at bottom row.
  - **Verification:**
    - `perl build.pl`
    - `prove -I. t/line_editor_cursor.t t/terminal_size_probe.t`
    - `perl scripts/check_line_limit.pl`
  - **Dependencies:** Task 1
  - **Files likely touched:** `src/terminal.pl`
  - **Estimated scope:** Small (1 file)

### Checkpoint: Core Editor
- [x] `perl build.pl` succeeds cleanly
- [x] `t/terminal_size_probe.t` passes and `t/line_editor_cursor.t` passes (except Test 2 if updated in Task 3)

---

## Phase 3: Tests, Verification & Context Maintenance

- [x] **Task 3: Add `t/multiline_input.t` and update `t/line_editor_cursor.t` for post-Enter cursor-to-bottom behavior**
  - **Description:** Create a dedicated test suite covering unit behavior of `_walk_position`, `_wrap_editor_text`, `_move_cursor_vertical`, and `_decode_csi_key`, plus end-to-end `read_line_interactive` scenarios for long-line wrapping, Shift+Enter (Kitty & modifyOtherKeys), Alt+Enter, multiline editing/navigation, history recall, and cursor-to-bottom on Enter. Update `t/line_editor_cursor.t` Test 2 to expect `\x1b[1B` before `\r\n\z`.
  - **Acceptance criteria:**
    - `t/multiline_input.t` tests unit helpers (`_walk_position`, `_wrap_editor_text`, `_move_cursor_vertical`, `_decode_csi_key`) including ASCII, CJK double-width, ANSI escapes, and Kitty `:1`/`:2`/`:3` sub-parameters.
    - `t/multiline_input.t` tests end-to-end `read_line_interactive`: long line > `$term_cols` emits `\r\n` wrap and returns full string; Shift+Enter (`\x1b[13;2u`, `\x1b[27;2;13~`) and Alt+Enter (`\x1b\r`, `\x1b\n`) insert `\n` without submitting; plain Enter submits full multiline buffer; Backspace/Left/Right cross `\n`; Up/Down move across multiline/wrapped rows and fall back to history at row boundaries; Enter from upper row emits `CSI n B` before `\r\n`.
    - `t/line_editor_cursor.t` passes with all SGR-7, CHA, CUU, color, and REPL wiring guards intact.
  - **Verification:**
    - `prove -I. t/multiline_input.t t/line_editor_cursor.t t/terminal_size_probe.t`
    - `perl scripts/check_line_limit.pl`
  - **Dependencies:** Task 2
  - **Files likely touched:** `t/multiline_input.t`, `t/line_editor_cursor.t`
  - **Estimated scope:** Small (2 files)

- [x] **Task 4: Rebuild artifact, refresh context graph, and run full verification suite**
  - **Description:** Rebuild `code-agent.pl`, refresh the repository AST/dependency/symbol context files, and run all project verification gates.
  - **Acceptance criteria:**
    - `perl build.pl && perl build.pl --check && perl -c code-agent.pl` succeeds.
    - `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` passes.
    - `perl scripts/check_line_limit.pl` passes.
    - `prove -I. t/*.t` passes 100%.
    - Context scripts (`ast_scanner.py`, `dependency_graph.py`, `symbol_graph.py`, `verify_context.py`) pass cleanly.
  - **Verification:**
    - Full command suite above exits 0.
  - **Dependencies:** Task 3
  - **Files likely touched:** `code-agent.pl`, `context/signatures.md`, `.context_cache/*`
  - **Estimated scope:** Small

### Checkpoint: Complete
- [x] All tests pass (`prove -I. t/*.t`)
- [x] `perl build.pl --check`, Perl 5.8.6 check, and 500-line limit check pass
- [x] Ready for review
