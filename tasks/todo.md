# Implementation Checklist: CLI `-c` (`--continue`) and `-p` (`--print`)

## Task 1: Extract `src/cli.pl` and extend `parse_cli_args`
**Description:** Create `src/cli.pl` by moving `parse_cli_args` and `init_startup_session` out of `src/main.pl`, register `src/cli.pl` in `build.pl` (before `src/main.pl`) and `t/build.t`, and extend `parse_cli_args` to support `-c`, `--continue`, `-p <text>`, `-p=<text>`, `--print <text>`, and `--print=<text>`.

**Acceptance criteria:**
- [x] `parse_cli_args(['-c'])` and `parse_cli_args(['--continue'])` return `{ continue => 1 }`
- [x] `parse_cli_args(['-p', 'hello'])`, `parse_cli_args(['-p=hello'])`, `parse_cli_args(['--print', 'hello'])`, and `parse_cli_args(['--print=hello'])` return `{ prompt => 'hello' }`
- [x] `-p` / `--print` at end of args without a value yields `{ prompt => '' }`
- [x] Combined flags (e.g. `['-c', '-p', 'follow up']`) parse both `continue => 1` and `prompt => 'follow up'`
- [x] `src/main.pl` and `src/cli.pl` remain under 500 lines each

**Verification:**
- [x] Unit tests in `t/session_cli.t` pass for all `parse_cli_args` cases
- [x] `perl build.pl && perl build.pl --check` succeeds
- [x] `prove -I. t/build.t t/file_line_limit.t` passes

**Dependencies:** None

**Files likely touched:**
- `src/cli.pl` (new)
- `src/main.pl`
- `build.pl`
- `t/build.t`
- `t/session_cli.t`

**Estimated scope:** Medium (5 files)

---

## Task 2: Implement `-c` / `--continue` in `init_startup_session`
**Description:** Update `init_startup_session` in `src/cli.pl` to handle `$opts->{continue}` by querying `list_sessions({ cwd => $cwd, limit => 1 })` using `eval { cwd() }`. If a matching session exists and loads cleanly, set `$CURRENT_SESSION`, initialize stats, and mark `$opts->{_resumed} = 1`. If no session exists for the current directory (or it cannot be loaded), start a new session via `get_current_session()` with `$opts->{_resumed} = 0` and return `1`. Reject conflicting `--session` + `-c`/`--continue` flags with an explicit `STDERR` error and return `0`.

**Acceptance criteria:**
- [x] `code -c` resumes the most recently updated session whose `cwd` matches the current working directory
- [x] Sessions from other directories are ignored when selecting the session to resume
- [x] If no session exists for the current directory, `init_startup_session` starts a new session, sets `$opts->{_resumed} = 0`, and returns `1`
- [x] If both `--session` and `-c`/`--continue` are provided, `init_startup_session` prints an error to `$err_fh` and returns `0`
- [x] Interactive startup uses `$opts->{_resumed}` so resume summary and `hook_session_start('resume')` only run when an existing session was actually resumed (`'startup'` when a new session was started)

**Verification:**
- [x] Unit tests in `t/session_cli.t` cover `cwd` matching, ignoring other `cwd`s, starting a new session when project has no history, and `--session` + `-c` conflict
- [x] `prove -I. t/session_cli.t` passes

**Dependencies:** Task 1

**Files likely touched:**
- `src/cli.pl`
- `src/main.pl`
- `t/session_cli.t`

**Estimated scope:** Small (3 files)

---

## Task 3: Implement `-p` / `--print` one-shot execution mode
**Description:** Extract a shared `execute_user_turn($session, $input)` helper (running `hook_user_prompt_submit`, appending the user message, calling `run_request_loop`, auto-titling, and `save_session`), update `run_request_loop` to return `1` on normal completion and `0` on error/interrupt, and add `run_prompt_mode($prompt)` in `src/cli.pl`. When `exists $cli_opts->{prompt}`, `init_application` suppresses `startup_status_*`, `show_banner()`, and `format_session_resume_summary()`, and `main.pl` runs `run_prompt_mode`, calls `hook_session_end('exit')`, and exits `0` (or `1` on empty prompt, blocked hook, API error, or interrupt) without entering the REPL or printing `"Goodbye.\n"`.

**Acceptance criteria:**
- [x] `code -p 'prompt text'` executes the prompt, prints the LLM response, saves the session, and exits `0` without banner, REPL `> `, or `Goodbye.`
- [x] `code -p` with empty/missing prompt prints an error to `STDERR` and exits `1`
- [x] `code -c -p 'follow up'` resumes the last session for the current project (or starts a new one if none exists) and executes the follow-up prompt in one-shot mode
- [x] `hook_user_prompt_submit` blocking or `run_request_loop` error/interrupt results in exit code `1`
- [x] Interactive REPL mode continues to behave identically to before

**Verification:**
- [x] End-to-end / unit tests in `t/session_cli.t` (using `t/mock_curl.pl`) verify `-p` output, exit codes, session persistence, and `-c -p` combination
- [x] `prove -I. t/session_cli.t t/session_persistence.t t/hooks_session.t` pass

**Dependencies:** Task 1, Task 2

**Files likely touched:**
- `src/cli.pl`
- `src/main.pl`
- `t/session_cli.t`

**Estimated scope:** Small (3 files)

---

## Checkpoint: After Tasks 1-3
- [ ] `perl build.pl && perl build.pl --check` passes
- [ ] `prove -I. t/session_cli.t t/build.t` passes
- [ ] `code-agent.pl -c` and `code-agent.pl -p '...'` work cleanly

---

## Task 4: Update documentation (`README.md`, `README.txt`, `AGENTS.md`, `context/modules.md`)
**Description:** Document the new CLI flags (`-c` / `--continue`, `-p` / `--print`, and combined `-c -p` usage, including the fallback to a new session when no project session exists and `CODE_AUTO_MODE=1` note for headless tool runs) across `README.md`, `README.txt`, `AGENTS.md`, and `context/modules.md` (adding `src/cli.pl` to the module catalog and manifest list).

**Acceptance criteria:**
- [x] `README.md` documents CLI flags (`--session`, `-c`/`--continue`, `-p`/`--print`) with usage examples
- [x] `README.txt` updates its CLI usage section with `-c` / `--continue` and `-p` / `--print`
- [x] `AGENTS.md` updates its execution command line (`perl code-agent.pl ...`)
- [x] `context/modules.md` documents `src/cli.pl` functions and assembly manifest order

**Verification:**
- [x] `grep -n "\-\-continue\|\-\-print\|src/cli\.pl" README.md README.txt AGENTS.md context/modules.md` shows all updated sections
- [x] `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .` passes after Task 5

**Dependencies:** Task 3

**Files likely touched:**
- `README.md`
- `README.txt`
- `AGENTS.md`
- `context/modules.md`

**Estimated scope:** Small (4 files)

---

## Task 5: Full Verification & Context Graph Refresh
**Description:** Run the full test suite, Perl 5.8.6 minimum-version check, 500-line file limit check, and regenerate `code-agent.pl` and `context/` symbol/dependency artifacts.

**Acceptance criteria:**
- [x] `perl build.pl --check` and `perl -c code-agent.pl` pass
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` passes
- [x] `perl scripts/check_line_limit.pl` passes
- [x] `prove -I. t/*.t` passes with zero failures
- [x] `context/signatures.md` and `.context_cache/` pass `verify_context.py`

**Verification:**
- [x] All commands above exit `0`

**Dependencies:** Task 4

**Files likely touched:**
- `code-agent.pl`
- `context/signatures.md`
- `.context_cache/*`

**Estimated scope:** Small (generated files)
