# Implementation Plan: Perl Lifecycle Hooks (Issue #56 "Add hooks")

## Overview
Add user-defined, Perl-based lifecycle hooks loaded from `~/.code-agent/hooks/`: `session-start.pl`, `pre-tool-use.pl`, `post-tool-use.pl` (from the issue) plus `user-prompt-submit.pl` and `session-end.pl` (user decision). `pre-tool-use` can block or rewrite a tool call; the other hooks have narrower, tiered powers. **Fail-open**: any hook crash, timeout, bad output, or unsafe file produces a visible warning and the action proceeds. A missing hook file is a silent skip with ~zero overhead (one `stat`, no fork).

## Codebase findings that shape the design
- Pure Perl **5.8.6, zero CPAN**. No `//`, `say`, `state`, named captures. `perl scripts/check_minimum_version.pl --perl 5.008006 ...` and a Perl 5.8 CI job enforce this. `code-agent.pl` is generated from `src/*.pl` by `build.pl` (explicit `@MODULES` manifest; `perl build.pl --check` in CI). `t/build.t` previously asserted exactly 16 modules (now 17) and the order of the first 3.
- **Single choke point for tools**: `run_tool($name,$input)` in `src/tools.pl` is called by the main REPL loop (`src/main.pl`, inline under `unless (caller)`) and by sub-agents (`_execute_subagent_tool_call`). It dispatches built-ins, `mcp__*`, and MCP tools. Hooking here covers all three paths with one change. Confirmation prompts (`confirm_tool`) happen inside handlers, so a pre-hook placed in `run_tool` runs BEFORE any user prompt (a blocked call never asks the user).
- `format_tool_result` (fencing of untrusted output) is applied by callers AFTER `run_tool`, so post-hook edits are fenced correctly with no extra work.
- Process-spawning precedent to reuse: `_execute_shell_command` (fork, `setsid`, stdout/stderr to `_create_secure_tempfile`, `waitpid WNOHANG` poll, `_kill_process_tree`, `_shell_hires_time`). Hook runner copies that pattern (no `IPC::Open3`, no pipes -> no deadlock on large output).
- JSON: `MiniJSON::encode/decode` already in-tree; use it to build the stdin payload and parse hook stdout.
- Env config convention: `env_lookup('CODE_X','CLAUDE_X')` with `~/.code-agent/env` loading. New vars use `CODE_*` only (no legacy alias needed for a new feature).
- Session lifecycle points: startup in `init_application` (`src/main.pl`, after `show_banner`), `/new` in `handle_new_command`, `/session`/`/sessions` switches (`$CURRENT_SESSION = $loaded` in `src/session.pl`), exit at the tail of `src/main.pl` (`save_session; Goodbye`). REPL loop is not unit-testable, so every new call site must be a **thin call to a testable function**.
- System prompt composed in `get_effective_system_prompt` (`src/prompts.pl`) -> place for session-start injected context.
- Tests: `t/*.t`, Test::More, `require code-agent.pl`, `tempdir`, `$AUTO_MODE = 1`; `prove -I. t/*.t`.

## Deviations from the proposed design (and why)
1. **`JSON::PP` is NOT available on the 5.8.6 floor** (core only since 5.14). Hook scripts therefore cannot assume it. Mitigations: (a) in addition to stdin JSON, export flat env vars `CODE_AGENT_HOOK_EVENT`, `CODE_AGENT_SESSION_ID`, `CODE_AGENT_CWD`, `CODE_AGENT_TOOL_NAME`, `CODE_AGENT_AGENT_TYPE` (main|plan|build); (b) shipped examples try `JSON::PP` and fall back to a regex extraction, and docs say so; (c) hook stdout JSON is parsed by the agent's own `MiniJSON`, so hooks may also emit a hand-written JSON string.
2. **Run hooks as `$^X /path/hook.pl`** (the same perl running the agent), not by exec'ing the file: no shebang/exec-bit dependency and works with the legacy perl on Tiger.
3. **Safety check is stricter than "not world-writable"**: regular file (not a symlink), owned by current uid, mode has no group/world write bits (`& 0022`), and the hooks directory itself is owned by the user and not group/world-writable. Failure = skip + visible warning (fail-open, but never run an unsafe file).
4. **Hook-dir override env `CODE_HOOKS_DIR`** (default `$HOME/.code-agent/hooks`) is added for hermetic tests; plus `CODE_HOOKS=0` kill switch and `CODE_HOOK_TIMEOUT` (default 10s). Env is user-controlled, so "never from project dir" still holds.
5. **Recursion guard**: child env sets `CODE_AGENT_IN_HOOK=1`; a nested agent started by a hook runs with hooks disabled.
6. **post-tool-use + exit 2**: "cannot block" means exit 2 / `decision:block` is downgraded to *feedback* (stderr/reason appended to the result for the model), never an error that suppresses the result.
7. Blocked tools do **not** fire `post-tool-use` (nothing ran). Sub-agent tool calls DO fire pre/post (they go through `run_tool`) with `agent_type` set; session-start/end/user-prompt-submit never fire for sub-agents.

## Architecture Decisions
### Module
New `src/hooks.pl`, inserted in the manifest **between `sessions_menu.pl` and `tools.pl`** (so module indices 1-10 are unchanged; hooks needs `env_lookup`, `MiniJSON`, `_create_secure_tempfile`, `quote`; tools.pl/_kill_process_tree resolve at runtime). Manifest becomes 17 modules -> update `t/build.t` count/order checks and all "16 modules" doc references (README.md, README.txt, AGENTS.md, context/*.md).

### Core API (data shape first)
```
run_hook($event, \%payload) -> {
  status   => 'skipped'|'ok'|'block'|'error',   # skipped = no file / disabled / unsafe
  exit     => N, stdout => '', stderr => '',
  reason   => '',                # block reason
  updated_input    => \%h|undef, # pre only
  updated_result   => $s|undef,  # post only
  additional_context => $s|undef,
  warning  => ''|msg,            # set on error / ignored field
}
```
Pure helpers (individually testable): `get_hooks_dir`, `hook_script_path($event)`, `hook_path_is_safe($path)`, `_hook_build_payload`, `_hook_run_process` (fork/exec/timeout/kill/capped capture), `_hook_parse_result($event,$exit,$stdout,$stderr)` (the capability tiers live here), `hook_warn($event,$msg)` (STDERR, `[hook:<event>] ...`).
Tier application functions used by call sites: `hook_pre_tool_use($name,$input)`, `hook_post_tool_use($name,$input,$result)`, `hook_user_prompt_submit($text)`, `hook_session_start($source)`, `hook_session_end($reason)`.

### Protocol
- stdin: single JSON object `{event, session_id, cwd, agent_type, tool_name, tool_input, tool_result, prompt, source, reason, hook_version:1}` (only relevant keys per event). Env vars listed above.
- Exit 0 + optional stdout JSON; exit 2 = block (pre, user-prompt-submit) with stderr as reason; any other non-zero, timeout, signal, or invalid/oversized stdout JSON = error -> warning + proceed. Non-JSON stdout on exit 0 is ignored (not an error) except for `additionalContext`-capable events where plain stdout is NOT used (keeps protocol explicit).
- Stdout JSON keys: `decision:"block"`+`reason`, `updatedInput` (object), `updatedResult` (string), `additionalContext` (string). Keys not allowed for the event are ignored with a warning.

### Capability tiers (enforced in `_hook_parse_result`, not left to call sites)
| Hook | block | rewrite | inject context | notes |
|---|---|---|---|---|
| pre-tool-use | yes (exit 2 / decision) | `updatedInput` (must be a JSON object, replaces input) | no | runs before confirm prompt |
| user-prompt-submit | yes (prompt not sent, reason printed) | no | `additionalContext` appended to user message in `<hook_context>` | not fired for slash commands |
| post-tool-use | no (-> feedback) | `updatedResult` | `additionalContext` appended to result | not fired when pre blocked |
| session-start | no | no | `additionalContext` stored in `$HOOK_SESSION_CONTEXT`, appended to system prompt | source = startup/resume/new/switch |
| session-end | no | no | no | cleanup/notify; reason = exit/new/switch/delete (deleting the current session fires session-end('delete') then session-start('new')); best effort on Ctrl+C |
Injected text is sanitized (closing-tag neutralization like `format_tool_result`) and length-capped (default 8 KB) so a hook cannot blow the context.

### Execution details
- fork; child: `setsid`, STDIN <- temp file with payload, STDOUT/STDERR -> secure temp files, `%ENV` extended, `exec $^X, $script`. Parent polls `waitpid WNOHANG` with `_shell_hires_time`, on timeout `_kill_process_tree`. Capture capped (64 KB stdout, 8 KB stderr). Temp files always unlinked.
- Fork failure -> error/warning/proceed (no fallback needed).
- Cost when no hook file: one `-f`. Hooks are re-resolved on every call so edits take effect mid-session.

### Wiring (thin call sites)
- `run_tool`: pre -> (block => return `"Blocked by pre-tool-use hook: <reason>"`) -> dispatch with possibly rewritten input -> post -> return. `_arg_parse_error` inputs short-circuit BEFORE hooks.
- `main.pl` REPL: after slash-command dispatch and before pushing user message: `hook_user_prompt_submit`. Blocked -> print reason, `next`.
- `init_application` end: `hook_session_start('startup'|'resume')`. `handle_new_command`: `session_end('new')` then `session_start('new')`. Session switch in `session.pl`: end('switch') / start('switch'). Tail of `main.pl`: `hook_session_end('exit')`.
- `get_effective_system_prompt`: append `$HOOK_SESSION_CONTEXT` when non-empty (new global in `header.pl`).

### Examples & docs
`examples/hooks/` (not auto-installed): `pre-tool-use.pl` (blocks `rm -rf /`-style and `sudo`/`mkfs`/`dd of=/dev` patterns in `run_shell`, exit 2), `post-tool-use.pl` (JSONL audit log to `~/.code-agent/hooks-audit.jsonl`, 0600), `session-start.pl` (injects git branch/status context), `user-prompt-submit.pl` (blocks prompts containing obvious secrets patterns, minimal), `session-end.pl` (appends session summary line). Each must pass `perl -c` on 5.8.6 syntax and not need JSON::PP. Docs: README.md + README.txt "Hooks" section, AGENTS.md (env vars, module list), context/*.md, `/help` unchanged. Installers untouched (they must not overwrite user hooks).

## Task List
See `tasks/todo.md` for the checklist. Order (foundation first, high-risk early):
### Phase 1: Foundation
- Task 1: `src/hooks.pl` runner + manifest + build test + header globals (safety, process, parsing, tiers)
- Checkpoint: runner unit tests green, `build.pl --check`, 5.8.6 syntax check
### Phase 2: Vertical slices
- Task 2: pre-tool-use end-to-end (block + rewrite) via `run_tool`, incl. sub-agent path
- Task 3: post-tool-use (rewrite/annotate/feedback)
- Checkpoint: tool-path hooks work for main + sub-agent + MCP names
- Task 4: user-prompt-submit
- Task 5: session-start (+ prompt injection) and session-end across startup/new/switch/exit
- Checkpoint: all five events fire; fail-open matrix verified
### Phase 3: Polish
- Task 6: example hooks + example tests
- Task 7: docs, module-count updates, full verification

## Risks and Mitigations
| Risk | Impact | Mitigation |
|---|---|---|
| JSON::PP missing on 5.8.6 | High (hooks unusable on flagship platform) | Flat env vars + regex-friendly examples + MiniJSON parse of output; document |
| Hook hangs/slow on G4 hardware | Med | 10s default timeout, kill process group, configurable; no fork when absent |
| Malicious/tampered hook file | High | Ownership/mode/symlink checks, dir check, never from cwd |
| Blocked-call output confuses model | Low | Return an explicit `Blocked by pre-tool-use hook: reason` result so model adapts |
| Prompt injection via hook-injected context | Med | Hooks are user-trusted code; still tag + sanitize + cap injected text |
| Dev's real `~/.code-agent/hooks` affects unrelated tests | Low-Med | `t/hooks*.t` set `CODE_HOOKS_DIR` explicitly; consider `CODE_HOOKS=0` in `t/mock_curl.pl`-style shared setup or leave (CI has no hooks) |
| REPL tail/Ctrl+C: session-end not guaranteed | Low | Documented best-effort; fired on `exit`, `/exit`, EOF |
| `t/build.t` previously hard-coded 16 modules (now 17; updated in Task 1) | Low | Update in Task 1 together with manifest |
| Hooks mutate tool input into something unsafe | Med | Rewritten input still goes through the normal `confirm_tool` prompt in manual mode (pre-hook runs before it) |

## Open Questions (defaults chosen; flag if wrong)
- Should `updatedInput` merge or replace? Default: **replace** (must be object).
- Per-hook timeout override (e.g. `CODE_HOOK_TIMEOUT_PRE_TOOL_USE`)? Default: single global timeout.
- Matcher support (run pre-tool-use only for certain tools)? Default: none; scripts filter on `tool_name` themselves.
