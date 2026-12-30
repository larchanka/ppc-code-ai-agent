# Implementation Plan: Bump `_query_cursor_pos` Timeout and Retry `EINTR` in `select()`

## Overview
`_query_cursor_pos` in [src/terminal_geometry.pl](file:///Users/mikhaillarchanka/Projects/ppc-claude-agent/src/terminal_geometry.pl#L149-L186) currently uses a 0.35 s (`350 ms`) deadline for CPR (`ESC[6n` -> `ESC[row;colR`) replies and treats any `select()` failure (including `EINTR`) as an immediate timeout/abort, returning `(undef, undef)`. When iTerm2 is 350–400 ms behind (or when a signal such as `SIGWINCH`/`SIGCHLD` interrupts `select()`), `start_row` falls back to `undef`, disabling bottom-row lazy headroom tracking in `read_line_interactive`.

We will bump the `_query_cursor_pos` deadline from `0.35` s to `0.60` s (`600 ms`) and wrap the `select()` (and `sysread()`) wait in `$read_raw` in a loop that retries on `POSIX::EINTR()` while respecting the overall deadline.

## Architecture Decisions
- **Timeout bump (`0.35` -> `0.60` s):** Setting `$deadline = _hires_time() + 0.6;` gives 200 ms of headroom above the 350–400 ms iTerm2 lag window while remaining short enough (< 1 s) that non-CPR environments still fail fast.
- **Deadline-bounded `EINTR` retry loop in `$read_raw`:** Replace the single `select()` + `sysread()` call in `$read_raw` ([src/terminal_geometry.pl](file:///Users/mikhaillarchanka/Projects/ppc-claude-agent/src/terminal_geometry.pl#L155-L165)) with a `while (1)` loop that:
  1. Recomputes `$remain` against `$deadline` on every iteration (returning `undef` if `$_has_time_hires && $remain <= 0`).
  2. Checks `defined $fd` for `fileno(STDIN)` before calling `vec()`/`select()`.
  3. Retries (`next`) when `select()` returns `!defined $nfound || $nfound < 0` with `$! == POSIX::EINTR()`, and returns `undef` on any other error or timeout (`$nfound == 0`).
  4. Retries (`next`) if `sysread(STDIN, $ch, 1)` fails with `$! == POSIX::EINTR()`, returning `undef` on EOF or other errors.
  This matches the existing `POSIX::EINTR()` retry pattern in [src/terminal.pl](file:///Users/mikhaillarchanka/Projects/ppc-claude-agent/src/terminal.pl#L95-L115) and keeps Perl 5.8.6 compatibility (no new dependencies or syntax).
- **No changes to `_query_cursor_row` or `_probe_terminal_size`:** Both delegate directly to `_query_cursor_pos`, so both benefit automatically.
- **Tests in `t/terminal_size_probe.t`:** [t/terminal_size_probe.t](file:///Users/mikhaillarchanka/Projects/ppc-claude-agent/t/terminal_size_probe.t) is 330 lines (well below the 500-line limit) and already tests `_query_cursor_row` and `read_line_interactive`. Adding subtests there for delayed CPR (~380 ms) and `EINTR` retry keeps related terminal geometry tests together.

## Task List

### Phase 1: Core Fix & Build
- [ ] Task 1: Bump `_query_cursor_pos` timeout to `0.6` s and retry `POSIX::EINTR()` in `select()` / `sysread()` in `src/terminal_geometry.pl`, then rebuild `code-agent.pl`.

### Phase 2: Tests & Verification
- [ ] Task 2: Add unit tests in `t/terminal_size_probe.t` covering delayed CPR response (~380 ms) and `EINTR` interruption during `select()`, and run full verification suite.

### Checkpoint: Complete
- [ ] `perl build.pl --check` and `perl -c code-agent.pl` pass
- [ ] Perl 5.8.6 syntax check and 500-line file limit pass
- [ ] Full test suite `prove -I. t/*.t` passes

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Non-HiRes fallback (`$_has_time_hires == 0`) spins if `EINTR` repeats within the same integer second | Low | Recompute `$remain` and bound retries when `Time::HiRes` is absent (e.g., check `_hires_time() > $deadline` or cap consecutive `EINTR` retries) |
| Signal delivery in `EINTR` test on macOS/Linux may use `SA_RESTART` by default | Low | Use `POSIX::sigaction` with `flags => 0` in the test when sending a signal to interrupt `select()` on a pipe |
| Non-CPR terminals wait 0.60 s instead of 0.35 s once per prompt | Low | +250 ms only occurs in broken/non-CPR terminals; normal terminals reply immediately |
