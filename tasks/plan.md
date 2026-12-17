# Implementation Plan: Local MCP Servers via Commands (Stdio Transport)

## Overview
Add first-class support for local MCP (Model Context Protocol) servers launched as child processes over stdio (`command`, `args`, `env`, `cwd`), alongside existing remote HTTP/HTTPS MCP servers. The implementation will remain 100% pure Perl 5.8.6 with zero external CPAN dependencies, preserve all existing remote MCP functionality and test mocks, enforce `confirm_tool()` and `<untrusted_tool_output>` spotlighting, and respect the 500-line per-file limit.

## Architecture Decisions

1. **Unified Server Data Model (`%MCP_SERVERS`)**
   - Add `transport => 'http' | 'stdio'` to each server hash in `%MCP_SERVERS` (defaulting to `'http'` when `url` is present for backwards compatibility with callers/tests that construct server hashes directly).
   - For `stdio` servers: store `command` (string), `args` (arrayref of strings), `env` (hashref of env overrides), optional `cwd` (string), and runtime process state (`pid`, `_stdio_in`, `_stdio_out`, `_stdio_err`, `_stdio_buf`, `_stdio_stderr_buf`, `_stdio_owner_pid`).

2. **Dedicated Stdio Transport Module (`src/mcp_stdio.pl`)**
   - Keep `src/mcp_transport.pl` focused on HTTP/curl (already 333 lines) and place stdio process spawning, framed JSON-RPC I/O, and cleanup in `src/mcp_stdio.pl`, registered in `build.pl` `@MODULES` right after `src/mcp_transport.pl`.
   - Use core `pipe()` + `fork()` + `POSIX::setsid()` + `exec($cmd, @args)` (list-form `exec` to avoid `/bin/sh` quoting/injection bugs, matching `src/tools_exec.pl` patterns) with child `env` overrides and optional `cwd`.
   - Use non-blocking 4-arg `select()` + `sysread()`/`syswrite()` with `$MCP_TIMEOUT`, `local $SIG{PIPE} = 'IGNORE'`, and `check_interrupt()` polling so hung servers or user Esc/Ctrl+C interrupts never block the REPL.
   - Drain `STDERR` in the same `select()` loop into a bounded rolling buffer (`_stdio_stderr_buf`) for rich error diagnostics if a server fails to start or crashes, preventing pipe deadlock.
   - Handle interleaved JSON-RPC messages on `STDOUT`: skip server notifications (no `id`), reply `{ result => {} }` to `ping`, and route `elicitation/create` to `mcp_handle_elicitation()` until the response matching the pending request `id` arrives.

3. **Transport Dispatch & Handshake Compatibility**
   - Introduce `mcp_transport_send($server, $payload)` in `src/mcp_transport.pl` (or `src/mcp_stdio.pl` dispatch):
     - If `($server->{transport} || '') eq 'stdio'` (or `defined $server->{command}` without `url`): route to `mcp_stdio_send($server, $payload)`.
     - Otherwise: route directly to `mcp_http_post($server, $payload)` so all existing tests mocking `*main::mcp_http_post` continue to work unchanged.
   - Update `src/mcp_client.pl` and `src/mcp_exec.pl` to call `mcp_transport_send()` instead of `mcp_http_post()`.
   - In `_mcp_handshake($server)`: for `stdio` servers (unless `protocol_version` is explicitly pinned to `2026-07-28`), go directly to `_mcp_handshake_1x` (`initialize` -> `notifications/initialized`) as required by the MCP stdio specification, avoiding servers that error or exit on an unknown `server/discover` initial method.

4. **Process Lifecycle & Clean Shutdown**
   - `mcp_disconnect_server($name)` gracefully closes child `STDIN`, waits briefly via `waitpid($pid, WNOHANG)`, and kills the process group (`TERM` -> `KILL`) if still running, closing pipes and reaping the child.
   - Add `mcp_disconnect_all()` and an `END` guard (checking `_stdio_owner_pid == $$` so forked subshells/curl children never reap the parent's MCP servers).

5. **Config Parsing, Persistence, and `/mcp` CLI**
   - `src/mcp_config.pl`: `parse_mcp_config()` supports `{ "command": "...", "args": [...], "env": {...}, "cwd": "..." }` (and optional `"type": "stdio"` / `"transport": "stdio"`), while ignoring entries that have neither `url`/`endpoint` nor `command`. `save_mcp_config()` serializes both `http` and `stdio` entries cleanly.
   - `src/mcp.pl`: `/mcp add <name> [--env KEY=VAL ...] [--cwd PATH] [--] <command> [args...]` supports local command servers (detecting `--`, `--env`/`--cwd`, or non-`http(s)://` target, with basic shell-quote tokenizing for arguments), and `/mcp list` displays `stdio: <command> <args...>` (with PID when connected).
   - `src/mcp_exec.pl`: `confirm_tool()` uses `"Call local MCP tool '$tool_name'?"` for stdio servers and keeps `"Call remote MCP tool '$tool_name'?"` for HTTP servers (preserving existing test assertions).

## Task List

### Phase 1: Config & Transport Foundation
- [ ] Task 1: Support stdio server schema in `parse_mcp_config()` and `save_mcp_config()`
- [ ] Task 2: Implement `src/mcp_stdio.pl` process spawn, framed JSON-RPC I/O, and cleanup

### Checkpoint: Foundation
- [ ] `perl build.pl` succeeds, `perl -c` and `scripts/check_minimum_version.pl` pass, unit tests for config and stdio transport pass

### Phase 2: Client Lifecycle & Tool Execution Integration
- [ ] Task 3: Add `mcp_transport_send()` dispatch and wire `src/mcp_client.pl` & `src/mcp_exec.pl`
- [ ] Task 4: Wire stdio disconnect/reap into `mcp_disconnect_server()` and agent exit

### Checkpoint: End-to-End Local MCP Flow
- [ ] Mock stdio MCP server connects, discovers tools/skills, executes tools with `confirm_tool()` + `<untrusted_tool_output>`, and cleans up child process on disconnect/exit

### Phase 3: Interactive `/mcp` CLI, Docs & Wiki
- [ ] Task 5: Support local command servers (`--env`, `--cwd`, `--`) in `/mcp add`, `/mcp list`, and `/mcp` help
- [ ] Task 6: Update `README.md`, `context/`, and verify full test suite & build checks
- [ ] Task 7: Update GitHub Wiki (`ppc-code-ai-agent.wiki.git`) with local stdio MCP docs

### Checkpoint: Complete
- [ ] All `prove -I. t/*.t` tests pass, `scripts/check_line_limit.pl` passes, `scripts/check_minimum_version.pl` passes, context graph refreshed

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Child process hangs or never sends newline | High | Non-blocking `select()` loop with `$MCP_TIMEOUT`, `check_interrupt()`, and bounded `STDERR` draining |
| Zombie or orphan MCP server processes after exit/crash | High | `POSIX::setsid()` process group, `mcp_disconnect_all()` on exit + `END` block guarded by `_stdio_owner_pid == $$` |
| Forked `run_shell`/`curl` children triggering `END` cleanup | High | Track `_stdio_owner_pid = $$` on spawn; skip cleanup in `END` when `$$ != _stdio_owner_pid` |
| `SIGPIPE` kills `code-agent.pl` if stdio server crashes | Medium | `local $SIG{PIPE} = 'IGNORE'` around `syswrite`, treat write failure as transport error and mark server `error` |
| Breaking existing HTTP MCP mocks (`*main::mcp_http_post`) | Medium | Keep `mcp_http_post()` as the HTTP branch of `mcp_transport_send()` |
| Perl 5.8.6 / Tiger compatibility or >500 line file | Medium | Separate `src/mcp_stdio.pl`, run `check_minimum_version.pl` and `check_line_limit.pl` after each phase |

## Open Questions
- None (resolved: `--env KEY=VAL` and `--cwd PATH` will be supported in `/mcp add`, and the GitHub Wiki will be updated).
