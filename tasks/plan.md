# Implementation Plan: Support MCP 2.0 (2026-07-28 Specification)

## Overview

Upgrade the pure Perl 5.8.6 remote MCP client in `src/mcp.pl` (and minimal integration points in `src/header.pl`, `src/prompts.pl`, `src/tools.pl`, and `src/ui.pl`) to support **MCP 2.0** (`2026-07-28` specification) while preserving full backward compatibility with legacy **MCP 1.x** (`2024-11-05`) servers. The upgrade introduces: (1) a stateless protocol core using `server/discover` and per-request `_meta` metadata injection, (2) asynchronous long-running **Tasks** (`io.modelcontextprotocol/tasks`) with `tasks/get`, `tasks/update`, and `tasks/cancel`, (3) interactive **Elicitation** (`form` and `url` modes) for human-in-the-loop prompts, (4) **Skills over MCP** (`io.modelcontextprotocol/skills`) via `skills/list` and `resources/read` integrated into `<available_skills>`, and (5) updated `/mcp` CLI diagnostics and documentation.

## Architecture Decisions

1. **Dual-Mode Protocol Negotiation (Stateless 2.0 First, 1.x Fallback)**:
   - `$MCP_PROTOCOL_VERSION` updates to `'2026-07-28'` (with `$MCP_LEGACY_PROTOCOL_VERSION = '2024-11-05'`).
   - `mcp_connect_server()` attempts `server/discover` first (unless `protocolVersion` is explicitly pinned to `2024-11-05` in server config). If `server/discover` returns JSON-RPC `-32601` (Method not found) or an unsupported error, it transparently falls back to the 1.x `initialize` -> `notifications/initialized` handshake and sets `$server->{mcp_mode} = '1.x'`.
   - Stateless 2.0 servers (`mcp_mode => '2.0'`) do not require `Mcp-Session-Id` or `notifications/initialized`, though if a server returns `mcp-session-id` it is still respected.

2. **Per-Request `_meta` Injection & Headers**:
   - All outgoing JSON-RPC requests in `2.0` mode automatically inject `params._meta` with:
     - `io.modelcontextprotocol/protocolVersion` => `'2026-07-28'`
     - `io.modelcontextprotocol/clientInfo` => `{ name => 'ppc-code-ai-agent', version => '1.0.0' }`
     - `io.modelcontextprotocol/clientCapabilities` => advertising `io.modelcontextprotocol/tasks`, `io.modelcontextprotocol/skills`, and `elicitation`
   - HTTP headers include `MCP-Protocol-Version: 2026-07-28` when negotiated as `2.0` (or `2024-11-05` when `1.x`).

3. **Pure Perl 5.8.6 Task Polling (`io.modelcontextprotocol/tasks`)**:
   - Avoid `Time::HiRes` or external modules; use built-in `select(undef, undef, undef, $seconds)` for sub-second poll intervals and `time()` for deadline enforcement (`$MCP_TASK_TIMEOUT`, configurable via `CODE_MCP_TASK_TIMEOUT`, default `120`s).
   - When `tools/call` returns a task handle (`taskId` + `status` in `working`, `queued`, or `input_required`), `mcp_execute_tool()` polls `tasks/get` until terminal state (`completed`, `failed`, `cancelled`).

4. **Interactive Elicitation (`form` & `url` modes)**:
   - Elicitation requests (arriving via `input_required` task status or direct `elicitation` response payload) are handled by `mcp_handle_elicitation()`.
   - Uses existing `read_line_interactive()` / `confirm()` in TTY mode to collect schema-validated fields (`string`, `number`, `boolean`, `enum`) or URL approval; in non-TTY / automated test mode, supports a mockable callback or safely returns `{ action => 'decline' }` without hanging.
   - Submits user response via `tasks/update` (for task-backed elicitation) or follow-up `elicitation/respond` / re-invoked request.

5. **Skills over MCP (`io.modelcontextprotocol/skills`) & Untrusted Spotlighting**:
   - Remote skills discovered via `skills/list` are stored in `%MCP_SKILLS` and `$server->{skills}` and surfaced in `get_skills_context()` in `src/prompts.pl` alongside local `.agents/skills`.
   - A built-in `mcp_read_resource` / `mcp_load_skill` helper (and tool when remote skills/resources exist, or `/mcp skills` command) fetches `skill://` or resource URIs via `resources/read`.
   - All remote skill and resource payloads are wrapped in `<untrusted_tool_output>` to prevent prompt injection.

6. **Keep `src/tools.pl` Under 1000 Lines**:
   - `src/tools.pl` is currently 819 lines. All MCP 2.0 protocol, task, elicitation, and skill/resource logic resides in `src/mcp.pl`, with only minimal dispatch hooks in `src/tools.pl` and `src/prompts.pl`.

## Dependency Graph

```text
Task 1: Stateless Core & _meta Builders (src/mcp.pl)
   │
   ├──▶ Task 2: Dual-Mode Connection & server/discover Fallback (src/mcp.pl)
   │       │
   │       ├──▶ Task 3: Tasks Extension (tasks/get, tasks/cancel, polling) (src/mcp.pl)
   │       │       │
   │       │       └──▶ Task 4: Elicitation Handler (form/url + tasks/update) (src/mcp.pl)
   │       │
   │       └──▶ Task 5: Resources & Skills over MCP (skills/list, resources/read) (src/mcp.pl, src/prompts.pl, src/tools.pl)
   │
   └──▶ Task 6: /mcp CLI Enhancements, Startup Status, & Docs (src/mcp.pl, src/ui.pl, AGENTS.md)
```

## Task List

### Phase 1: Stateless Core & Connection Negotiation
- [ ] Task 1: Stateless Core, `_meta` Injection, and Protocol Version Headers
- [ ] Task 2: `server/discover` Handshake with Automatic MCP 1.x Fallback

### Checkpoint: Phase 1
- [ ] `perl build.pl && perl build.pl --check` passes
- [ ] `perl scripts/check_minimum_version.pl --perl 5.008006` passes
- [ ] `prove -I. t/mcp.t t/providers_and_mcp_config.t` passes (all existing 1.x + new 2.0 stateless tests)

### Phase 2: Async Tasks & Interactive Elicitation
- [ ] Task 3: Native Tasks Extension (`io.modelcontextprotocol/tasks` Polling & Cancellation)
- [ ] Task 4: Elicitation Support (`form` & `url` Interactive Prompts + `tasks/update`)

### Checkpoint: Phase 2
- [ ] `perl build.pl` passes and `prove -I. t/mcp.t` passes with mocked async task & elicitation flows
- [ ] Perl 5.8.6 compatibility check passes

### Phase 3: Skills over MCP, UX, & Final Verification
- [ ] Task 5: Skills over MCP (`skills/list`, `resources/read`, `<available_skills>` Integration)
- [ ] Task 6: `/mcp` Slash Command Updates, Status Output, and Context Graph Sync

### Checkpoint: Complete
- [ ] Full test suite `prove -I. t/*.t` passes
- [ ] `perl build.pl --check` and `check_minimum_version.pl` pass
- [ ] `.context_cache` and `context/signatures.md` refreshed and verified

## Task Details

### Task 1: Stateless Core, `_meta` Injection, and Protocol Version Headers
**Description:** Update `src/mcp.pl` protocol constants to `2026-07-28` (retaining `2024-11-05` as legacy fallback), add `mcp_build_meta()` to construct the standard `io.modelcontextprotocol/*` `_meta` block, update `mcp_build_request()` / `mcp_build_tools_list_request()` / `mcp_build_tools_call_request()` to attach `_meta` when in 2.0 mode, and update `_mcp_prepare_headers()` to send `MCP-Protocol-Version` when set on the server.
**Acceptance criteria:**
- `$MCP_PROTOCOL_VERSION` is `'2026-07-28'` and `$MCP_LEGACY_PROTOCOL_VERSION` is `'2024-11-05'`.
- `mcp_build_meta()` produces `io.modelcontextprotocol/protocolVersion`, `io.modelcontextprotocol/clientInfo`, and `io.modelcontextprotocol/clientCapabilities`.
- Outgoing 2.0 requests include `params._meta`; 1.x requests remain clean and backward-compatible.
**Verification:**
- `prove -I. t/mcp.t` (add unit tests for `_meta` builders and headers)
- `perl scripts/check_minimum_version.pl --perl 5.008006 src/mcp.pl`
**Dependencies:** None
**Files likely touched:** `src/mcp.pl`, `t/mcp.t`
**Estimated scope:** Small (2 files)

### Task 2: `server/discover` Handshake with Automatic MCP 1.x Fallback
**Description:** Add `mcp_build_discover_request()` and update `mcp_connect_server()` to perform stateless `server/discover` first (unless server config specifies `protocolVersion => '2024-11-05'`). On `-32601` (Method not found) or legacy error, automatically fall back to `initialize` -> `notifications/initialized` and record `$server->{mcp_mode} = '1.x'`. Parse `capabilities.extensions` from `server/discover` responses.
**Acceptance criteria:**
- Connecting to an MCP 2.0 server uses `server/discover` + `tools/list` with no `initialize` or `Mcp-Session-Id` required.
- Connecting to an MCP 1.x server seamlessly falls back to `initialize` -> `notifications/initialized` -> `tools/list`.
- Server hash tracks `mcp_mode` (`'2.0'` or `'1.x'`), `protocol_version`, and `capabilities`.
**Verification:**
- `prove -I. t/mcp.t` (mock both 2.0 `server/discover` and 1.x `-32601` fallback servers)
- `perl build.pl && perl build.pl --check`
**Dependencies:** Task 1
**Files likely touched:** `src/mcp.pl`, `t/mcp.t`
**Estimated scope:** Small (2 files)

### Task 3: Native Tasks Extension (`io.modelcontextprotocol/tasks` Polling & Cancellation)
**Description:** Implement `mcp_build_tasks_get_request()`, `mcp_build_tasks_cancel_request()`, and a bounded polling loop in `mcp_execute_tool()` when `tools/call` returns a task handle (`taskId` with non-terminal `status` such as `working` or `queued`). Respect server-provided `pollInterval` (clamped safely) and `CODE_MCP_TASK_TIMEOUT` (default 120s) using pure-Perl `select()`. Handle `completed`, `failed`, and `cancelled` terminal states.
**Acceptance criteria:**
- Synchronous `tools/call` responses continue to work identically.
- Async `tools/call` returning `{ taskId => ..., status => 'working' }` polls `tasks/get` until `completed` and formats the final `result`.
- Timeout or `failed`/`cancelled` status returns a clear, non-crashing `Error: ...` string.
**Verification:**
- `prove -I. t/mcp.t` (test multi-poll `working` -> `completed`, `failed`, and timeout paths)
- `perl scripts/check_minimum_version.pl --perl 5.008006 src/mcp.pl`
**Dependencies:** Task 2
**Files likely touched:** `src/mcp.pl`, `src/header.pl`, `t/mcp.t`
**Estimated scope:** Small (3 files)

### Task 4: Elicitation Support (`form` & `url` Interactive Prompts + `tasks/update`)
**Description:** Add `mcp_build_tasks_update_request()` and `mcp_handle_elicitation()` to handle mid-flight human-in-the-loop prompts when a task transitions to `input_required` or a response contains an elicitation request (`mode` = `form` with `requestedSchema` or `mode` = `url` with `url`/`message`). Prompt the user via `read_line_interactive()` / `confirm()` in interactive mode, and safely decline in non-interactive/non-TTY mode (with a test hook for automated testing). Submit the response via `tasks/update` and resume polling.
**Acceptance criteria:**
- `form` mode prompts for each property in `requestedSchema` (respecting `required`, `type`, and `enum`) and builds `{ action => 'accept', content => { ... } }`.
- `url` mode displays the URL and message and asks for confirmation (`accept` vs `decline`).
- Non-TTY mode never hangs; returns `{ action => 'decline' }`.
**Verification:**
- `prove -I. t/mcp.t` (test `input_required` -> `mcp_handle_elicitation` -> `tasks/update` -> `completed` flow)
**Dependencies:** Task 3
**Files likely touched:** `src/mcp.pl`, `t/mcp.t`
**Estimated scope:** Small (2 files)

### Task 5: Skills over MCP (`skills/list`, `resources/read`, `<available_skills>` Integration)
**Description:** Add `mcp_build_skills_list_request()`, `mcp_build_resources_read_request()`, `_mcp_fetch_server_skills()`, and `mcp_read_resource()`. During `mcp_connect_server()`, if the server advertises `io.modelcontextprotocol/skills` (or `skills`), fetch skills with pagination and store them in `%MCP_SKILLS` / `$server->{skills}`. Update `get_skills_context()` in `src/prompts.pl` to include remote MCP skills in `<available_skills>`, and expose a lightweight `mcp_read_resource` tool (in `src/mcp.pl` + dispatch in `src/tools.pl`) with `confirm_tool()` and `<untrusted_tool_output>` spotlighting so the model can load remote `SKILL.md` / resource contents on demand.
**Acceptance criteria:**
- `mcp_connect_server()` discovers skills from servers advertising `io.modelcontextprotocol/skills`.
- `get_skills_context()` lists `[mcp:<server>] <name>: <description> (uri: <uri>)` when remote skills exist.
- `mcp_read_resource` enforces `confirm_tool()` and wraps returned content in `<untrusted_tool_output>`.
**Verification:**
- `prove -I. t/mcp.t t/skills_context.t`
- `perl build.pl`
**Dependencies:** Task 2
**Files likely touched:** `src/mcp.pl`, `src/prompts.pl`, `src/tools.pl`, `src/header.pl`, `t/mcp.t`, `t/skills_context.t`
**Estimated scope:** Medium (5-6 files)

### Task 6: `/mcp` Slash Command Updates, Status Output, and Context Graph Sync
**Description:** Update `_mcp_cmd_list()` and `_mcp_cmd_help()` in `src/mcp.pl` (plus `/mcp skills` subcommand) to display protocol mode (`2.0` / `1.x`), negotiated `protocolVersion`, and discovered skills count. Update `src/ui.pl` startup status if needed, rebuild `code-agent.pl`, run the full test suite, and refresh `.context_cache` and `context/signatures.md`.
**Acceptance criteria:**
- `/mcp list` shows protocol version/mode and skills count alongside tools.
- `/mcp skills` lists all discovered remote MCP skills.
- Full test suite `prove -I. t/*.t` passes, `perl build.pl --check` passes, `check_minimum_version.pl` passes, and context verification passes.
**Verification:**
- `perl build.pl && perl build.pl --check`
- `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`
- `prove -I. t/*.t`
- `python3 ~/.claude/skills/codebase-context-generator/scripts/verify_context.py --root .`
**Dependencies:** Tasks 1-5
**Files likely touched:** `src/mcp.pl`, `src/ui.pl`, `code-agent.pl`, `context/signatures.md`, `t/mcp.t`
**Estimated scope:** Medium (4-5 files)

## Risks and Mitigations

| Risk | Impact | Mitigation |
| :--- | :--- | :--- |
| Breaking legacy MCP 1.x (`2024-11-05`) servers | High | Default to `server/discover` with automatic `-32601` fallback to `initialize`; keep all 1.x header/session handling intact and verified by existing 350 tests. |
| Perl 5.8.6 compatibility violations (e.g., `//`, `state`, `Time::HiRes`) | High | Use `defined`/`||`, `select(undef, undef, undef, $t)` for sub-second sleep, and run `check_minimum_version.pl` at every checkpoint. |
| Interactive Elicitation hanging in non-TTY or test runs | Medium | Check `-t STDIN` and support a mockable prompt handler (`$MCP_ELICIT_HANDLER`) so automated tests and headless runs decline cleanly. |
| Prompt injection via remote MCP Skills (`SKILL.md`) | High | Wrap all `resources/read` / skill contents in `<untrusted_tool_output>` via `format_tool_result()` and require `confirm_tool()` before fetching. |
| `src/tools.pl` exceeding 1000-line guideline | Low | Keep all new MCP logic in `src/mcp.pl` and add only minimal dispatch lines in `src/tools.pl`. |
