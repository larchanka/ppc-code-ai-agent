# PPCodeAgent

<p align="center">
  <img src="assets/logo.svg" alt="PPCodeAgent Mascot Logo" width="120" height="120">
  <br>
  <b>Lightweight, Portable, Environment-Aware AI Coding Agent</b>
  <br>
  <i>Lightweight. Portable. Environment-aware. — Modern AI. Vintage Hardware. Minimal Footprint.</i>
  <br>
  <sub>A modern AI coding agent that doesn't need a modern computer.</sub>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Footprint-~9--15%20MB%20RAM-brightgreen.svg" alt="Footprint ~9-15 MB RAM">
  <img src="https://img.shields.io/badge/Platform-PowerPC%20%7C%20Minimal%20Linux%20%7C%20macOS-orange.svg" alt="Portable Platforms">
  <img src="https://img.shields.io/badge/Language-Perl%205.8.6%20(Pure)-blue.svg" alt="Perl 5.8.6">
  <img src="https://img.shields.io/badge/Dependencies-Zero%20CPAN-purple.svg" alt="Zero CPAN Dependencies">
  <img src="https://img.shields.io/badge/Network-TLS%201.2%20%7C%201.3-red.svg" alt="TLS 1.2 / 1.3">
  <img src="https://img.shields.io/badge/License-MIT-lightgrey.svg" alt="MIT License">
</p>

<p align="center">
  <img src="assets/screenshots/start-screen.svg" alt="PPCodeAgent Start Screen" width="760">
</p>

```text
█·█·█  PPCodeAgent v1.4.20
 ▀ ▀   AI everywhere

 [gemini / gemini-2.5-flash]  mode: manual
 Type /help for commands, /models to switch model.

User> Inspect codebase structure and summarize core modules
Agent> I'll delegate this survey to a read-only plan sub-agent.

  ┌── [Sub-agent: plan] Inspect codebase structure
  │ [Turn 1/50] list_dir       src
  │ [Turn 2/50] read_file      src/header.pl   L1-40
  └── [Sub-agent: plan] Completed in 2 turn(s)

The codebase contains 18 modular Perl 5.8.6 source components in `src/`, compiled
by `build.pl` into a standalone, zero-dependency distribution agent.
```

---

## 📖 Overview

**PPCodeAgent** is a **lightweight, portable, environment-aware AI coding agent** — *"a modern AI coding agent that doesn't need a modern computer."* Built in 100% pure **Perl 5.8.6** with **zero CPAN dependencies**, it runs inside a **~9–15 MB RAM** process across constrained and legacy Unix systems: from vintage **PowerPC Macs (Mac OS X 10.4 Tiger / 10.5 Leopard)** to **minimal and legacy Linux distributions** (Alpine Linux, antiX, Tiny Core, Debian Minimal, Puppy Linux, Raspberry Pi) as well as **modern macOS and Linux**.

Most modern AI coding agents assume multi-gigabyte RAM budgets and heavy Node.js, Electron, or Python runtimes — and generate code blindly assuming modern bash, GNU utilities, and Python 3. **PPCodeAgent takes a different path:** instead of competing on feature sprawl, it differentiates on **minimal footprint**, **cross-architecture portability**, and **host environment awareness**.

> **Flagship Proof Point — Built on a PowerPC G4**: PPCodeAgent isn't a toy demo. On a real **PowerPC G4 running Mac OS X Leopard**, PPCodeAgent orchestrated autonomous sub-agents to design, implement, and debug an entire playable game end-to-end.

**Honest Resource Model**: LLM inference runs remotely — via **Anthropic Claude**, **Google Gemini**, or a LAN OpenAI-compatible server (**Ollama**, `llama.cpp`, LocalAI) — while the local agent loop, file I/O, Git/shell tooling, and sub-agent orchestration stay inside a **~9–15 MB Perl process**. (Child processes spawned by `run_shell` and external/local or remote MCP servers use memory independently of the main agent process.)

**What makes PPCodeAgent run anywhere:**
- **Minimal Footprint (~9–15 MB RAM) & Zero CPAN Dependencies**: 100% pure Perl standard library targeting **Perl 5.8.6** (stock Mac OS X 10.4 Tiger) as its strict compatibility floor — no Node.js, Python 3, Rust, compilers, or package managers required.
- **Environment-Aware Code Generation (`system.info` / `/sysinfo`)**: Automatically detects the host OS, CPU, RAM, shell version (Bash vs older Bash 2.05b, BSD vs GNU userland), HTTPS `curl` capabilities, and installed Perl/Python runtimes. It persists the profile to `~/.code-agent/system.info`, injects dynamic `<system_environment>` rules into the system prompt, and displays the summary via `/sysinfo` — so generated scripts and commands actually run on the target machine.
- **Embedded `MiniJSON` Engine**: Built-in recursive-descent JSON parser and encoder with UTF-16 surrogate pair decoding (`\uD800..\uDBFF\uDC00..\uDFFF`), CRLF line endings, and JSON edge-case hardening without external CPAN modules.
- **Modern TLS Everywhere**: Uses system `curl` on modern macOS and Linux, and bundles a prebuilt, statically-linked PowerPC `curl` binary (OpenSSL 1.0.2u, **TLS 1.2 & TLS 1.3**) plus a current Mozilla `cacert.pem` bundle so vintage Tiger/Leopard Macs connect cleanly to modern HTTPS APIs.
- **Multi-Provider AI**: Connects to **Anthropic Claude**, **Google Gemini** (with a free tier requiring no credit card), or **Local OpenAI-compatible models** (Ollama, `llama.cpp`, LocalAI on your LAN) with interactive runtime switching (`/claude`, `/gemini`, `/openai`, `/local`), endpoint normalization, and persistent config in `~/.code-agent/env`.
- **Context & Token Budgeting**: Bounded context management with automatic and manual `/compact` tool output compaction, preserving strict `tool_use`/`tool_result` ID pairs while keeping pure-Perl JSON processing fast on constrained CPUs.
- **Automated Perl 5.8.6 CI Enforcement**: Continuous integration enforces strict Perl 5.8.6 syntax compatibility across every commit using `scripts/check_minimum_version.pl` and GitHub Actions.
- **Agentic Tool Execution & MCP (Local Stdio + Remote HTTP)**: Autonomously inspects directories, searches files in-process (`grep`/`glob`), reads and edits code, runs shell commands with timeout/memory caps, fetches URLs, and connects to both **local stdio** command servers (`command`, `args`, `env`, `cwd`) and **remote HTTP** Model Context Protocol (MCP 2.0 `2026-07-28` with automatic `1.x` fallback, async tasks, interactive elicitation, and remote skills) servers.
- **Custom Instructions & Skills Discovery**: Automatically loads global (`~/.agents/AGENTS.md`) and project (`./AGENTS.md`) instructions, plus indexes global (`~/.agents/skills/<name>/SKILL.md`) and project (`./.agents/skills/<name>/SKILL.md`) skills via bounded 4 KB frontmatter scanning for lazy on-demand loading via `read_file`.
- **Autonomous Sub-Agents**: Delegates complex tasks to specialized sub-agents with isolated conversation contexts (`plan` for read-only exploration and `build` for implementation), preserving context tokens and displaying progress in an indented tree view.
- **Automatic LLM Call Retries**: Resilient transport layer that automatically retries failed or transient LLM API calls up to **3 retries** with a **5-second** delay between attempts (configurable via `CODE_MAX_RETRIES` and `CODE_RETRY_DELAY`, with backward-compatible fallback to `CLAUDE_*`).
- **Safety Modes & Persistent Sessions**: Switch between **Manual Mode** (`/manual`, requiring confirmation for disk writes, shell commands, and MCP calls) and **Autonomous Mode** (`/auto`), with automatic session saving, LLM auto-titling, `/sessions` switcher, and `/new` resets.
- **80-Column Terminal UX, Real-Time Streaming & Double-`Esc` Interrupt**: Built-in VT100 line editor with history navigation, arrow keys, real-time SSE response streaming across Anthropic, Gemini, and OpenAI-compatible endpoints with line-buffered terminal-aware Markdown rendering (configurable via `CODE_STREAM`), and quick double-`Esc` (`Esc` twice within `0.5s`) to interrupt in-flight requests cleanly — tuned for both vintage `Terminal.app` and minimal Linux TTY/SSH sessions.

---

## ⚡ Quick Start (2 Minutes)

No Node.js, Python 3, Xcode, MacPorts, Homebrew, or CPAN setup required. All you need is **Perl 5.8.6+** and **`curl`**.

### Option A: Linux (Minimal / Legacy / Modern) & Modern macOS
1. **Verify `perl` and `curl` are installed**: Most macOS and Linux distributions include them by default. On ultra-minimal images such as **Alpine Linux**, install them first:
   ```bash
   apk add perl curl bash
   ```
   *(Or run `perl code-agent.pl` directly with only `perl` and `curl` — no installer required.)*
2. **Run the installer**:
   ```bash
   ./modern-install.command
   ```

### Option B: PowerPC Mac (Mac OS X 10.4 Tiger / 10.5 Leopard)
1. Copy this repository folder to your PowerPC Mac using a USB drive, local network file share (AFP/SMB), FTP, or Target Disk Mode.
2. In Finder or Terminal, run `Install.command` (deploys the bundled TLS 1.2/1.3 PowerPC `curl` and `cacert.pem`):
   ```bash
   ./Install.command
   ```

### Finish Setup & Start Chatting
Both installers walk you through:
1. Selecting your preferred provider (**Anthropic Claude** or **Google Gemini**).
   > **Tip**: Google Gemini has a free tier with no credit card required at [aistudio.google.com/apikey](https://aistudio.google.com/apikey). Local OpenAI-compatible endpoints (Ollama, `llama.cpp`, LocalAI) can be configured afterward via `/openai` (or `/local`) or `~/.code-agent/env`.
2. Storing your API key securely in `~/.code-agent/env` (`chmod 0600`) and detecting your host environment into `~/.code-agent/system.info`.
3. Installing the CLI wrapper to `~/bin/code` (or `~/bin/code-agent` if VS Code is detected).

Open a fresh terminal window and run:
```bash
code
# or 'code-agent' on systems with VS Code installed
# or directly without installing: perl code-agent.pl
```

### Command-Line Flags

```bash
code                                  # Start an interactive session
code -c                               # Resume most recent session for current directory (or start new)
code --continue                       # Same as -c
code -p 'Explain src/cli.pl'          # Run one prompt non-interactively, print response, save, and exit
code --print='Explain src/cli.pl'     # Same as -p (also supports --print '...')
code -c -p 'Follow up on that'        # Resume latest project session (or start new) and run one prompt
code --session <id>                   # Resume a specific session by ID or unique prefix
```

- **Project-scoped `-c` / `--continue`**: Looks up the most recently updated saved session matching the current working directory (`cwd`). If no session exists for the current directory, it falls back to starting a new session. Cannot be combined with `--session`.
- **One-shot `-p` / `--print`**: Suppresses the startup banner, interactive REPL prompt, and `Goodbye.` footer, prints the assistant response, saves the session, and exits (`0` on success; `1` on empty prompt, blocked hook, API error, or interrupt).
- **Headless tool execution**: `-p` / `--print` preserves `confirm_tool()` safety gating. For automated/non-TTY runs that execute file writes, shell commands, or MCP calls, set `CODE_AUTO_MODE=1` (e.g., `CODE_AUTO_MODE=1 code -p 'Run tests'`).

---

## 🎮 Interactive Slash Commands

While in the agent prompt (`User> `), use these commands at any time:

```text
User> /help

Available commands:
  /new      - Start a new conversation (clears chat history)
  /session  - Switch, delete, or manage sessions (/session <id>, /session delete <id>)
  /sessions - Browse and resume recent sessions (/sessions, /sessions all)
  /models   - View and switch available AI models
  /ctx      - View or set max output tokens per response (e.g. /ctx 64k)
  /compact  - Compact conversation history to free context and memory
  /stats    - View current session statistics (duration, tokens, turns, tools)
  /sysinfo  - View detected hardware & OS environment (alias: /system)
  /claude   - Switch to Anthropic Claude
  /gemini   - Switch to Google Gemini
  /openai   - Switch to OpenAI-compatible endpoint (alias: /local)
  /auto     - Enable auto mode (run tools without confirmation)
  /manual   - Enable manual mode (require tool confirmation)
  /mcp      - Manage local stdio and remote HTTP Model Context Protocol (MCP) servers
  /help     - Show available commands
  exit      - Exit the agent (or Ctrl-D)
```

| Command | Description |
| :--- | :--- |
| `/help` | Display interactive command cheatsheet and usage tips. |
| `/new` | **Start a new conversation**: Clears chat history and resets context window without restarting the agent. |
| `/session [id]` | **Session management**: Switch to or delete a saved session (`/session <id>`, `/session delete <id>`). |
| `/sessions [all]` | **Session switcher**: Interactive full-screen menu to browse and resume recent sessions. |
| `/models` | **Model switcher**: Interactive menu to browse and switch models for active provider. |
| `/model <name>` | Change the active model directly by name (e.g. `/model claude-3-7-sonnet-20250219`). |
| `/compact` | **Compact conversation history**: Truncates verbose older tool outputs while keeping recent turns and strict tool IDs intact, reducing context bloat and speeding up serialization on slow CPUs. |
| `/stats` | **View session statistics**: Inspect live session duration, user/assistant turns, API calls, tokens (input, output, cache), and per-tool usage. |
| `/ctx [tokens]` | **View or set max output tokens**: Inspect current generation limit (default: 16k / 16,384 tokens) or set a new limit for model responses (e.g. `/ctx 65536`, `/ctx 64k`, `/ctx 128k`). |
| `/sysinfo` | **System environment**: View detected hardware and OS environment summary table (alias: `/system`). |
| `/auto` | **Enable Autonomous Mode**: Tools (`write_file`, `edit_file`, `run_shell`) execute without asking for permission. |
| `/manual` | **Enable Manual Mode**: Requires explicit `[y/N]` user confirmation before modifying files or running shell commands. |
| `/claude` | Switch active provider to **Anthropic Claude** (Claude Sonnet 4.5 / 3.7). |
| `/gemini` | Switch active provider to **Google Gemini** (Gemini 2.5 Flash / Flash-Lite). |
| `/openai`, `/local` | Switch active provider to **Local / OpenAI endpoint** (Ollama / LAN LLM). Interactively prompts for base URL (default `http://localhost:11434/v1`) and normalizes/persists config if unset. |
| `/mcp` | **Model Context Protocol**: Manage, inspect, and connect local stdio and remote HTTP MCP servers, tools, and skills (`/mcp list`, `add`, `remove`, `refresh`, `skills`). |
| `/exit`, `/quit` | Exit the agent and return to shell. |

<p align="center">
  <img src="assets/screenshots/models-selection.svg" alt="PPCodeAgent Interactive Model Selection (/models)" width="760">
</p>

<p align="center">
  <img src="assets/screenshots/sessions-example.svg" alt="PPCodeAgent Interactive Sessions Switcher (/sessions)" width="760">
</p>

<p align="center">
  <img src="assets/screenshots/systeminfo-screen.svg" alt="PPCodeAgent System Environment Table (/sysinfo)" width="760">
</p>

### Keyboard Shortcuts

| Shortcut | Context | Action |
| :--- | :--- | :--- |
| **`Esc` × 2** (within `0.5s`) | Active request | Interrupts the current request where it is (stops streaming/API calls, shell/`fetch_url` child processes, MCP tasks, prompts, and sub-agents), pairs pending `tool_use` blocks, saves the session, and returns to `User>`. |
| **`Left` / `Right` Arrow** | `User>` prompt | Moves the cursor character-by-character within the input line (UTF-8 aware). Caret position is shown by the terminal cursor; the editor has no text selection (no highlight). |
| **`Up` / `Down` Arrow** | `User>` prompt / Menus | Cycles command history at `User>`, or moves selection in `/models` and `/sessions` menus. |
| **`Backspace` / `Delete`** | `User>` prompt | Deletes the character before (`Backspace`) or under (`Delete`) the cursor. |
| **`Enter`** | `User>` prompt / Menus | Submits the current input line or confirms the selected menu item. |
| **`Esc`** | Menus / Setup prompts | Cancels `/models`, `/sessions`, or single-line setup/API-key prompts. |
| **`Ctrl-C`** | Prompt / Menus | Cancels the current input or menu, or terminates the process during execution. |
| **`Ctrl-D`** | Empty `User>` prompt | Saves the active session and exits cleanly. |

---

## 🛠️ Agent Tools & Capabilities

PPCodeAgent is equipped with 9 native tools (plus optional local/remote MCP tools) that let it act as an autonomous coding and system assistant on your machine:

- **`read_file`**: Read file contents with automatic UTF-8 decoding, optionally slicing a specific line range via `start_line` and `end_line` (1-based, inclusive).
- **`write_file`**: Create or overwrite files on the filesystem.
- **`edit_file`**: Surgically edit existing files using exact string replacement (`old_string` -> `new_string`), enforcing unique matches by default or replacing all occurrences with `replace_all: true`, while preserving CRLF line endings.
- **`list_dir`**: Browse directories and examine repository structures.
- **`grep`**: Search file contents using pure-Perl regular expressions with 1-based line numbers (`path:line:content`), optional glob/extension filtering (`glob`), case sensitivity toggle (`case_sensitive`), and configurable match limits (`max_matches`, default 50). Runs in-process with `File::Find`—zero shell fork overhead; available in both main agent and read-only `plan` subagents.
- **`glob`**: Discover files matching wildcard patterns (`**/*.pl`, `*.txt`, etc.) across recursive directory structures. Pure Perl with zero shell fork overhead; available in both main agent and read-only `plan` subagents.
- **`run_shell`**: Execute Unix commands in the host shell (`sh`/`bash`) with process-group isolation and configurable timeouts (`CODE_SHELL_TIMEOUT`, `CLAUDE_SHELL_TIMEOUT`, `SHELL_TIMEOUT`, or `timeout` param, default 30s) and strict output capture caps (`CODE_SHELL_MAX_OUTPUT`, `CLAUDE_SHELL_MAX_OUTPUT`, `SHELL_MAX_OUTPUT`, or `max_output` param, default 8KB) to prevent runaway commands from hanging or exhausting RAM on constrained hardware.
- **`fetch_url`**: Fetch web pages and API responses directly using system `curl` or the bundled modern TLS 1.2/1.3 PowerPC `curl` and Mozilla root certificates (`cacert.pem`). Includes strict URL scheme validation (`http://`, `https://`), user confirmation, 32KB output truncation cap (`CODE_FETCH_MAX_OUTPUT`, `CLAUDE_FETCH_MAX_OUTPUT`, or `FETCH_MAX_OUTPUT`, default 32KB), and prompt injection defense fences (`<untrusted_tool_output tool="fetch_url">`).
- **`mcp_read_resource`**: Read MCP resource or skill URIs (`resources/read`) from connected local or remote MCP servers with `confirm_tool()` gating and `<untrusted_tool_output>` spotlighting.
- **`invoke_subagent`**: Delegate complex, multi-turn tasks to an isolated sub-agent (`plan` or `build`) with its own turn budget, conversation history, and optional `model` override (defaults to the main agent's active model).

### Sub-Agent Delegation & Context Isolation

When dealing with large codebases or exploratory analysis, running multiple tool calls in the primary conversation history quickly exhausts token context and increases serialization latency on constrained CPUs. Sub-agents solve this through hierarchical delegation:

1. **Context Isolation**: The sub-agent executes in a completely separate, temporary message session. Only its final summary is returned to the parent agent, keeping the main context clean and fast.
2. **Specialized Roles**:
   - **`plan`**: Strictly **read-only** mode (`read_file`, `list_dir`, `grep`, `glob`). File modification, shell execution, and external web requests are blocked, so it never prompts for destructive confirmation. Perfect for codebase survey and planning.
   - **`build`** (default): Full implementation mode (`read_file`, `write_file`, `edit_file`, `list_dir`, `grep`, `glob`, `run_shell`, `fetch_url`). To prevent runaway recursion, sub-agents cannot invoke further sub-agents.
3. **Custom Model Override**:
   - Pass an optional `model` string to `invoke_subagent` to run a sub-agent on a different model (e.g., a faster/cheaper model for `plan` surveys) while leaving the main agent's active model and endpoint untouched.
   - When `model` is omitted or blank, the sub-agent inherits the main agent's current model.
   - When a custom model is active, the start banner and tool summary display it inline: `[Sub-agent: plan (<model>)]`.
4. **Turn Budget & Loop Safety**:
   - Sub-agents are capped at **50 turns** maximum.
   - In both the initial prompt and every tool result, the remaining turn countdown is injected into the context (`[Turn X of 50. Turns remaining: Y]`), ensuring the sub-agent plans within its budget.
5. **Visual Tree Rendering**:
   Sub-agent actions are visually nested with 2-space indentation and Cyan ANSI connectors:
   ```text
     ┌── [Sub-agent: plan] Inspect codebase structure
     │ [Turn 1/50] list_dir   src
     │ [Turn 2/50] read_file   src/tools.pl   L1-40
     └── [Sub-agent: plan] Completed in 2 turn(s)
   ```
   <p align="center">
     <img src="assets/screenshots/sub-agents.svg" alt="PPCodeAgent Sub-Agent Execution Tree" width="760">
   </p>
6. **Confirmation Transparency**: In manual mode, destructive actions by a build sub-agent are explicitly labeled:
   ```text
   [Confirm] [Sub-agent: build] Edit file 'src/tools.pl' (lines 10-20)?
   Proceed? [y/N]
   ```

### Model Context Protocol (MCP) Servers

PPCodeAgent supports both **local stdio** command servers and **remote HTTP/HTTPS** MCP servers:

- **Configuration (`~/.code-agent/mcp.json`, `./mcp_servers.json`, or `CODE_MCP_CONFIG`)**:
  ```json
  {
    "mcpServers": {
      "filesystem": {
        "command": "npx",
        "args": ["-y", "@modelcontextprotocol/server-filesystem", "/path/to/dir"],
        "env": { "NODE_ENV": "production" },
        "cwd": "/path/to/dir"
      },
      "remote_api": {
        "url": "https://mcp.example.com/mcp",
        "headers": { "Authorization": "Bearer YOUR_TOKEN" }
      }
    }
  }
  ```
- **Interactive Management (`/mcp`)**:
  - `/mcp` or `/mcp list` — Show configured servers, status, transport target (`stdio: <command> <args...> (pid <pid>)` or HTTP URL), tools, and skills.
  - `/mcp add <name> [--env KEY=VAL ...] [--cwd PATH] [--] <command> [args...]` — Add, connect, and persist a local stdio MCP server.
  - `/mcp add <name> <url> [headers]` — Add, connect, and persist a remote HTTP MCP server.
  - `/mcp remove <name>` / `/mcp refresh` / `/mcp skills` — Disconnect and remove a server, reconnect all servers, or list discovered skills.
- **Safety & Lifecycle**:
  - Local stdio servers spawn via `fork`/`exec` without shell interpolation, communicate over newline-delimited JSON-RPC 2.0 with non-blocking `select()` timeouts and `Esc`×2 interrupt support, and are cleanly terminated/reaped on `/mcp remove`, `/mcp refresh`, and agent exit.
  - All MCP tool calls (`mcp__<server>__<tool>`) and `mcp_read_resource` calls require `confirm_tool()` approval in `/manual` mode and wrap outputs in `<untrusted_tool_output>` fences.

### Permission & Safety Model

```
                    [ Agent Tool Request ]
                              │
                    ┌─────────┴─────────┐
                    │  Tool has side    │
                    │  effects? (write, │
                    │  edit, run_shell) │
                    └─────────┬─────────┘
                             / \
                       No   /   \   Yes
                           /     \
             [ Execute Tool ]     [ confirm_tool() ]
                                          │
                            ┌─────────────┴─────────────┐
                            │      Is $AUTO_MODE on?     │
                            └─────────────┬─────────────┘
                                         / \
                                  Yes   /   \   No (/manual)
                                       /     \
                         [ Execute Tool ]     [ Prompt User: "Allow? (y/n)" ]
                                                      │
                                                ┌─────┴─────┐
                                                │ Approved? │
                                                └─────┬─────┘
                                                     / \
                                              Yes   /   \   No
                                                   /     \
                                     [ Execute Tool ]     [ Abort: "Cancelled by user" ]
```

- In **Manual Mode** (`/manual`, default), destructive tools (`write_file`, `edit_file`, `run_shell`) always pause and ask for confirmation:
  ```text
  Tool: write_file path="hello.c"
  Write to file 'hello.c'? (y/n): y
  ```
- In **Autonomous Mode** (`/auto`), tools execute automatically for uninterrupted multi-step workflows.
- Critical operations (such as persisting API keys to disk) **always** require interactive confirmation regardless of mode.

### Session & Context Lifecycle

Conversation state is tracked in a structured in-memory session (`$CURRENT_SESSION`). You can start a fresh conversation at any point:
- Type `/new` at the `User> ` prompt.
- The agent invokes lifecycle hook `archive_session()` and initializes a new session with an empty message list.
- Active AI provider, chosen model, and autonomous mode settings are preserved across session resets.

### Context & Token Budgeting (`/compact`)

On low-power and vintage processors (PowerPC G3/G4/G5, Raspberry Pi, old laptops), pure-Perl JSON re-serialization of large conversation histories with verbose tool outputs can cause noticeable CPU latency. PPCodeAgent solves this with two-tiered compaction:

- **Automatic Compaction**: Before dispatching requests to LLM providers, `auto_compact_session_if_needed()` evaluates conversation volume against configured thresholds (defaults: 100,000 characters or 10 user turns). When exceeded, older tool results are truncated, preserving the initial lines and concluding summary while omitting intermediate lines.
- **Manual Compaction**: Run `/compact` at the prompt anytime to immediately compress older tool results.
- **Schema & ID Integrity**: Unlike naive truncation, the compaction algorithm strictly preserves `tool_use_id` / `tool_result` pairing required by Anthropic Claude and Gemini function calling schemas, preventing API errors caused by mismatched or orphan tool blocks.
- **Configuration**: Fine-tune compaction via `CODE_AUTO_COMPACT` (`1` or `0`), `CODE_COMPACT_THRESHOLD_CHARS` (default: `100000`), and `CODE_COMPACT_THRESHOLD_TURNS` (default: `10`), with automatic fallback to legacy `CLAUDE_*` equivalents.

### Session Statistics & Token Metrics (`/stats`)

Inspect live session health and token economics at any time during an interactive session by running `/stats`:
- **Session Duration & Timestamp**: Track total active conversation lifetime and start time.
- **Turn & Message Activity**: View user turns, assistant responses, total messages in history, and API call count.
- **Multi-Provider Token Usage**: Monitor input, output, and total tokens across Anthropic, Gemini, and OpenAI, including cache read and write tokens when available.
- **Tool Invocations Breakdown**: Live audit of total tool executions with an alphabetical per-tool breakdown and sub-agent invocation count.
- **Compaction Savings**: Track cumulative compaction events and total bytes saved from context optimization.

<p align="center">
  <img src="assets/screenshots/stats-example.svg" alt="PPCodeAgent Session Statistics (/stats)" width="760">
</p>

---

## 🪝 Lifecycle Hooks

Hooks are user-written Perl scripts that PPCodeAgent runs at fixed lifecycle events, so you can block risky tool calls, rewrite tool input or output, screen prompts, inject context, or keep an audit trail. They live in `~/.code-agent/hooks/<event>.pl` (override the directory with `CODE_HOOKS_DIR`). A hook is run as `perl <script>` with a JSON payload on stdin, and it is optional: a missing hook file is a silent skip (one `lstat`, no fork).

### Events

| Event | Fires | Payload keys (besides `event`, `session_id`, `cwd`, `agent_type`, `hook_version`) | What the hook may do |
| :--- | :--- | :--- | :--- |
| `pre-tool-use` | Before a tool runs (main agent and sub-agents; before the manual `confirm_tool` prompt) | `tool_name`, `tool_input` | **Block** the call; **rewrite the input** (`updatedInput`) |
| `user-prompt-submit` | After you type a normal prompt (never for slash commands) | `prompt` | **Block** the prompt; **append context** (`additionalContext`) |
| `post-tool-use` | After a tool returns | `tool_name`, `tool_input`, `tool_result` | **Rewrite** the result (`updatedResult`); **annotate** it (`additionalContext`). Exit 2 becomes feedback appended to the result, not a block |
| `session-start` | `startup`, `resume`, `new`, `switch` | `source` (`startup`\|`resume`\|`new`\|`switch`) | Context injection only (`additionalContext`, added to the system prompt) |
| `session-end` | `exit`, `new`, `switch`, `delete` | `reason` (`exit`\|`new`\|`switch`\|`delete`) | No effect: output and exit code are ignored |

Notes on the session events:
- Session-end reasons are `exit`, `new`, `switch` and `delete`. Deleting the *current* session fires `session-end('delete')` followed by `session-start('new')`.
- Session-start sources are `startup`, `resume`, `new` and `switch`. Every start replaces the context stored by the previous one.
- `session-end('exit')` fires on `exit`, `/exit` and EOF. It is best-effort: Ctrl+C or a killed process is not guaranteed to fire it.
- Sub-agents never fire session hooks. Tool hooks fire for sub-agent tool calls too (`agent_type` tells you which agent).

### Protocol

- **Input**: one JSON object on stdin, e.g. `{"event":"pre-tool-use","session_id":"1128-a1b2","cwd":"/work","agent_type":"main","hook_version":1,"tool_name":"run_shell","tool_input":{"command":"ls"}}`. The environment also carries flat copies: `CODE_AGENT_HOOK_EVENT`, `CODE_AGENT_SESSION_ID`, `CODE_AGENT_CWD`, `CODE_AGENT_TOOL_NAME`, `CODE_AGENT_AGENT_TYPE`, and `CODE_AGENT_IN_HOOK=1`.
- **Exit code**: `0` = proceed; `2` = block (stderr is the reason); any other code = hook error (warning, agent proceeds).
- **Output**: optional JSON object on stdout (empty stdout is fine). `{"decision":"block","reason":"..."}` is the same as exit 2. Other keys depend on the event (table above): `updatedInput` (object, replaces the tool input), `updatedResult` (string), `additionalContext` (string). Keys an event is not allowed to use are ignored with a warning.
- **Blocking semantics per event**: `pre-tool-use` blocks the tool and the model sees `Blocked by pre-tool-use hook: <reason>`; `user-prompt-submit` blocks the prompt (it is not sent); `post-tool-use` cannot block, so exit 2 / `decision:block` text is appended to the result as `[post-tool-use hook feedback]`; `session-start` and `session-end` cannot block (warning only).
- **Injected context** is sanitized (closing `</untrusted_tool_output>` / `</hook_context>` tags are neutralized) and capped at 8 KB.
- **Displayed vs. executed input**: the tool-call line shown in the terminal and the saved session transcript show the tool input the *model sent*, not the input rewritten by a `pre-tool-use` hook (`updatedInput`). The rewritten input is what actually runs (and what `confirm_tool` and the post-tool-use hook see).

### Safety rules

Hooks are trusted code, so the runner refuses to execute anything that could have been tampered with. A hook is **skipped with a warning** unless:
- it is under the hooks directory (`~/.code-agent/hooks/` by default), never the current working directory;
- it is a regular file and **not a symlink**;
- it is owned by the current user and **not group- or world-writable**;
- its directory is owned by the current user and not group- or world-writable.

### Fail-open, timeouts and limits

- Hooks are **fail-open**: a crash, non-0/2 exit, timeout, invalid JSON, oversized output or unsafe file prints `[hook:<event>] <warning>` to stderr and the agent carries on as if the hook did not exist (a `post-tool-use` error leaves the original result untouched).
- **Timeout**: `CODE_HOOK_TIMEOUT` seconds (default `10`). On timeout the whole process group is killed. A hook that exits normally but leaves grandchildren running does **not** get them killed; only a timeout kills the whole group.
- **Output caps** are enforced when the output is read: 64 KB stdout, 8 KB stderr. Stdout over the cap is an error (fail-open). The timeout is what bounds the disk space a chatty hook can use (output goes to private temp files, always removed afterwards).
- **Recursion guard**: hooks run with `CODE_AGENT_IN_HOOK=1`; an agent started from inside a hook runs no hooks.

### Environment variables

| Variable | Meaning | Default |
| :--- | :--- | :--- |
| `CODE_HOOKS` | Kill switch: `0` disables all hooks. Any other value counts as enabled | enabled |
| `CODE_HOOKS_DIR` | Directory holding `<event>.pl` scripts | `~/.code-agent/hooks` |
| `CODE_HOOK_TIMEOUT` | Per-hook timeout in seconds (positive integer) | `10` |
| `CODE_AGENT_*` | Set *for* the hook (see Protocol): `HOOK_EVENT`, `SESSION_ID`, `CWD`, `TOOL_NAME`, `AGENT_TYPE`, and the recursion guard `CODE_AGENT_IN_HOOK` | -- |

### Perl 5.8.6 caveat

The agent's floor is Perl 5.8.6, where **`JSON::PP` is not available** (it ships with Perl 5.14+). A hook cannot rely on it: read the few fields you need from the stdin JSON with regexes, and write output JSON by hand. The bundled examples try `JSON::PP` and fall back to regexes.

### Examples (`examples/hooks/`)

Copy what you want into `~/.code-agent/hooks/` (owner-writable only):

- `pre-tool-use.pl`: refuses obviously destructive `run_shell` commands (`rm -rf /`, pipe-to-shell, `mkfs`, `shutdown`, ...).
- `user-prompt-submit.pl`: blocks prompts that contain credentials.
- `post-tool-use.pl`: appends one JSON line per tool call to an audit log (default `~/.code-agent/audit.jsonl`, override with `CODE_AUDIT_LOG`; created `0600`).
- `session-start.pl`: adds today's date and the session source to the system prompt.
- `session-end.pl`: minimal cleanup/notification template.

These are best-effort examples, **not a sandbox**. The `pre-tool-use` example cannot see through variable indirection, command substitution or encoded payloads. Its header lists known gaps (allowed on purpose, patterns not widened): `rm -rf .`, `rm -rf /usr/local`, `rm -rf /home/user`, `find / -delete`, `curl x | python3`. It also has a known false positive kept deliberately so `bash -c "curl x | sh"` cannot hide in quotes: the pipe-to-shell rule also fires on quoted text such as `echo "curl x | sh"`. `shutdown`/`reboot`/`halt`/`poweroff`/`mkfs` only count at the command position (or after a wrapper such as `sudo`/`env`/`nice`/`timeout`/`sh -c`), so `git commit -m "reboot"` is fine while `sudo -u root reboot` is refused.

---

## 🏗️ Architecture

```mermaid
graph TD
    User["User Terminal"] --> LineEditor["Interactive Line Editor<br/>(VT100 / Raw stty)"]
    LineEditor --> Loop["Conversation Loop & State<br/>(History, Mode, Context)"]
    
    subgraph MultiProvider["Multi-Provider Translation"]
        Loop --> ProviderSelect{"Provider Switch"}
        ProviderSelect -->|Anthropic| ClaudeBuild["build_request_anthropic()"]
        ProviderSelect -->|Gemini| GeminiBuild["build_request_gemini()"]
        ProviderSelect -->|Local/OpenAI| OpenAIBuild["build_request_openai()"]
    end
    
    ClaudeBuild --> JSONEncode["MiniJSON::encode()"]
    GeminiBuild --> JSONEncode
    OpenAIBuild --> JSONEncode
    
    JSONEncode --> Transport["call_api_stream() / call_api()<br/>(System curl or Bundled PPC TLS curl + cacert.pem)"]
    Transport --> Cloud["Remote API / LAN LLM<br/>(TLS 1.2 / TLS 1.3)"]
    Cloud --> Transport
    
    Transport --> JSONDecode["MiniJSON::decode() / SSE Stream Parser"]
    JSONDecode --> RespParse["parse_response() / finalize_stream_parser()"]
    
    RespParse --> Decision{"Response Type"}
    Decision -->|Text| StreamOut["Line-Buffered Streaming Markdown"]
    Decision -->|Tool Use| ToolGate["confirm_tool()"]
    
    ToolGate -->|Approved / /auto| T1["read_file"]
    ToolGate -->|Approved / /auto| T2["write_file"]
    ToolGate -->|Approved / /auto| T3["edit_file"]
    ToolGate -->|Approved / /auto| T4["list_dir"]
    ToolGate -->|Approved / /auto| T5["grep"]
    ToolGate -->|Approved / /auto| T6["glob"]
    ToolGate -->|Approved / /auto| T7["run_shell<br/>(timeout & 8KB cap)"]
    ToolGate -->|Approved / /auto| T8["fetch_url<br/>(TLS curl & 32KB cap)"]
    ToolGate -->|Approved / /auto| T9["invoke_subagent<br/>(plan / build)"]
    
    T1 --> Loop
    T2 --> Loop
    T3 --> Loop
    T4 --> Loop
    T5 --> Loop
    T6 --> Loop
    T7 --> Loop
    T8 --> Loop
    T9 --> Loop
```

---

## 🖥️ Compatibility & Hardware Tiers

PPCodeAgent treats **Mac OS X 10.4 Tiger (Perl 5.8.6)** as its strict compatibility floor so that it runs reliably anywhere a POSIX shell, Perl 5.8.6+, and TLS-capable `curl` exist.

### Hardware & RAM Tiers

| Tier | Representative Hardware / OS | RAM Budget | Status |
| :--- | :--- | :--- | :--- |
| **Modern Desktop / Server** | macOS (Intel / Apple Silicon), modern Linux | 4 GB+ | **Verified** (system `perl` + `curl`) |
| **PowerPC Flagship (Vintage Mac)** | PowerPC G4 / G5 on Mac OS X 10.4.11 Tiger & 10.5 Leopard (iBook G4 `PowerBook6,5`, PowerBook, iMac, Power Mac) | 512 MB – 1.5 GB | **Verified** (incl. full game built end-to-end on PowerPC G4 Leopard with sub-agents) |
| **Standard Legacy** | Older x86/x64 laptop or PC running Linux | 2 GB | **Target tier** (standard Linux `perl` + `curl`) |
| **Constrained** | Raspberry Pi, older PC, or **Alpine Linux** | 512 MB | **Primary minimal-Linux target** |
| **Extreme** | Minimal Linux setups (e.g., Tiny Core, Alpine, Debian Minimal) | 128–256 MB | **Target benchmark tier** |

### Supported & Target Platforms

| Platform / Distro | Prerequisites & Notes |
| :--- | :--- |
| **Mac OS X 10.4 Tiger / 10.5 Leopard (PowerPC G3/G4/G5)** | **Verified baseline.** Uses stock Perl 5.8.6 plus the bundled statically-linked PowerPC `curl` (OpenSSL 1.0.2u, TLS 1.2/1.3) and `cacert.pem` deployed by `./Install.command`. |
| **Modern macOS (Intel / Apple Silicon) & Linux** | **Verified.** Uses system `perl` and `curl` via `./modern-install.command` or direct `perl code-agent.pl`. |
| **Alpine Linux** | Primary minimal-Linux benchmark target. Minimal images do not ship Perl or curl by default — install with `apk add perl curl bash` (or `apk add perl curl` for direct execution). |
| **antiX Linux, Tiny Core Linux, Debian Minimal, Puppy Linux** | Target lightweight/legacy Linux distributions (ensure `perl` 5.8.6+ and TLS-capable `curl` are installed). |
| **Raspberry Pi** | Supported via Debian/Raspberry Pi OS or Alpine ARM with system `perl` and `curl`. |
| **OpenWrt** | Experimental target (requires installing `perl` and `curl` packages). |

> **Resource Footprint Note**: The main PPCodeAgent Perl process typically uses **~9–15 MB RAM**. LLM inference executes remotely (cloud API or a LAN server), while child commands launched via `run_shell` and any connected MCP servers consume memory separately from the agent process.

---

## 🌐 Local LAN Models (No Internet API Key Needed)

If you prefer to run private models without internet access, you can run [Ollama](https://ollama.ai) or `llama.cpp` on a faster machine on your local network:

1. Start Ollama on your host machine:
   ```bash
   OLLAMA_HOST=0.0.0.0 ollama serve
   ```
2. On your PowerPC Mac, minimal Linux box, or any terminal machine, run `code` and switch interactively:
   ```text
   User> /openai
   Enter OpenAI/local base URL [http://localhost:11434/v1]: http://192.168.1.100:11434/v1
   Enter API key (leave empty for none) [none]: 
   Save this configuration to ~/.code-agent/env? (y/n): y
   ```
   Or pre-configure environment variables in `~/.code-agent/env` or your shell:
   ```bash
   export OPENAI_BASE_URL="http://192.168.1.100:11434/v1"
   export OPENAI_API_KEY="none"
   export CODE_PROVIDER="openai"
   export CODE_MODEL="llama3.2:1b"
   code
   ```
3. Your low-RAM or vintage machine now talks to your local LLM over the LAN while keeping local overhead at ~9–15 MB!

---

## ⚙️ Configuration & Environment (`~/.code-agent/`)

`code-agent` stores configuration, runtime files, sessions, environment profiles, and MCP settings in `~/.code-agent/`:
- `~/.code-agent/env`: Provider selection, API keys, and runtime preferences (`chmod 0600`).
- `~/.code-agent/system.info`: Detected host hardware and OS environment profile (used to synthesize `<system_environment>` prompt rules).
- `~/.code-agent/sessions/`: Persisted conversation sessions (`<id>.json`, `chmod 0600`) and rebuildable `index.json`.
- `~/.code-agent/mcp.json`: Local stdio and remote HTTP MCP server configurations.
- `~/.code-agent/hooks/`: Optional lifecycle hook scripts (`<event>.pl`); see Lifecycle Hooks.
- `~/.code-agent/build/`: Installed agent script (`code-agent.pl`) and CA bundle (`src/cacert.pem`).
- `~/.code-agent/toolchain/`: Prebuilt TLS 1.2/1.3 curl binary (`bin/curl`, on PowerPC Tiger/Leopard).

### How It Works

* **Automatic Loading**: The CLI launchers (`~/bin/code` and `~/bin/code-agent`) source `~/.code-agent/env` before running Perl. In addition, `code-agent.pl` parses it on startup via `load_env_file()`, so credentials load even if you run `perl code-agent.pl` directly.
* **Security**: The installer sets directory permissions to `0700` and file permissions to `0600`, ensuring only your user account can read or write API keys and configuration.
* **Precedence**: Environment variables already defined in your current shell session take precedence over values in `~/.code-agent/env`. You can temporarily override any setting on the command line:
  ```bash
  CODE_PROVIDER=anthropic code
  ```
* **Backward Compatibility**: All generic runtime settings support modern `CODE_*` variables and automatically fall back to legacy `CLAUDE_*` variables if the modern name is not defined. Provider-specific credentials retain vendor-specific prefixes (`ANTHROPIC_API_KEY`, `GEMINI_API_KEY`, `OPENAI_*`), and Gemini thinking configuration is normalized to `GEMINI_THINKING`.
* **Migration**: During installation, any legacy `~/.code-agent-env` or `~/.claude-agent-env` file is automatically migrated into `~/.code-agent/env`.

### Example File

Lines can use standard shell assignment (`export KEY="VALUE"` or `KEY=VALUE`). Blank lines and comments (`#`) are ignored:

```bash
# ~/.code-agent/env - PPCodeAgent Configuration

# Default provider: "gemini", "anthropic", or "openai"
export CODE_PROVIDER="gemini"

# Google Gemini API key (free tier at https://aistudio.google.com/apikey)
export GEMINI_API_KEY="AIzaSy..."

# Anthropic API key (pay-as-you-go at https://console.anthropic.com)
# export ANTHROPIC_API_KEY="sk-ant-api03-..."

# Local OpenAI / Ollama endpoint (optional)
# export OPENAI_BASE_URL="http://192.168.1.100:11434/v1"
# export OPENAI_API_KEY="none"

# Model override (optional; defaults to provider recommendation)
# export CODE_MODEL="gemini-3.5-flash-lite"

# Autonomous mode: "1" to enable without confirmation, "0" for manual confirmations
# export CODE_AUTO_MODE="0"

# Real-time SSE response streaming ("1" enabled by default, "0" to disable)
# export CODE_STREAM="1"

# Automatic API retry settings (max retries on error and delay in seconds between retries)
# export CODE_MAX_RETRIES="3"
# export CODE_RETRY_DELAY="5"

# Context & token budgeting settings (automatic tool result compaction for slow CPUs)
# export CODE_AUTO_COMPACT="1"
# export CODE_COMPACT_THRESHOLD_CHARS="100000"
# export CODE_COMPACT_THRESHOLD_TURNS="10"

# Shell execution hardening (timeout in seconds, max output buffer in bytes)
# export CODE_SHELL_TIMEOUT="30"
# export CODE_SHELL_MAX_OUTPUT="8192"

# Web fetch limits (max response body size in bytes)
# export CODE_FETCH_MAX_OUTPUT="32768"

# Terminal session status reporting (OSC 7501 for iTerm2 3.7.5+, Ghostty, Herdr; "1" to enable)
# export CODE_TERM_STATUS="0"
```

### Supported Environment Variables

| Variable | Description | Default | Legacy Fallback |
| :--- | :--- | :--- | :--- |
| `CODE_PROVIDER` | Active AI backend: `gemini`, `anthropic`, or `openai` | `anthropic` (or selected in installer) | `CLAUDE_PROVIDER` |
| `GEMINI_API_KEY` | API key for Google Gemini models | None | — |
| `GEMINI_THINKING` | Enable or disable Gemini extended thinking (`1` or `0`) | Enabled by default | `CODE_GEMINI_THINKING`, `CLAUDE_GEMINI_THINKING` |
| `ANTHROPIC_API_KEY` | API key for Anthropic Claude models | None | — |
| `OPENAI_BASE_URL` | Base URL for OpenAI-compatible API (e.g. `http://localhost:11434/v1`) | None | — |
| `OPENAI_API_KEY` | API key for OpenAI-compatible endpoint | `none` | — |
| `CODE_MODEL` | Specific model identifier to use with the active provider | `gemini-3.5-flash-lite` / `claude-sonnet-4-5-20250929` | `CLAUDE_MODEL` |
| `CODE_AUTO_MODE` | Default tool permission mode: `1` (autonomous) or `0` (manual) | `0` | `CLAUDE_AUTO_MODE` |
| `CODE_MAX_RETRIES` | Maximum number of automatic retry attempts when an LLM API call returns an error | `3` | `CLAUDE_MAX_RETRIES` |
| `CODE_RETRY_DELAY` | Wait interval in seconds between LLM API call retry attempts | `5` | `CLAUDE_RETRY_DELAY` |
| `CODE_AUTO_COMPACT` | Enable automatic background tool output compaction | `1` | `CLAUDE_AUTO_COMPACT` |
| `CODE_COMPACT_THRESHOLD_CHARS` | Character threshold in conversation history before triggering compaction | `100000` | `CLAUDE_COMPACT_THRESHOLD_CHARS` |
| `CODE_COMPACT_THRESHOLD_TURNS` | User turn count in conversation history before triggering compaction | `10` | `CLAUDE_COMPACT_THRESHOLD_TURNS` |
| `CODE_SHELL_TIMEOUT` | Shell command execution timeout in seconds before killing process group | `30` | `CLAUDE_SHELL_TIMEOUT`, `SHELL_TIMEOUT` |
| `CODE_SHELL_MAX_OUTPUT` | Maximum shell stdout/stderr capture buffer in bytes before truncation | `8192` (8 KB) | `CLAUDE_SHELL_MAX_OUTPUT`, `SHELL_MAX_OUTPUT` |
| `CODE_FETCH_MAX_OUTPUT` | Maximum HTTP response body size in bytes for `fetch_url` before truncation | `32768` (32 KB) | `CLAUDE_FETCH_MAX_OUTPUT`, `FETCH_MAX_OUTPUT` |
| `CODE_CURL` | Custom path to a TLS 1.2+ capable `curl` binary | Auto-detected / bundled toolchain | `CLAUDE_CURL` |
| `CODE_CACERT` | Custom path to Mozilla root CA certificate bundle (`cacert.pem`) | Auto-detected / `$BUILD_DIR/src/cacert.pem` | `CLAUDE_CACERT` |
| `CODE_STREAM` | Enable real-time SSE response streaming (`1` = enabled, `0`/`false`/`no`/`off` = buffered non-streaming) | `1` (enabled) | `CLAUDE_STREAM` |
| `CODE_SESSIONS_DIR` | Custom directory path for saved conversation sessions | `~/.code-agent/sessions` | `CLAUDE_SESSIONS_DIR` |
| `CODE_MAX_SESSIONS` | Maximum saved sessions before auto-pruning oldest by `updated_at` | `100` | `CLAUDE_MAX_SESSIONS` |
| `CODE_SESSION_AUTO_TITLE` | Automatic background LLM session titling (`1` = enabled, `0` = disabled) | `1` | `CLAUDE_SESSION_AUTO_TITLE` |
| `CODE_MCP_CONFIG` | Custom path to MCP server configuration JSON file | Discovered automatically | `CLAUDE_MCP_CONFIG` |
| `CODE_MCP_SERVERS` | Inline JSON string containing MCP server definitions | None | `CLAUDE_MCP_SERVERS` |
| `CODE_MCP_TASK_TIMEOUT` | Async MCP 2.0 task polling timeout in seconds | `120` | `CLAUDE_MCP_TASK_TIMEOUT` |
| `CODE_SYSTEM_INFO_FILE` | Custom path to detected hardware/software environment profile | `~/.code-agent/system.info` | `CLAUDE_SYSTEM_INFO_FILE` |
| `CODE_HOOKS` | Lifecycle hooks kill switch: `0` disables all hooks; any other value enables them (see Lifecycle Hooks) | enabled | — |
| `CODE_HOOKS_DIR` | Directory holding lifecycle hook scripts (`<event>.pl`) | `~/.code-agent/hooks` | — |
| `CODE_HOOK_TIMEOUT` | Per-hook timeout in seconds before the process group is killed | `10` | — |
| `CODE_TERM_STATUS` | Opt-in OSC 7501 terminal session status reporting (`1`/`true`/`yes`/`on`; requires interactive TTY and `TERM != dumb`) | `0` (off) | — |
| `NO_COLOR` | Disable ANSI color codes when set to `1` | None | — |

### Managing Your Credentials

* **To edit credentials**: Open `~/.code-agent/env` in any text editor:
  ```bash
  nano ~/.code-agent/env
  ```
* **To re-run the setup wizard**: Delete the configuration and execute the installer:
  ```bash
  rm -rf ~/.code-agent
  ./modern-install.command   # On Linux / modern macOS
  # or ./Install.command     # On PowerPC Tiger / Leopard
  ```

---

## 🧪 Development & Testing

Run the test suite directly on any Unix machine (macOS, Linux, or PowerPC Tiger/Leopard) with Perl 5.8.6+:

```bash
# Assemble code-agent.pl from modular source files in src/
perl build.pl

# Verify source-to-distribution artifact synchronization
perl build.pl --check

# Verify Perl syntax (strict Perl 5.8.6 compatibility)
perl -c code-agent.pl

# Verify Perl 5.8.6 syntax compatibility across codebase
perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl src/*.pl scripts/*.pl

# Run the full automated test suite
prove -I. t/*.t
```

Test coverage includes **49 automated test suites** in `t/*.t`:
- **Build, Compatibility & Core Engine**: `t/build.t`, `t/minimum_version.t`, `t/json.t`, `t/call_api.t`, `t/retry.t`.
- **Configuration & Environment Detection**: `t/env_config.t`, `t/header_config.t`, `t/low_level_runtime_config.t`, `t/providers_and_mcp_config.t`, `t/session_and_repl_config.t`, `t/tools_and_prompts_config.t`, `t/system_info.t`, `t/system_info_prompts.t`, `t/sysinfo_command.t`, `t/installer_sysinfo.t`.
- **Providers, Models & MCP**: `t/fetch_models.t`, `t/models_command.t`, `t/select_model_interactive.t`, `t/openai_switch.t`, `t/mcp.t`.
- **Sessions, Compaction & Commands**: `t/session_store.t`, `t/session_persistence.t`, `t/session_commands.t`, `t/session_cli.t`, `t/session_title.t`, `t/sessions_menu.t`, `t/new_command.t`, `t/compact_context.t`, `t/ctx_command.t`, `t/stats_command.t`, `t/auto_manual_commands.t`.
- **Tools, Sub-Agents & Security**: `t/tool_read_edit_file.t`, `t/tool_search.t`, `t/tool_fetch_url.t`, `t/shell_timeout_truncation.t`, `t/subagents.t`, `t/prompt_injection.t`, `t/agents_context.t`, `t/skills_context.t`.
- **Terminal UI & Rendering**: `t/banner.t`, `t/startup_status.t`, `t/markdown.t`, `t/thinking_visuals.t`, `t/tool_call_visuals.t`, `t/terminal_size_probe.t`.
- **Lifecycle Hooks**: `t/hooks.t`, `t/hooks_tools.t`, `t/hooks_session.t`, `t/hooks_examples.t`.

---

## 📦 File Breakdown

- **`code-agent.pl`**: The standalone, self-contained distribution agent script (JSON engine, API adapters, terminal line editor, tool executor) assembled by `build.pl`.
- **`build.pl`**: Zero-dependency build script that compiles `src/*.pl` into `code-agent.pl` and verifies syntax.
- **`src/`**: Modular source files (17 functional components: `header.pl`, `system_info.pl`, `prompts.pl`, `json.pl`, `transport.pl`, `providers.pl`, `models_menu.pl`, `session_store.pl`, `session.pl`, `sessions_menu.pl`, `hooks.pl`, `tools.pl`, `mcp.pl`, `terminal.pl`, `markdown.pl`, `ui.pl`, `main.pl`).
- **`scripts/`**: Development, verification, and utility scripts (`scripts/check_minimum_version.pl` for Perl 5.8.6 static compatibility checking, `scripts/detect_system_info.pl` for standalone environment detection).
- **`Install.command`**: Interactive double-click setup wizard for Mac OS X Tiger / Leopard PowerPC (deploys bundled TLS `curl` and automatically rebuilds from `src/` if present).
- **`modern-install.command`**: Setup wizard for Linux (minimal, legacy, and modern) and modern macOS (Intel/Apple Silicon) using system `curl`.
- **`curl`**: Precompiled PowerPC Tiger binary (statically linked against OpenSSL 1.0.2u with TLS 1.2/1.3 support).
- **`cacert.pem`**: Mozilla root CA certificate bundle for TLS verification.
- **`t/`**: Test suite with 49 automated unit and integration test files.
- **`context/`**: Codebase context maps and architectural documentation.

---

## 📜 License

MIT License. Feel free to use, modify, and distribute across your vintage, minimal, and modern Unix machines!
