# System Architecture

## High-Level Overview

`ppc-code-ai-agent` is a lightweight (~9–15 MB RAM), portable, environment-aware CLI coding agent designed to run across constrained and legacy Unix systems — including vintage PowerPC Macs (Mac OS X 10.4 Tiger / 10.5 Leopard), minimal and legacy Linux distributions (Alpine Linux, antiX, Tiny Core, Debian Minimal, Puppy Linux, Raspberry Pi), and modern macOS/Linux. Rather than relying on heavy Node.js, Electron, or Python runtimes, the local agent loop, file/shell tooling, and sub-agent orchestration operate in a single zero-CPAN pure-Perl script while LLM inference runs remotely (Anthropic Claude, Google Gemini, or a LAN OpenAI-compatible server). Through [`src/system_info.pl`](../src/system_info.pl), the agent detects host OS, machine model, CPU, RAM, shell (Bash), and Perl/Python capabilities (`~/.code-agent/system.info`, `/sysinfo`) and dynamically synthesizes `<system_environment>` prompt rules (including TLS/`curl` usage) so generated commands and code match the target machine.

Mac OS X 10.4 Tiger (Perl 5.8.6) serves as the strict compatibility floor for the entire codebase: because Tiger lacks modern TLS 1.2/1.3 ciphers in its native OpenSSL/`curl` and has no modern CPAN toolchain or Python 3, maintaining zero CPAN dependencies, an embedded pure-Perl JSON engine (`MiniJSON`), and a bundled static PowerPC `curl` + `cacert.pem` (while using system `curl` on modern macOS and Linux) guarantees portability down to the most constrained environments while exposing autonomous tool use with explicit user confirmation.

```mermaid
graph TD
    User["User Terminal"] --> LineEditor["Interactive Line Editor<br/>(read_line_interactive / ANSI VT100)"]
    LineEditor --> Loop["Agent Conversation Loop<br/>(History, Context, Provider Switch)"]
    
    subgraph ProviderAdapters["Multi-Provider Translation Layer"]
        Loop --> AdapterSelect{"Active Provider"}
        AdapterSelect -->|Anthropic| ClaudeBuild["build_request_anthropic()"]
        AdapterSelect -->|Gemini| GeminiBuild["build_request_gemini()"]
        AdapterSelect -->|OpenAI / Local| OpenAIBuild["build_request_openai()"]
    end
    
    ClaudeBuild --> JSONEncode["MiniJSON::encode()"]
    GeminiBuild --> JSONEncode
    OpenAIBuild --> JSONEncode
    
    JSONEncode --> Transport["call_api()<br/>(Bundled PowerPC curl + cacert.pem)"]
    Transport --> Cloud["API Endpoints<br/>(api.anthropic.com / generativelanguage.googleapis.com / LAN LLM)"]
    Cloud --> Transport
    
    Transport --> JSONDecode["MiniJSON::decode()"]
    JSONDecode --> RespParse["parse_response()"]
    
    RespParse --> ModelDecision{"Response Type"}
    ModelDecision -->|Text Reply| Output["Streaming Markdown to Terminal"]
    ModelDecision -->|Tool Use Call| ToolExec["run_tool()"]
    
    subgraph Tools["Agent Tools"]
        ToolExec --> ToolConfirm{"confirm_tool()<br/>($AUTO_MODE / /auto /manual)"}
        ToolConfirm -->|Approved / Auto| TF1["read_file"]
        ToolConfirm -->|Approved / Auto| TF2["write_file"]
        ToolConfirm -->|Approved / Auto| TF3["edit_file"]
        ToolConfirm -->|Approved / Auto| TF4["list_dir"]
        ToolConfirm -->|Approved / Auto| TF5["grep"]
        ToolConfirm -->|Approved / Auto| TF6["glob"]
        ToolConfirm -->|Approved / Auto| TF7["run_shell"]
        ToolConfirm -->|Approved / Auto| TF8["fetch_url"]
        ToolConfirm -->|Approved / Auto| TF9["invoke_subagent<br/>(plan / build)"]
        ToolConfirm -->|Approved / Auto| TF10["mcp__&lt;server&gt;__&lt;tool&gt;"]
    end
    
    TF1 --> Loop
    TF2 --> Loop
    TF3 --> Loop
    TF4 --> Loop
    TF5 --> Loop
    TF6 --> Loop
    TF7 --> Loop
    TF8 --> Loop
    TF9 --> Loop
    TF10 --> Loop
```

## Subsystems & Layers

### 1. Presentation & Terminal I/O Layer
- **Location**: [`code-agent.pl`](../code-agent.pl) (Lines 890–1494)
- **Responsibilities**:
  - Raw terminal management using `stty raw -echo` and `stty cooked`.
  - ANSI / VT100 escape sequence handling (cursor position queries `\e[6n`, arrow keys, home/end, backspace).
  - Terminal size detection via `_probe_terminal_size` and `_query_cursor_pos`.
  - Multibyte UTF-8 input handling avoiding Perl 5.8.6 buffering bugs.
  - History tracking and prompt rendering.

### 2. Multi-Provider & Serialization Layer
- **Location**: [`code-agent.pl`](../code-agent.pl) (Lines 52–106, 134–270, 345–640)
- **Responsibilities**:
  - `MiniJSON`: Zero-dependency recursive descent JSON parser and serializer.
  - Environment & credential management: `load_env_file()` loads `~/.code-agent/env` without overriding existing `%ENV` variables. Legacy `~/.code-agent-env` and `~/.claude-agent-env` files are migrated on installation.
  - Provider configurations for **Anthropic** (`claude-sonnet-4-5-20250929`), **Gemini** (`gemini-3.5-flash-lite`), and **OpenAI-compatible** local endpoints (e.g. Ollama, llama.cpp on LAN).
  - Runtime provider switching via slash commands (`/claude`, `/gemini`, `/openai`).
  - Request schema translation between Anthropic's messages/tools format, Gemini's contents/functionDeclarations, and OpenAI's chat/completions format.

### 3. Network Transport Layer
- **Location**: [`code-agent.pl`](../code-agent.pl) (Lines 272–344), [`curl`](../curl), [`cacert.pem`](../cacert.pem)
- **Responsibilities**:
  - Execution of `$CODE_CURL` / `$CLAUDE_CURL` (`~/.code-agent/toolchain/bin/curl`, `/usr/local/code-toolchain/bin/curl`, or bundled `./curl`).
  - Strict certificate verification using bundled Mozilla `cacert.pem` (via `CODE_CACERT` / `CLAUDE_CACERT`).
  - Payload streaming and response capture via temporary files or pipes.
  - Automatic retry mechanism (`call_api` wrapping `_call_api_once`) that retries failed or transient HTTP/JSON/provider API calls up to 3 times (`CODE_MAX_RETRIES` / `CLAUDE_MAX_RETRIES`, default `3`) with a 5-second interval (`CODE_RETRY_DELAY` / `CLAUDE_RETRY_DELAY`, default `5`).

### 4. Autonomous Tool Execution & Safety Layer
- **Location**: [`code-agent.pl`](../code-agent.pl), [`src/tools.pl`](../src/tools.pl), [`src/subagents.pl`](../src/subagents.pl)
- **Responsibilities**:
  - `read_file`: Reads file content in UTF-8, with optional 1-based inclusive `start_line` and `end_line` line slicing and bounds clamping.
  - `write_file`: Overwrites whole file content on local disk with permission checked via `confirm_tool()`.
  - `edit_file`: Replaces exact string occurrences (`old_string` -> `new_string`), requiring uniqueness unless `replace_all` is true and preserving CRLF line endings (with backward-compatible `start_line`/`end_line` fallback), with permission checked via `confirm_tool()`.
  - `list_dir`: Scans directory entries excluding `.` and `..`.
  - `grep`: Searches file contents using pure-Perl regular expressions with 1-based line numbers (`path:line:content`), optional glob/extension filtering (`glob`), case sensitivity toggle (`case_sensitive`), and configurable match limits (`max_matches`, default 50). Runs in-process with `File::Find`—zero shell fork overhead; available in both main agent and read-only `plan` subagents.
  - `glob`: Discovers files matching wildcard patterns (`**/*.pl`, `*.txt`, etc.) across recursive directory structures. Pure Perl with zero shell fork overhead; available in both main agent and read-only `plan` subagents.
  - `run_shell`: Executes shell commands with process group isolation, configurable timeouts (`CODE_SHELL_TIMEOUT`, `CLAUDE_SHELL_TIMEOUT`, `SHELL_TIMEOUT`, or `timeout` param, default 30s) and strict output capture caps (`CODE_SHELL_MAX_OUTPUT`, `CLAUDE_SHELL_MAX_OUTPUT`, `SHELL_MAX_OUTPUT`, or `max_output` param, default 8KB) to prevent runaway processes and out-of-memory errors on vintage Macs. Permission checked via `confirm_tool()`.
  - `fetch_url`: Downloads web pages or API endpoints over TLS 1.2/1.3 using bundled `curl` and `cacert.pem`, with strict URL scheme validation (`http://`, `https://`), user confirmation via `confirm_tool()`, and 32KB output truncation cap (`CODE_FETCH_MAX_OUTPUT`, `CLAUDE_FETCH_MAX_OUTPUT`, `FETCH_MAX_OUTPUT`, or `max_bytes` param).
  - `invoke_subagent`: Delegates specialized tasks to an isolated sub-agent loop (up to 50 turns) with turn countdown tracking and optional custom `model` override (via `src/subagents.pl`), supporting `plan` (strictly read-only `read_file`, `list_dir`, `grep`, and `glob`) and `build` (full implementation tools, including remote MCP tools).
  - MCP Tools: Dispatched through `mcp_execute_tool()` when tool name matches the MCP registry, prompting `confirm_tool("Call local MCP tool '$tool_name'?")` for stdio servers or `confirm_tool("Call remote MCP tool '$tool_name'?")` for HTTP servers in manual mode and executing immediately in auto mode.
  - Prompt Injection Defense: `format_tool_result()` encloses outputs from untrusted-data tools (`read_file`, `list_dir`, `grep`, `glob`, `run_shell`, `fetch_url`, `invoke_subagent`, and all remote MCP tools) in `<untrusted_tool_output tool="$name">...</untrusted_tool_output>` fences after escaping closing tags.
  - `confirm_tool($prompt)`: Permission wrapper that returns `1` immediately when `$AUTO_MODE` is active; delegates to interactive `confirm($prompt)` when manual mode is active (prefixed with `[Sub-agent: $type]` when invoked under a sub-agent).
  - `handle_auto_command($out_fh)` & `handle_manual_command($out_fh)`: Slash command handlers (`/auto`, `/manual`) toggling `$AUTO_MODE`.
  - `get_auto_mode()` & `set_auto_mode($val)`: Encapsulated accessors for `$AUTO_MODE`.

### 5. Session Management & Persistence Layer
- **Location**: [`code-agent.pl`](../code-agent.pl), [`src/session_store.pl`](../src/session_store.pl), [`src/session.pl`](../src/session.pl), [`src/sessions_menu.pl`](../src/sessions_menu.pl), [`src/ui.pl`](../src/ui.pl)
- **Responsibilities**:
  - `$CURRENT_SESSION`: Package-level session state holding `id`, `title`, `title_attempted`, `cwd`, `created_at`, `updated_at`, `provider`, `model`, `messages` arrayref, and `stats`.
  - `generate_session_id()`: Generates short human-friendly session IDs (`MMDD-XXXX`, e.g. `1128-a1b2`) combining date prefix and random hex suffix, verifying uniqueness against disk.
  - **Persistent Storage Subsystem (`src/session_store.pl`)**: Serializes sessions to `~/.code-agent/sessions/<id>.json` using atomic temporary file writes (`atomic_write_file`) with strict `0600` permissions. Maintains a fast metadata cache in `index.json`, automatically rebuilt via `rebuild_sessions_index()` if corrupt or missing. Automatically enforces retention limits (`CODE_MAX_SESSIONS` / `CLAUDE_MAX_SESSIONS`, default `100`), pruning oldest sessions by `updated_at`. Resolves exact IDs and case-insensitive unique prefixes via `resolve_session_id()`.
  - **Automatic Saving & Titling**: Saves session state automatically after each assistant turn and upon exit. Generates a concise (< 25 char) title via LLM (`generate_and_set_session_title`) after the first turn, falling back to sanitized user prompt if offline or disabled via `CODE_SESSION_AUTO_TITLE=0` (or `CLAUDE_SESSION_AUTO_TITLE=0`).
  - **Interactive Browser & Commands (`src/sessions_menu.pl`, `src/session.pl`)**:
    - `/sessions`: Interactive arrow-key / digit-jump menu browsing recent sessions for current directory (non-TTY fallback supported).
    - `/sessions all`: Browse recent sessions across all working directories.
    - `/session <id>`: Switch directly to session by exact ID or prefix, triggering context reload and resume summary.
    - `/session delete <id>`: Deletes saved session file and updates `index.json`.
    - `/new`: Archives and saves current session, initializes a clean session, and resets turn context.
  - **Resume Context Formatting**: `format_session_resume_summary()` in `src/ui.pl` displays session title, timestamps, message counts, and the last two interaction turns on resume.
  - **Token Budgeting & Compaction**: `compact_session_history()` and `auto_compact_session_if_needed()` truncate older tool outputs (> 4 user turns back, or exceeding character/turn thresholds) while strictly preserving `tool_use_id` / `tool_result` pair consistency.

### 6. Model Context Protocol (MCP) Client Layer (Local Stdio & Remote HTTP)
- **Location**: [`code-agent.pl`](../code-agent.pl), [`src/mcp_config.pl`](../src/mcp_config.pl), [`src/mcp_protocol.pl`](../src/mcp_protocol.pl), [`src/mcp_transport.pl`](../src/mcp_transport.pl), [`src/mcp_stdio.pl`](../src/mcp_stdio.pl), [`src/mcp_client.pl`](../src/mcp_client.pl), [`src/mcp_exec.pl`](../src/mcp_exec.pl), [`src/mcp.pl`](../src/mcp.pl)
- **Responsibilities**:
  - **Protocol Engine (`src/mcp_protocol.pl`)**: Pure Perl 5.8.6 JSON-RPC 2.0 message builder and parser (`mcp_build_request`, `mcp_build_notification`, `mcp_build_meta`, `mcp_parse_response`). Supports MCP 2.0 (`2026-07-28`) stateless `_meta` injection alongside MCP 1.x (`2024-11-05`) compatibility, and normalizes tool definitions (`inputSchema` to `input_schema`) for Anthropic, Gemini, and OpenAI request adapters.
  - **Transport Dispatch (`src/mcp_transport.pl`, `src/mcp_stdio.pl`)**: `mcp_transport_send()` routes `stdio` servers to `mcp_stdio_send()` and `http` servers to `mcp_http_post()`.
    - **HTTP Transport (`mcp_http_post`)**: Executes requests via `$CURL` and `$CACERT` using temporary curl config files (`-K`, permissions `0600`) to protect API keys and tokens from process inspection (`ps`). Sends `MCP-Protocol-Version` headers in 2.0 mode, tracks `mcp-session-id` headers when returned, and enforces a 20-second timeout.
    - **Local Stdio Transport (`src/mcp_stdio.pl`)**: `mcp_stdio_spawn()` launches local command servers via `pipe()`/`fork()`/`POSIX::setsid()`/list-form `exec()` with optional `env` overrides and `cwd`. `mcp_stdio_send()` communicates via newline-delimited JSON-RPC 2.0 over STDIN/STDOUT using non-blocking 4-arg `select()` + `sysread()`/`syswrite()` with `$MCP_TIMEOUT`, `check_interrupt()`, `SIGPIPE` protection, bounded `STDERR` draining, and interleaved notification/`ping`/`elicitation/create` handling. `mcp_stdio_close()` and a PID-guarded `END` block (`_stdio_owner_pid == $$`) cleanly terminate and reap child process groups.
  - **Server Lifecycle, Tasks, Elicitation & Skills (`src/mcp_config.pl`, `src/mcp_client.pl`, `src/mcp_exec.pl`)**: Discovers HTTP (`url`/`endpoint`) and local stdio (`command`, `args`, `env`, `cwd`) servers from `~/.code-agent/mcp.json`, `./mcp_servers.json`, or environment variables (`CODE_MCP_CONFIG` / `CLAUDE_MCP_CONFIG`, `CODE_MCP_SERVERS` / `CLAUDE_MCP_SERVERS`). Uses `initialize` -> `notifications/initialized` directly for stdio servers (unless `protocol_version` is `2026-07-28`) and `server/discover` with automatic 1.x fallback for HTTP servers, namespaces tools as `mcp__<server>__<name>`, polls async `io.modelcontextprotocol/tasks` handles (`tasks/get`, `tasks/cancel`, `CODE_MCP_TASK_TIMEOUT`), handles `form`/`url` elicitation (`tasks/update`), discovers `skills/list` resources (`%MCP_SKILLS`, `mcp_read_resource`), and cleans up all active servers via `mcp_disconnect_all()` on exit.
  - **Runtime Management Command (`src/mcp.pl`)**: `handle_mcp_command()` provides the interactive `/mcp` slash command (`/mcp list`, `/mcp add <name> <url> [headers]`, `/mcp add <name> [--env KEY=VAL ...] [--cwd PATH] [--] <command> [args...]`, `/mcp remove <name>`, `/mcp refresh`, `/mcp skills`).

### 7. System Information & Dynamic Environment Prompt Layer
- **Location**: [`code-agent.pl`](../code-agent.pl), [`src/system_info.pl`](../src/system_info.pl), [`src/prompts.pl`](../src/prompts.pl), [`scripts/detect_system_info.pl`](../scripts/detect_system_info.pl)
- **Responsibilities**:
  - **Hardware & Software Detection**: Discovers OS (Darwin release, marketing name, build, or Linux distribution), Host machine, CPU architecture and core count, physical RAM, Bash version, Perl version, and installed Python runtimes.
  - **Environment Profile Persistence**: Reads and writes structured key-value profiles at `~/.code-agent/system.info` (override via `CODE_SYSTEM_INFO_FILE` / `CLAUDE_SYSTEM_INFO_FILE`) with atomic rename and `0644` permissions.
  - **ASCII Presentation**: Formats detected parameters into an 80-column box-drawing ASCII table for installer feedback and the interactive `/sysinfo` (alias `/system`) REPL command.
  - **Dynamic Prompt Synthesis**: Generates targeted XML `<system_environment>` rules customized to host OS, Bash capabilities, Python versions, and TLS curl syntax, dynamically injecting them into both primary agent and subagent prompts while maintaining fallback guarantees to default PowerPC Tiger `<tiger_env>` configurations.

### 8. Build & Modular Assembly Layer
- **Location**: [`build.pl`](../build.pl), [`src/`](../src/), [`Install.command`](../Install.command), [`modern-install.command`](../modern-install.command)
- **Responsibilities**:
  - Modular decomposition of the monolithic codebase into 18 focused modules in `src/` (`header.pl`, `system_info.pl`, `prompts.pl`, `json.pl`, `transport.pl`, `providers.pl`, `models_menu.pl`, `session_store.pl`, `session.pl`, `sessions_menu.pl`, `hooks.pl`, `tools.pl`, `subagents.pl`, `mcp.pl`, `terminal.pl`, `markdown.pl`, `ui.pl`, `main.pl`).
  - `build.pl`: Pure Perl 5.8.6 manifest-driven assembly script concatenating `src/*.pl` into the single-file distribution executable `code-agent.pl`, applying `chmod 0755`, and verifying syntax (`perl -c`).
  - Supports `--check` for CI/CD synchronization checks, and custom `--src-dir` and `--output` paths.
  - `Install.command`: Integrates automated `perl build.pl` rebuild when `build.pl` and `src/` are detected before deploying to `$BUILD_DIR/code-agent.pl` on PowerPC Tiger.
  - `modern-install.command`: Automates modern macOS / Linux deployment utilizing system curl, perl, and shell profile path configuration.

### 9. Lifecycle Hooks Layer
- **Location**: [`src/hooks.pl`](../src/hooks.pl), with thin call sites in [`src/tools.pl`](../src/tools.pl) (`run_tool`), [`src/main.pl`](../src/main.pl) (startup, REPL, exit), [`src/session.pl`](../src/session.pl) (`/new`, `/session`, delete) and [`src/prompts.pl`](../src/prompts.pl) (session-start context)
- **Responsibilities**:
  - Runs optional user scripts `~/.code-agent/hooks/<event>.pl` (`CODE_HOOKS_DIR`) as `perl <script>` in a forked child (own process group) with a JSON payload on stdin; stdout/stderr/stdin go through private temp files that are always removed. Missing file = silent skip, no fork. `CODE_HOOKS=0` is the kill switch (any other value is enabled); `CODE_AGENT_IN_HOOK` is the recursion guard.
  - Events and capability tiers (`%HOOK_TIERS`): `pre-tool-use` (block, `updatedInput`), `user-prompt-submit` (block, `additionalContext`), `post-tool-use` (`updatedResult`, `additionalContext`; exit 2 becomes feedback, not a block), `session-start` (`additionalContext` only), `session-end` (no effect). Session-start sources: `startup|resume|new|switch`; session-end reasons: `exit|new|switch|delete` (deleting the current session fires `session-end('delete')` then `session-start('new')`). Sub-agents never fire session hooks.
  - Fail-open: crash, exit other than 0/2, timeout, invalid JSON, oversized output or unsafe file produces a `[hook:<event>]` warning and the agent proceeds.
  - Safety (`hook_path_is_safe`): regular file, not a symlink, owned by the current user, not group/world-writable, same for its directory.
  - Limits: `CODE_HOOK_TIMEOUT` (default 10s; a timeout kills the whole process group, but grandchildren left by a normally exiting hook are not killed); stdout cap 64 KB and stderr cap 8 KB enforced on read; injected context capped at 8 KB with closing fence tags neutralized.
  - Entry points: `hook_pre_tool_use`, `hook_post_tool_use`, `hook_user_prompt_submit`, `hook_session_start`, `hook_session_end`, all built on `run_hook`.
  - The displayed tool call and saved transcript show the tool input the model sent, not the `pre-tool-use` rewrite.
  - Examples (best-effort, not a sandbox) live in [`examples/hooks/`](../examples/hooks/).

## Data Flow & Lifecycle

1. **User Input**: The user enters a prompt at `User> `. Characters are read one-by-one in raw mode, handling VT100 control codes and UTF-8 multibyte sequences.
2. **Context Assembly**: The prompt is appended to `$CURRENT_SESSION->{messages}` (managed by the session subsystem). Typing `/new` triggers `handle_new_command()`, archiving the old session and resetting `$CURRENT_SESSION` with a clean history without restarting the agent.
3. **Request Serialization**: `build_request()` translates `$CURRENT_SESSION->{messages}`, available `@TOOLS`, and the effective system prompt (composed dynamically from detected host environment info, base prompt templates, and discovered `AGENTS.md` instructions via `get_effective_system_prompt()`) into the appropriate provider format and encodes it with `MiniJSON::encode()`.
4. **Transport**: `call_api()` spawns `curl` with `--cacert cacert.pem` to POST the payload to the provider endpoint over TLS 1.2/1.3.
5. **Response Parsing**: The returned JSON is parsed with `MiniJSON::decode()` and normalized by `parse_response()` into text blocks or `tool_use` events.
6. **Execution / Feedback**:
   - If text: Streamed incrementally to STDOUT via SSE (`call_api_stream()` + `create_stream_parser()` + `create_markdown_stream()`), or printed directly via `render_markdown()` when `CODE_STREAM=0`.
   - If `tool_use`: Dispatched to `run_tool()`. Actions with side effects check `confirm_tool()`, which requires interactive `[y/N]` confirmation in manual mode (`/manual`) or executes immediately in autonomous mode (`/auto`). The tool result is wrapped into a `tool_result` message and re-submitted to the API loop until a final text response is produced.
