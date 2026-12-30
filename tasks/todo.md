# Task Checklist

## Task 1: Update `_query_cursor_pos` timeout and `EINTR` retry in `src/terminal_geometry.pl`

**Description:** Increase the CPR deadline in `_query_cursor_pos` from `0.35` s to `0.6` s and loop `$read_raw` on `POSIX::EINTR()` for `select()` (and `sysread()`) while enforcing the overall deadline, then regenerate `code-agent.pl`.

**Acceptance criteria:**
- [x] `_query_cursor_pos` sets `$deadline = _hires_time() + 0.6;`
- [x] `$read_raw` in `_query_cursor_pos` loops and retries when `select()` returns `< 0` (or `undef`) with `$! == POSIX::EINTR()`, recomputing `$remain` against `$deadline` each iteration
- [x] `$read_raw` returns `undef` once `$deadline` expires (and on non-`EINTR` errors or `nfound == 0`)
- [x] `perl build.pl` regenerates `code-agent.pl` cleanly and `perl build.pl --check` passes

**Verification:**
- [x] `perl build.pl && perl build.pl --check && perl -c code-agent.pl`
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`
- [x] `perl scripts/check_line_limit.pl`

**Dependencies:** None

**Files likely touched:**
- `src/terminal_geometry.pl`
- `code-agent.pl` (generated)

**Estimated scope:** XS (1 source file + generated artifact)

---

## Task 2: Add tests for delayed CPR and `EINTR` retry in `t/terminal_size_probe.t`

**Description:** Add subtests in `t/terminal_size_probe.t` verifying that `_query_cursor_pos` succeeds when a CPR reply arrives after ~380 ms (and `read_line_interactive` preserves `start_row`), and that `_query_cursor_pos` recovers when `select()` is interrupted by a signal (`EINTR`) before the CPR reply arrives.

**Acceptance criteria:**
- [x] Subtest confirms `_query_cursor_pos` returns `(row, col)` (not `undef`) when the CPR reply is delayed by ~380 ms
- [x] Subtest confirms `_query_cursor_pos` retries after `EINTR` in `select()` and returns `(row, col)` when the CPR reply subsequently arrives
- [x] `t/terminal_size_probe.t` remains under 500 lines
- [x] Full test suite passes with no regressions

**Verification:**
- [x] `prove -I. t/terminal_size_probe.t`
- [x] `prove -I. t/*.t`
- [x] `perl scripts/check_line_limit.pl`

**Dependencies:** Task 1

**Files likely touched:**
- `t/terminal_size_probe.t`

**Estimated scope:** S (1 test file)
