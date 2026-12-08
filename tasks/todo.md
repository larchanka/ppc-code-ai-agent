# Implementation Todo: Perl Lifecycle Hooks (Issue #56)

Conventions for every task: TDD (test first), Perl 5.8.6 syntax only, then `perl build.pl && perl build.pl --check && perl -c code-agent.pl && prove -I. t/*.t` and `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`.

## Phase 1: Foundation
- [x] **Task 1 (M): Hook runner module.** Create `src/hooks.pl` (`get_hooks_dir`, `hook_script_path`, `hook_path_is_safe`, `_hook_build_payload`, `_hook_run_process`, `_hook_parse_result`, `run_hook`, `hook_warn`); add `src/hooks.pl` to `build.pl` `@MODULES` between `sessions_menu.pl` and `tools.pl`; add globals (`$HOOK_SESSION_CONTEXT`) to `src/header.pl`; update `t/build.t` (17 modules); new `t/hooks.t`.
  - AC: missing file -> `skipped`, no fork. Unsafe file (symlink, wrong owner, group/world-writable, unsafe dir) -> `skipped` + warning. Exit 0 / exit 2 / other exit / timeout (process group killed) / invalid JSON / oversized output / fork failure all map to the specified status; every error status carries a warning (fail-open). Payload on stdin is valid JSON with expected keys; env vars `CODE_AGENT_*` set; `CODE_AGENT_IN_HOOK` recursion guard disables hooks. `CODE_HOOKS=0`, `CODE_HOOKS_DIR`, `CODE_HOOK_TIMEOUT` honored. Tier enforcement: disallowed keys ignored with warning per the capability table.
  - Verify: `prove -I. t/hooks.t t/build.t`; `perl build.pl --check`; 5.8.6 syntax check.
  - Deps: none. Files: `src/hooks.pl`, `build.pl`, `src/header.pl`, `t/hooks.t`, `t/build.t`.
- [ ] **Checkpoint - Foundation**: full `prove -I. t/*.t` green; build in sync; min-version check clean; runner reviewed for temp-file cleanup and zombie processes.

## Phase 2: Vertical slices
- [x] **Task 2 (S): pre-tool-use end-to-end.** In `run_tool`: call `hook_pre_tool_use` after `_arg_parse_error` check and before handler/MCP dispatch; block returns `Blocked by pre-tool-use hook: <reason>` (handler never runs, no confirm prompt); `updatedInput` replaces input (non-object ignored + warning). `agent_type` set from `$CURRENT_SUBAGENT_TYPE`.
  - AC: blocked `run_shell`/`write_file` has no side effect; rewritten input observably used; hook error -> tool still runs + warning; works for main loop path, `_execute_subagent_tool_call` path, and `mcp__*` names; no hook file -> behavior and existing tool tests unchanged.
  - Verify: new `t/hooks_tools.t`; `prove -I. t/tool_*.t t/subagents.t`.
  - Deps: 1. Files: `src/tools.pl`, `t/hooks_tools.t`.
- [x] **Task 3 (S): post-tool-use.** After handler returns: `hook_post_tool_use` with `tool_result`; apply `updatedResult`, `additionalContext` (appended, sanitized, capped); exit 2/`decision:block` becomes feedback appended to result. Not fired when pre blocked.
  - AC: result rewritten/annotated; error -> original result + warning; fencing (`format_tool_result`) still wraps final text; sub-agent calls fire it.
  - Verify: extend `t/hooks_tools.t`. Deps: 2. Files: `src/tools.pl`, `t/hooks_tools.t`.
- [ ] **Checkpoint - Tool hooks**: `prove -I. t/*.t`; manual check with a real `~/.code-agent/hooks/pre-tool-use.pl` blocking `run_shell` containing `rm -rf` in an interactive session (auto and manual mode).
- [x] **Task 4 (S): user-prompt-submit.** Add `hook_user_prompt_submit($text)` returning `(allow, text_or_reason)`; thin call in `src/main.pl` REPL after slash-command handling and before the message push; block prints reason and `next`s (no API call, nothing saved to messages); `additionalContext` appended inside `<hook_context>` tags.
  - AC: slash commands never fire it; blocked prompt not sent; context reaches `$session->{messages}`; error -> prompt sent unchanged + warning.
  - Verify: `t/hooks_session.t` (function-level) + manual. Deps: 1. Files: `src/hooks.pl`, `src/main.pl`, `t/hooks_session.t`.
- [x] **Task 5 (M): session-start / session-end.** Fire `session-start` (source `startup`/`resume`) at end of `init_application`, `new` in `handle_new_command` (after `session-end('new')`), `switch` in session switch paths (`src/session.pl`); deleting the current session fires `session-end('delete')` then `session-start('new')`; session-end reasons: exit|new|switch|delete; fire `session-end('exit')` at tail of `src/main.pl`. Store start `additionalContext` in `$HOOK_SESSION_CONTEXT` (reset per new session) and append in `get_effective_system_prompt`.
  - AC: context appears in system prompt only when set; session-end output/exit code never affects exit status; sub-agents never fire session hooks; session-end fires on `exit`, `/exit`, EOF.
  - Verify: `t/hooks_session.t`, `t/new_command.t`, `t/session_commands.t`, `t/agents_context.t` unchanged green.
  - Deps: 1. Files: `src/hooks.pl`, `src/main.pl`, `src/session.pl`, `src/prompts.pl`, `src/header.pl`, `t/hooks_session.t`.
- [x] **Checkpoint - All events**: all five hooks demonstrated manually; fail-open matrix (crash, timeout, bad JSON, unsafe perms) shows a visible warning and the agent proceeds; no zombie processes or leftover temp files in `~/.code-agent/tmp`.

## Phase 3: Polish
- [x] **Task 6 (M): Example hooks.** `examples/hooks/{pre-tool-use,post-tool-use,session-start,user-prompt-submit,session-end}.pl` (pre: blocks dangerous shell patterns; post: JSONL audit log, mode 0600; others minimal). No `JSON::PP` hard dependency (fallback regex).
  - AC: each passes `perl -c` and the min-version check; each behaves correctly when fed a sample payload via `run_hook` with `CODE_HOOKS_DIR` pointed at a temp copy.
  - Verify: `t/hooks_examples.t`. Deps: 1-5. Files: `examples/hooks/*.pl`, `t/hooks_examples.t`.
- [x] **Task 7 (M): Docs and housekeeping.** README.md / README.txt "Hooks" section (events, protocol, exit codes, tiers, safety, timeouts, env vars `CODE_HOOKS`, `CODE_HOOKS_DIR`, `CODE_HOOK_TIMEOUT`, fail-open, JSON::PP caveat on Perl < 5.14); AGENTS.md (module list, env vars, 16 -> 17 modules); `context/*.md` (index, architecture, modules, signatures, conventions); update README/README.txt module counts. Docs must list session-end reasons exit|new|switch|delete.
  - AC: no remaining "16 modules" references; `context/` docs describe `src/hooks.pl`.
  - Verify: `grep -rn "16 modul" README.* AGENTS.md context/` empty; `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .` if available; `t/build.t`.
  - Deps: 6. Files: `README.md`, `README.txt`, `AGENTS.md`, `context/*.md`.
- [x] **Checkpoint - Complete**: all acceptance criteria met; full suite + `build.pl --check` + min-version check green; ready for review/PR (reference issue #56).
