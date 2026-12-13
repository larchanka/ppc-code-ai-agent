# Implementation Plan: CLI `-c` (`--continue`) and `-p` (`--print`)

## Overview
Add two CLI flags to `code-agent.pl` (via `src/` modules) and update project documentation:
1. `code -c` / `--continue`: Resumes the most recently updated session matching the current working directory (`cwd`); if no saved session exists for the current directory, starts a fresh session.
2. `code -p 'prompt text'` / `--print 'prompt text'`: Runs a single prompt through the agent loop non-interactively (suppressing banner/REPL/exit chrome), prints the LLM response, saves the session, and exits. Both flags can be combined (`code -c -p 'follow up'`).
3. Documentation & context updates across `README.md`, `README.txt`, `AGENTS.md`, and `context/`.

## Architecture Decisions
- **Extract CLI module (`src/cli.pl`)**: `src/main.pl` is currently 488 lines (hard limit: 500 lines per `scripts/check_line_limit.pl`). Move `parse_cli_args`, `init_startup_session`, and new prompt-mode/turn-execution helpers into `src/cli.pl`, register it in `build.pl` before `src/main.pl`, and update `t/build.t`'s module list.
- **Reuse `list_sessions({ cwd => $cwd, limit => 1 })`**: `src/session_store.pl` already stores `cwd` in both `<id>.json` and `index.json` (sorted by `updated_at` descending) and filters by `cwd` in `list_sessions()`. Matching `eval { cwd() }` aligns with `init_session()` in `src/session.pl`.
- **Fallback to new session on `-c` when none found**: If `list_sessions({ cwd => $cwd, limit => 1 })` returns empty (or the entry cannot be loaded), `init_startup_session` starts a new session via `get_current_session()`, returns `1`, and leaves `$opts->{_resumed}` unset/0 so `hook_session_start('startup')` runs and no resume summary is printed.
- **Mutually exclusive `--session` and `-c`/`--continue`**: Passing both returns a clear error to `STDERR` and exits `1` rather than silently picking one.
- **Shared turn execution (`execute_user_turn`)**: Both the interactive REPL and `-p` mode share the same helper for `hook_user_prompt_submit`, appending the user message, calling `run_request_loop($session)`, auto-titling, and calling `save_session($session)`.
- **Headless output & confirmations in `-p` mode**: Suppress `startup_status_*`, `show_banner()`, `format_session_resume_summary()`, and `"Goodbye.\n"` when `-p` is active. Keep `run_request_loop` output (ANSI colors and markdown are already auto-disabled when `!-t STDOUT`) and preserve `confirm_tool()` gating as required by `AGENTS.md`. Have `run_request_loop` return `1` on normal completion and `0` on error/interrupt so `-p` exits `0` or `1` accurately.

## Dependency Graph
```
build.pl + t/build.t (register src/cli.pl)
    │
    ├── Task 1: src/cli.pl foundation + parse_cli_args (-c/--continue, -p/--print)
    │       │
    │       ├── Task 2: -c / --continue in init_startup_session (cwd lookup + new-session fallback)
    │       │
    │       └── Task 3: -p / --print headless execution + shared execute_user_turn
    │
    ├── Task 4: Update docs (README.md, README.txt, AGENTS.md, context/modules.md)
    │
    └── Task 5: Build, full test suite, line-limit & Perl 5.8.6 checks, context graph refresh
```

## Task List

### Phase 1: Foundation & CLI Parsing
- [ ] Task 1: Extract `src/cli.pl` and extend `parse_cli_args` for `-c`/`--continue` and `-p`/`--print`

### Phase 2: Feature Implementation
- [ ] Task 2: Implement `-c` / `--continue` project-scoped session resume (with new-session fallback)
- [ ] Task 3: Implement `-p` / `--print` one-shot execution mode and shared turn helper

### Checkpoint: Core Features
- [ ] `perl build.pl` succeeds and `prove -I. t/session_cli.t t/build.t` passes

### Phase 3: Documentation & Verification
- [ ] Task 4: Update user and developer docs (`README.md`, `README.txt`, `AGENTS.md`, `context/modules.md`)
- [ ] Task 5: Run full verification suite (`prove -I.`, minimum version, line limits) and refresh `context/` graphs

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| `src/main.pl` exceeds 500-line limit | High (CI/test failure) | Extract CLI & prompt-mode functions into `src/cli.pl` |
| `t/build.t` fails on new module | Med (test failure) | Update hardcoded `@expected_modules` in `t/build.t` alongside `build.pl` |
| UTF-8 prompt corruption in `@ARGV` | Med (garbled prompt) | Decode `$opts{prompt}` with `Encode::decode('UTF-8', ..., FB_DEFAULT)` matching REPL input |
| `-p` mode hangs on `confirm_tool()` in non-TTY | Med (script hang) | `read_line_interactive` already returns `undef` on EOF; `CODE_AUTO_MODE=1` enables auto-approve |
