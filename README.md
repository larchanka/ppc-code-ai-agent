# Code Agent

<p align="center">
  <pre>
█·█·█  CodeAgent
 ▀ ▀   AI everywhere
  </pre>
  <b>Code AI Agent for Vintage PowerPC Macs (Mac OS X 10.4 Tiger)</b>
  <br>
  <i>Autonomous terminal coding agent powered by Claude, Gemini, and Local LLMs for your vintage iBook, PowerBook, iMac, and Power Mac.</i>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-PowerPC%20G3%20%7C%20G4%20%7C%20G5-orange.svg" alt="Platform PowerPC">
  <img src="https://img.shields.io/badge/OS-Mac%20OS%20X%2010.4%20Tiger-blue.svg" alt="OS X Tiger">
  <img src="https://img.shields.io/badge/Language-Perl%205.8.6%20(Pure)-brightgreen.svg" alt="Perl 5.8.6">
  <img src="https://img.shields.io/badge/Dependencies-Zero%20CPAN-purple.svg" alt="Zero Dependencies">
  <img src="https://img.shields.io/badge/Network-TLS%201.2%20%7C%201.3-red.svg" alt="TLS 1.2 / 1.3">
  <img src="https://img.shields.io/badge/License-MIT-lightgrey.svg" alt="License">
</p>

```text
█·█·█  CodeAgent v1.4.4
 ▀ ▀   AI everywhere

 [gemini / gemini-2.5-flash]  mode: manual
 Type /help for commands, /models to switch model.

User> Inspect codebase structure and summarize core modules
Agent> I'll delegate this survey to a read-only plan sub-agent.

  ┌── [Sub-agent: plan] Inspect codebase structure
  │ [Turn 1/50] list_dir       src
  │ [Turn 2/50] read_file      src/header.pl   L1-40
  └── [Sub-agent: plan] Completed in 2 turn(s)

The codebase contains 16 modular Perl 5.8.6 source components in `src/`, compiled
by `build.pl` into a standalone, zero-dependency distribution agent.
```

---

## 📖 Overview

**Code Agent** is a self-contained, interactive terminal AI agent created specifically for vintage PowerPC Macintosh computers running **Mac OS X 10.4 Tiger**.

Vintage Macs are wonderful pieces of industrial design and distraction-free computing, but browsing the modern web and interfacing with cloud services is notoriously difficult. Mac OS X 10.4's bundled OpenSSL and `curl` only support SSLv3 and TLS 1.0, making it impossible to connect to modern HTTPS APIs. Furthermore, running modern language toolchains (Python 3, Node.js, Rust, or modern Perl) on Tiger requires hours of complex compilation or broken package managers.

**Code Agent solves this completely:**
- **Zero CPAN Dependencies**: 100% pure Perl standard library that runs out of the box on stock **Perl 5.8.6** in OS X 10.4.
- **Embedded `MiniJSON` Engine**: Built-in recursive-descent JSON parser and encoder with UTF-16 surrogate pair decoding (`\uD800..\uDBFF\uDC00..\uDFFF`), CRLF line endings, and JSON edge-case hardening without external CPAN modules.
- **Bundled Modern TLS `curl`**: Includes a prebuilt, statically-linked PowerPC `curl` binary with OpenSSL 1.0.2u supporting **TLS 1.2 & TLS 1.3**, alongside a current Mozilla `cacert.pem` root certificate bundle.
- **Multi-Provider AI**: Connects to **Anthropic Claude**, **Google Gemini** (with a free tier requiring no credit card), or **Local OpenAI-compatible models** (Ollama, llama.cpp, LocalAI running on your home LAN) with interactive runtime switching (`/openai`, `/local`), endpoint normalization, and persistent config in `~/.code-agent/env`.
- **Context & Token Budgeting**: Bounded context management with automatic and manual `/compact` tool output compaction, preserving strict `tool_use`/`tool_result` ID pairs while keeping pure-Perl JSON processing lightning-fast on vintage PowerPC CPUs.
- **Automated Perl 5.8.6 CI Enforcement**: Continuous integration enforcing strict Perl 5.8.6 syntax compatibility across every commit using `scripts/check_minimum_version.pl` and GitHub Actions.
- **Agentic Tool Execution**: Autonomously inspects directories, reads files, writes code, and executes shell commands directly on your Mac.
- **Custom Instructions & Skills Discovery**: Automatically loads global (`~/.agents/AGENTS.md`) and project (`./AGENTS.md`) instructions, plus indexes global (`~/.agents/skills/<name>/SKILL.md`) and project (`./.agents/skills/<name>/SKILL.md`) skills via bounded 4 KB frontmatter scanning for lazy on-demand loading via `read_file`.
- **Autonomous Sub-Agents**: Delegates complex tasks to specialized sub-agents with isolated conversation contexts (`plan` for read-only exploration and `build` for implementation), preserving context tokens and displaying progress in an indented tree view.
- **Automatic LLM Call Retries**: Resilient transport layer that automatically retries failed or transient LLM API calls up to **3 retries** with a **5-second** delay between attempts (configurable via `CODE_MAX_RETRIES` and `CODE_RETRY_DELAY`, with backward-compatible fallback to `CLAUDE_*`).
- **Safety Modes**: Switch between **Manual Mode** (`/manual`, requiring user confirmation for disk writes and commands) and **Autonomous Mode** (`/auto`, executing tools automatically).
- **Session Management**: Start a fresh conversation at any time with `/new` to reset context history without restarting the agent or re-authenticating.
- **Retro Vintage Terminal UX**: Built-in VT100 line editor with history navigation, arrow keys, and a nostalgic typewriter typing effect (`slow_print`).

---

## ⚡ Quick Start (2 Minutes)

No Xcode, MacPorts, Homebrew, or CPAN setup required!

### 1. Download & Transfer
Copy this repository folder to your PowerPC Mac using a USB drive, local network file share (AFP/SMB), FTP, or Target Disk Mode.

### 2. Run the Installer
- **On PowerPC Mac (OS X 10.4 Tiger)**: In Finder or Terminal, run `Install.command`:
  ```bash
  ./Install.command
  ```
- **On Modern macOS (Intel / Apple Silicon) or Linux**: Run `modern-install.command`:
  ```bash
  ./modern-install.command
  ```

Follow the prompts to:
1. Select your preferred provider (**Anthropic Claude** or **Google Gemini**).
   > **Tip**: Google Gemini has a free tier with no credit card required at [aistudio.google.com/apikey](https://aistudio.google.com/apikey).
2. Enter your API key (stored securely in `~/.code-agent/env`).
3. Deploy the CLI wrapper to `~/bin/code` (or `~/bin/code-agent` if VS Code is detected).

### 3. Start Chatting
Open a fresh Terminal window and type:
```bash
code
# or 'code-agent' on modern systems with VS Code installed
```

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
  /mcp      - Manage remote Model Context Protocol (MCP) servers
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
| `/mcp` | **Model Context Protocol**: Manage, inspect, and connect remote MCP servers and tools. |
| `/exit`, `/quit` | Exit the agent and return to shell. |

---

## 🛠️ Agent Tools & Capabilities

Code Agent is equipped with native tools that allow it to act as an autonomous coding and system assistant on your Mac:

- **`read_file`**: Read file contents with automatic UTF-8 decoding, optionally slicing a specific line range via `start_line` and `end_line` (1-based, inclusive).
- **`write_file`**: Create or overwrite files on the filesystem.
- **`edit_file`**: Surgically edit existing files by replacing, inserting, or deleting specific line ranges (`start_line` to `end_line`, 1-based, inclusive) with replacement `content`.
- **`list_dir`**: Browse directories and examine repository structures.
- **`grep`**: Search file contents using pure-Perl regular expressions with 1-based line numbers (`path:line:content`), optional glob/extension filtering (`glob`), case sensitivity toggle (`case_sensitive`), and configurable match limits (`max_matches`, default 50). Runs in-process with `File::Find`—zero shell fork overhead; available in both main agent and read-only `plan` subagents.
- **`glob`**: Discover files matching wildcard patterns (`**/*.pl`, `*.txt`, etc.) across recursive directory structures. Pure Perl with zero shell fork overhead; available in both main agent and read-only `plan` subagents.
- **`run_shell`**: Execute Unix commands in the Tiger shell (`sh`/`bash`) with process-group isolation and configurable timeouts (`CODE_SHELL_TIMEOUT`, `CLAUDE_SHELL_TIMEOUT`, `SHELL_TIMEOUT`, or `timeout` param, default 30s) and strict output capture caps (`CODE_SHELL_MAX_OUTPUT`, `CLAUDE_SHELL_MAX_OUTPUT`, `SHELL_MAX_OUTPUT`, or `max_output` param, default 8KB) to prevent runaway commands from hanging or exhausting RAM on vintage Macs.
- **`fetch_url`**: Fetch web pages and API responses directly using the bundled modern TLS 1.2/1.3 `curl` and Mozilla root certificates (`cacert.pem`). Includes strict URL scheme validation (`http://`, `https://`), user confirmation, 32KB output truncation cap (`CODE_FETCH_MAX_OUTPUT`, `CLAUDE_FETCH_MAX_OUTPUT`, or `FETCH_MAX_OUTPUT`, default 32KB), and prompt injection defense fences (`<untrusted_tool_output tool="fetch_url">`).
- **`invoke_subagent`**: Delegate complex, multi-turn tasks to an isolated sub-agent (`plan` or `build`) with its own turn budget and conversation history.

### Sub-Agent Delegation & Context Isolation

When dealing with large codebases or exploratory analysis, running multiple tool calls in the primary conversation history quickly exhausts token context and increases network latency on vintage Macs. Sub-agents solve this through hierarchical delegation:

1. **Context Isolation**: The sub-agent executes in a completely separate, temporary message session. Only its final summary is returned to the parent agent, keeping the main context clean and fast.
2. **Specialized Roles**:
   - **`plan`**: Strictly **read-only** mode (`read_file`, `list_dir`, `grep`, `glob`). File modification, shell execution, and external web requests are blocked, so it never prompts for destructive confirmation. Perfect for codebase survey and planning.
   - **`build`** (default): Full implementation mode (`read_file`, `write_file`, `edit_file`, `list_dir`, `grep`, `glob`, `run_shell`, `fetch_url`). To prevent runaway recursion, sub-agents cannot invoke further sub-agents.
3. **Turn Budget & Loop Safety**:
   - Sub-agents are capped at **50 turns** maximum.
   - In both the initial prompt and every tool result, the remaining turn countdown is injected into the context (`[Turn X of 50. Turns remaining: Y]`), ensuring the sub-agent plans within its budget.
4. **Visual Tree Rendering**:
   Sub-agent actions are visually nested with 2-space indentation and Cyan ANSI connectors:
   ```text
     ┌── [Sub-agent: plan] Inspect codebase structure
     │ [Turn 1/50] list_dir   src
     │ [Turn 2/50] read_file   src/tools.pl   L1-40
     └── [Sub-agent: plan] Completed in 2 turn(s)
   ```
5. **Confirmation Transparency**: In manual mode, destructive actions by a build sub-agent are explicitly labeled:
   ```text
   [Confirm] [Sub-agent: build] Edit file 'src/tools.pl' (lines 10-20)?
   Proceed? [y/N]
   ```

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

On vintage PowerPC processors (G3/G4/G5), pure-Perl JSON re-serialization of large conversation histories with verbose tool outputs can cause noticeable CPU latency. Code Agent solves this with two-tiered compaction:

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
    
    JSONEncode --> Transport["call_api()<br/>(Bundled PPC curl + OpenSSL 1.0.2u + cacert.pem)"]
    Transport --> Cloud["Remote API / LAN LLM<br/>(TLS 1.2 / TLS 1.3)"]
    Cloud --> Transport
    
    Transport --> JSONDecode["MiniJSON::decode()"]
    JSONDecode --> RespParse["parse_response()"]
    
    RespParse --> Decision{"Response Type"}
    Decision -->|Text| SlowPrint["slow_print() Vintage Typing"]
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

## 🖥️ System & Hardware Compatibility

| Component | Minimum Requirement | Verified & Tested On |
| :--- | :--- | :--- |
| **Operating System** | Mac OS X 10.4.0 Tiger | **Mac OS X 10.4.11 Tiger** |
| **Processor** | PowerPC G3 (300 MHz+) | **PowerPC G4 (1.2 GHz / 1.33 GHz)** |
| **RAM** | 256 MB RAM | **512 MB – 1.5 GB RAM** |
| **Perl** | Perl 5.8.6 (Standard OS X install) | **Perl 5.8.6 (darwin-thread-multi-2level)** |
| **Networking** | Any working Ethernet / AirPort / PPP | **Built-in Ethernet & AirPort Extreme** |
| **Models Tested** | iBook G4, PowerBook G4, iMac G4, Power Mac G4 / G5 | **iBook G4 (PowerBook6,5)** |

---

## 🌐 Local LAN Models (No Internet API Key Needed)

If you prefer to run private models without internet access, you can run [Ollama](https://ollama.ai) or `llama.cpp` on a modern PC/Mac on your local network:

1. Start Ollama on your modern computer:
   ```bash
   OLLAMA_HOST=0.0.0.0 ollama serve
   ```
2. On your PowerPC Mac, simply run `code` and switch interactively:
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
3. Your vintage Mac will now communicate with your local neural network with sub-second response times!

---

## ⚙️ Configuration & Environment (`~/.code-agent/`)

`code-agent` stores configuration, runtime files, and remote MCP settings in a dedicated directory located at `~/.code-agent/`:
- `~/.code-agent/env`: Provider selection, API keys, and runtime preferences.
- `~/.code-agent/mcp.json`: Remote MCP server configurations.
- `~/.code-agent/build/`: Installed agent script (`code-agent.pl`) and CA bundle (`src/cacert.pem`).
- `~/.code-agent/toolchain/`: Prebuilt TLS 1.2/1.3 curl binary (`bin/curl`, on PowerPC Tiger).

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
# ~/.code-agent/env - Code Agent Configuration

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

# Typewriter print delay (seconds per char; set to "0" to disable typing effect)
# export CODE_TYPE_DELAY="0.005"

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
| `CODE_TYPE_DELAY` | Simulated typing speed in seconds per character (`0` to disable) | `0.005` (PowerPC) / `0.003` (modern) | `CLAUDE_TYPE_DELAY` |
| `CODE_SESSIONS_DIR` | Custom directory path for saved conversation sessions | `~/.code-agent/sessions` | `CLAUDE_SESSIONS_DIR` |
| `CODE_MAX_SESSIONS` | Maximum saved sessions before auto-pruning oldest by `updated_at` | `100` | `CLAUDE_MAX_SESSIONS` |
| `CODE_SESSION_AUTO_TITLE` | Automatic background LLM session titling (`1` = enabled, `0` = disabled) | `1` | `CLAUDE_SESSION_AUTO_TITLE` |
| `CODE_MCP_CONFIG` | Custom path to MCP server configuration JSON file | Discovered automatically | `CLAUDE_MCP_CONFIG` |
| `CODE_MCP_SERVERS` | Inline JSON string containing MCP server definitions | None | `CLAUDE_MCP_SERVERS` |
| `CODE_SYSTEM_INFO_FILE` | Custom path to detected hardware/software environment profile | `~/.code-agent/system.info` | `CLAUDE_SYSTEM_INFO_FILE` |
| `NO_COLOR` | Disable ANSI color codes when set to `1` | None | — |

### Managing Your Credentials

* **To edit credentials**: Open `~/.code-agent/env` in any text editor:
  ```bash
  nano ~/.code-agent/env
  ```
* **To re-run the setup wizard**: Delete the configuration and execute the installer:
  ```bash
  rm -rf ~/.code-agent
  ./Install.command          # On PowerPC Tiger
  # or ./modern-install.command  # On modern macOS / Linux
  ```

---

## 🧪 Development & Testing

Run the test suite directly on your Mac or any Unix machine with Perl 5.8+:

```bash
# Assemble code-agent.pl from modular source files in src/
perl build.pl

# Verify source-to-distribution artifact synchronization
perl build.pl --check

# Verify Perl syntax (strict Perl 5.8.6 compatibility)
perl -c code-agent.pl

# Verify Perl 5.8.6 syntax compatibility across codebase
perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl

# Run the full automated test suite
prove -v t/*.t
```

Test coverage includes 28 automated test suites:
- `t/agents_context.t`: Global (~/.agents/AGENTS.md) and project-local instructions loading and deduplication.
- `t/auto_manual_commands.t`: Unit tests for `/auto`, `/manual`, state accessors, and tool bypass logic.
- `t/banner.t`: Unit tests for two-tone ANSI banner formatting, 80-column bounds, and `$NO_COLOR` graceful degradation.
- `t/build.t`: Unit tests for `build.pl` modular assembly, syntax checks, and sync verification.
- `t/call_api.t`: Mocked curl transport invocation and error handling tests.
- `t/compact_context.t`: Unit tests for tool result head/tail compaction, user turn counting, automatic threshold triggers, and schema/ID preservation.
- `t/ctx_command.t`: Unit tests for `/ctx` max output token inspection and configuration.
- `t/env_config.t`: Environment configuration and fallback provider tests.
- `t/fetch_models.t`: Model discovery normalization tests across providers.
- `t/json.t`: Unit tests for `MiniJSON` recursive-descent parser/encoder, UTF-16 surrogate pair decoding, line endings (`\r\n`, `\r`, `\n`), nested data, and edge case resilience.
- `t/markdown.t`: Terminal markdown formatting, ANSI word-wrapping, and table card rendering tests.
- `t/mcp.t`: Remote MCP client, JSON-RPC 2.0 handshake, tool discovery, and `/mcp` command tests.
- `t/minimum_version.t`: Automated Perl 5.8.6 static syntax verification test suite.
- `t/models_command.t`: Interactive `/models` slash command handling.
- `t/new_command.t`: Session reset, conversation archiving, and context clearing tests.
- `t/openai_switch.t`: Unit tests for interactive `/openai` and `/local` switching, base URL prompt, normalization, and config persistence.
- `t/prompt_injection.t`: Security tests for untrusted tool output XML tag escaping and spotlighting.
- `t/retry.t`: Unit tests for automatic LLM API call retry logic (max 3 retries, 5s delay, transient HTTP/JSON/provider error recovery, and sub-agent resilience).
- `t/select_model_interactive.t`: Terminal menu navigation, key reading, and scrolling tests.
- `t/shell_timeout_truncation.t`: Unit tests for process group timeout termination, partial output capture, and 8KB buffer truncation.
- `t/skills_context.t`: Global (`~/.agents/skills`) and project (`./.agents/skills`) skill frontmatter parsing, scope tagging (`[global]` / `[project]`), `dev`/`ino` deduplication, and lazy `<available_skills>` system prompt injection.
- `t/stats_command.t`: Unit tests for session statistics, provider token extraction, formatting engine, `/stats` command, and `/new` reset.
- `t/subagents.t`: Unit tests for sub-agent invocation (`plan`/`build`), turn countdown injection, loop limits, and ANSI tree formatting.
- `t/thinking_visuals.t`: Extended reasoning / thinking progress visual timers.
- `t/tool_call_visuals.t`: ANSI formatting and compact parameter summaries for tool calls.
- `t/tool_fetch_url.t`: Unit tests for URL validation, mocked curl execution, SSL certificate handling, binary content detection, and size truncation.
- `t/tool_read_edit_file.t`: Line slicing and targeted multi-line editing tests.
- `t/tool_search.t`: Unit tests for pure-Perl regex `grep` with line numbers, wildcard `glob`, recursion, directory exclusion, and limit truncation.

---

## 📦 File Breakdown

- **`code-agent.pl`**: The standalone, self-contained distribution agent script (JSON engine, API adapters, terminal line editor, tool executor) assembled by `build.pl`.
- **`build.pl`**: Zero-dependency build script that compiles `src/*.pl` into `code-agent.pl` and verifies syntax.
- **`src/`**: Modular source files (16 functional components: `header.pl`, `system_info.pl`, `prompts.pl`, `json.pl`, `transport.pl`, `providers.pl`, `models_menu.pl`, `session_store.pl`, `session.pl`, `sessions_menu.pl`, `tools.pl`, `mcp.pl`, `terminal.pl`, `markdown.pl`, `ui.pl`, `main.pl`).
- **`scripts/`**: Development, verification, and CI scripts (`scripts/check_minimum_version.pl` for Perl 5.8.6 static compatibility checking).
- **`Install.command`**: Interactive double-click setup wizard for Mac OS X Tiger / PowerPC (automatically rebuilds from `src/` if present).
- **`modern-install.command`**: Setup wizard for modern macOS (Intel/Apple Silicon) and Linux environments using system curl.
- **`curl`**: Precompiled PowerPC Tiger binary (statically linked against OpenSSL 1.0.2u with TLS 1.2/1.3 support).
- **`cacert.pem`**: Mozilla root CA certificate bundle for TLS verification.
- **`t/`**: Test suite with automated unit and integration tests.
- **`context/`**: Codebase context maps and architectural documentation.

---

## 📜 License

MIT License. Feel free to use, modify, and distribute on your vintage Mac setups!
