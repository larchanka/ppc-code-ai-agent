# Todo Checklist: Local MCP Servers via Commands

## Phase 1: Config & Transport Foundation

- [x] **Task 1: Support stdio server schema in `parse_mcp_config()` and `save_mcp_config()`**
  - **Description:** Extend `src/mcp_config.pl` to parse and persist local stdio MCP server entries (`command`, `args`, `env`, `cwd`, optional `type`/`transport`) alongside existing remote `url`/`endpoint` entries. Update `t/mcp_config.t` (including Test 7 which previously asserted stdio entries were ignored) to cover both HTTP and stdio config parsing, validation, and round-trip persistence.
  - **Acceptance criteria:**
    - `parse_mcp_config()` accepts `{ "command": "...", "args": [...], "env": {...}, "cwd": "..." }` and sets `transport => 'stdio'`.
    - `parse_mcp_config()` sets `transport => 'http'` for `url`/`endpoint` entries and ignores entries with neither `url`/`endpoint` nor `command`.
    - `save_mcp_config()` persists `command`, `args`, `env`, `cwd`, and `protocolVersion` for stdio servers without runtime fields.
  - **Verification:**
    - `prove -I. t/mcp_config.t t/providers_and_mcp_config.t`
    - `perl -c src/mcp_config.pl`
  - **Dependencies:** None
  - **Files likely touched:** `src/mcp_config.pl`, `t/mcp_config.t`
  - **Estimated scope:** Small (2 files)

- [x] **Task 2: Implement `src/mcp_stdio.pl` process spawn, framed JSON-RPC I/O, and cleanup**
  - **Description:** Create `src/mcp_stdio.pl` and register it in `build.pl` (`@MODULES`). Implement `mcp_stdio_spawn($server)`, `mcp_stdio_send($server, $payload)`, and `mcp_stdio_close($server)` using core `pipe()` + `fork()` + `POSIX::setsid()` + list-form `exec()` with `env`/`cwd` support, 4-arg `select()` + `sysread()`/`syswrite()` with `$MCP_TIMEOUT` and `check_interrupt()`, `STDERR` draining, `SIGPIPE` protection, and interleaved notification/`ping`/elicitation handling. Add unit tests in `t/mcp_stdio.t` with a mock Perl stdio MCP server.
  - **Acceptance criteria:**
    - Spawns child process with custom `env` and `cwd` without shell interpolation; captures `STDERR` diagnostics on failure/crash.
    - Sends newline-delimited JSON-RPC 2.0 requests and notifications, handles `SIGPIPE`/EOF gracefully, and returns `{ jsonrpc => '2.0', result/error => ..., _success => 1|0 }`.
    - Enforces `$MCP_TIMEOUT` and `check_interrupt()` via `select()`, and ignores/handles interleaved notifications and `ping` requests while awaiting the matching response `id`.
  - **Verification:**
    - `perl build.pl && perl -c code-agent.pl`
    - `prove -I. t/mcp_stdio.t`
    - `perl scripts/check_minimum_version.pl --perl 5.008006 src/mcp_stdio.pl t/mcp_stdio.t`
  - **Dependencies:** Task 1
  - **Files likely touched:** `src/mcp_stdio.pl`, `build.pl`, `t/mcp_stdio.t`
  - **Estimated scope:** Medium (3 files)

## Checkpoint: After Tasks 1–2
- [ ] `perl build.pl` builds `code-agent.pl` cleanly
- [ ] `prove -I. t/mcp_config.t t/mcp_stdio.t` passes
- [ ] `perl scripts/check_line_limit.pl` passes

## Phase 2: Client Lifecycle & Tool Execution Integration

- [x] **Task 3: Add `mcp_transport_send()` dispatch and wire `src/mcp_client.pl` & `src/mcp_exec.pl`**
  - **Description:** Add `mcp_transport_send($server_info, $payload)` in `src/mcp_transport.pl` to dispatch `stdio` servers to `mcp_stdio_send()` and `http` servers to `mcp_http_post()` (preserving all existing `*main::mcp_http_post` test mocks). Update `src/mcp_client.pl` and `src/mcp_exec.pl` to call `mcp_transport_send()`, use 1.x `initialize` handshake directly for stdio servers (unless `protocol_version` is pinned to `2026-07-28`), and prompt `"Call local MCP tool '$tool_name'?"` for stdio tools (keeping `"Call remote MCP tool '$tool_name'?"` for HTTP).
  - **Acceptance criteria:**
    - `mcp_connect_server()` spawns and handshakes a stdio server (`initialize` -> `notifications/initialized` -> `tools/list`), registering `mcp__<server>__<tool>` in `%MCP_TOOLS`, `@TOOLS`, and `%UNTRUSTED_OUTPUT_TOOLS`.
    - `mcp_execute_tool()` and `mcp_read_resource()` work over stdio with `confirm_tool()` and `<untrusted_tool_output>` spotlighting.
    - All existing HTTP MCP tests (`t/mcp_20_tasks.t`, `t/mcp_20_elicitation.t`, `t/mcp_skills_resources.t`, `t/mcp_tools.t`, `t/mcp_lifecycle.t`) pass without modification.
  - **Verification:**
    - `perl build.pl`
    - `prove -I. t/mcp_stdio.t t/mcp_lifecycle.t t/mcp_tools.t t/mcp_20_tasks.t t/mcp_20_elicitation.t t/mcp_skills_resources.t`
  - **Dependencies:** Task 2
  - **Files likely touched:** `src/mcp_transport.pl`, `src/mcp_client.pl`, `src/mcp_exec.pl`, `t/mcp_stdio.t`
  - **Estimated scope:** Medium (4 files)

- [x] **Task 4: Wire stdio disconnect/reap into `mcp_disconnect_server()` and agent exit**
  - **Description:** Update `mcp_disconnect_server($name)` in `src/mcp_client.pl` to call `mcp_stdio_close($server)` for stdio servers, add `mcp_disconnect_all()`, invoke it on clean exit in `src/main.pl`, and add a PID-guarded `END` block in `src/mcp_stdio.pl` (`_stdio_owner_pid == $$`) so child processes are always reaped without interfering with forked `run_shell` or `curl` subprocesses.
  - **Acceptance criteria:**
    - `mcp_disconnect_server()` and `/mcp remove` / `/mcp refresh` terminate and reap the stdio child process cleanly (no zombies).
    - `END` block reaps spawned stdio servers only in the owning parent PID.
  - **Verification:**
    - `perl build.pl`
    - `prove -I. t/mcp_stdio.t t/mcp_lifecycle.t`
  - **Dependencies:** Task 3
  - **Files likely touched:** `src/mcp_client.pl`, `src/mcp_stdio.pl`, `src/main.pl`, `t/mcp_stdio.t`
  - **Estimated scope:** Medium (4 files)

## Checkpoint: After Tasks 3–4
- [ ] End-to-end local stdio MCP server connect, tool call, resource read, reconnect, and process cleanup verified
- [ ] All existing MCP tests pass

## Phase 3: Interactive `/mcp` CLI, Docs & Wiki

- [x] **Task 5: Support local command servers (`--env`, `--cwd`, `--`) in `/mcp add`, `/mcp list`, and `/mcp` help**
  - **Description:** Update `src/mcp.pl` so `/mcp add <name> [--env KEY=VAL ...] [--cwd PATH] [--] <command> [args...]` registers, connects, and persists local stdio MCP servers (while `/mcp add <name> <url> [headers]` continues to work for `http(s)://` URLs), `/mcp list` displays `stdio: <command> <args...>` (and PID when connected), and `_mcp_cmd_help` documents the new syntax and flags. Add tests in `t/mcp_tools_cli.t`.
  - **Acceptance criteria:**
    - `/mcp add local_srv --env FOO=bar --env BAZ=qux --cwd /tmp -- perl server.pl --flag` and `/mcp add local_srv perl server.pl` both parse `env`/`cwd`/`command`/`args`, connect, discover tools, and save to `mcp.json`.
    - `/mcp list` clearly shows transport/command for stdio servers and URL for HTTP servers.
    - `/mcp help` documents both remote URL and local command forms (including `--env` and `--cwd`).
  - **Verification:**
    - `perl build.pl`
    - `prove -I. t/mcp_tools_cli.t t/mcp_config.t`
  - **Dependencies:** Task 4
  - **Files likely touched:** `src/mcp.pl`, `t/mcp_tools_cli.t`
  - **Estimated scope:** Small (2 files)

- [x] **Task 6: Update `README.md`, `context/`, and run full verification suite**
  - **Description:** Document local stdio MCP configuration (`command`, `args`, `env`, `cwd`) and `/mcp add` (`--env`, `--cwd`, `--`) command syntax in `README.md` (and `context/architecture.md` / `context/modules.md` if needed), refresh the codebase symbol graph and context cache, and run the full verification suite.
  - **Acceptance criteria:**
    - `README.md` documents local stdio MCP configuration and `/mcp add` usage.
    - Full test suite, build check, Perl 5.8.6 minimum version check, 500-line limit check, and `verify_context.py` all pass.
  - **Verification:**
    - `perl build.pl --check`
    - `perl -c code-agent.pl`
    - `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`
    - `perl scripts/check_line_limit.pl`
    - `prove -I. t/*.t`
    - `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .`
  - **Dependencies:** Task 5
  - **Files likely touched:** `README.md`, `context/architecture.md`, `context/modules.md`, `context/signatures.md`
  - **Estimated scope:** Medium (4 files)

- [x] **Task 7: Update GitHub Wiki (`ppc-code-ai-agent.wiki.git`) with local stdio MCP documentation**
  - **Description:** Clone `https://github.com/larchanka/ppc-code-ai-agent.wiki.git` (`master`) into a temporary directory, update the relevant MCP wiki page(s) (and `Home.md` / `_Sidebar.md` if needed) to document local stdio MCP configuration (`command`, `args`, `env`, `cwd`), `/mcp add <name> [--env KEY=VAL] [--cwd PATH] [--] <command> [args...]`, and lifecycle/security behavior, then commit and push to the wiki repository.
  - **Acceptance criteria:**
    - Relevant MCP wiki page(s) document stdio MCP config format, `/mcp add` flags (`--env`, `--cwd`, `--`), and `/mcp list` output.
    - Changes are committed and pushed to `https://github.com/larchanka/ppc-code-ai-agent.wiki.git` (`master`).
  - **Verification:**
    - `git -C <tmp-wiki-dir> log -n 1 --stat` and `git -C <tmp-wiki-dir> status` show clean commit pushed to `origin/master`.
  - **Dependencies:** Task 6
  - **Files likely touched:** External wiki repo (`ppc-code-ai-agent.wiki.git`)
  - **Estimated scope:** Small (1-2 wiki pages)

## Checkpoint: Complete
- [ ] All acceptance criteria met
- [ ] Full `prove -I. t/*.t` suite green
- [ ] Ready for review
