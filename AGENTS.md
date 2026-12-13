# Agent Instructions & Codebase Guidelines

Welcome to `ppc-code-ai-agent`. This file provides essential guidelines, architecture overview, verified commands, and operating constraints for AI agents and automated tools working in this repository.

---

## 1. Project Overview
- **Repository Purpose**: Lightweight (~9–15 MB RAM), portable, environment-aware terminal AI coding agent built in pure Perl 5.8.6 with zero CPAN dependencies. Enables interactive chat, host environment detection/adaptation (`system.info`, `<system_environment>`, `/sysinfo`), and autonomous tool usage (reading/writing files, executing shell commands, sub-agents, and remote MCP) via Anthropic Claude, Google Gemini, or local OpenAI-compatible endpoints.
- **Core Languages & Frameworks**: Perl 5.8.6 (pure Perl standard library only, no external modules), Bash / POSIX shell.
- **Target Platforms & Compatibility Floor**: Constrained and legacy Unix systems — vintage PowerPC Macs (Mac OS X 10.4 Tiger / 10.5 Leopard, flagship proof point), minimal and legacy Linux distributions (Alpine Linux, antiX, Tiny Core, Debian Minimal, Puppy Linux, Raspberry Pi), and modern macOS/Linux. Mac OS X 10.4 Tiger (Perl 5.8.6) is enforced as the strict compatibility floor; uses system `curl` on modern macOS/Linux and a bundled TLS 1.2/1.3 PowerPC `curl` binary (OpenSSL 1.0.2u) with `cacert.pem` on Tiger/Leopard.

---

## 2. Essential Commands & Workflow

> [!IMPORTANT]
> Run all commands from the repository root unless explicitly noted.

### Build & Setup
```bash
# Assemble code-agent.pl from modular source files (src/*.pl)
perl build.pl

# Verify source-to-artifact synchronization
perl build.pl --check

# Verify Perl syntax of the standalone agent script
perl -c code-agent.pl

# Run installation workflow for PowerPC Tiger (Finder double-click or CLI)
./Install.command

# Run installation workflow for modern macOS / Linux (Finder double-click or CLI)
./modern-install.command
```

### Execution & Running
```bash
# Direct execution (with Anthropic API)
export ANTHROPIC_API_KEY="sk-ant-..."
export CODE_PROVIDER="anthropic"
perl code-agent.pl

# Direct execution (with Gemini API)
export GEMINI_API_KEY="AIzaSy..."
export CODE_PROVIDER="gemini"
perl code-agent.pl

# Execution with custom toolchain curl & cacert
export CODE_CURL="./curl"
export CODE_CACERT="./cacert.pem"
perl code-agent.pl

# Execution using saved configuration file (~/.code-agent/env)
# Launched via wrapper script:
code
# or
code-agent

# Resume an existing session via CLI flag (exact ID or unique prefix)
perl code-agent.pl --session 1128-a1b2
code --session 1128-a1b2
```

### Environment Configuration (`~/.code-agent/env`)
Credentials and runtime settings are placed in `~/.code-agent/env` (`chmod 0600`):
- `load_env_file()` in `src/header.pl` automatically parses `export KEY=VALUE` or `KEY=VALUE`.
- Precedence: Active environment variables in `%ENV` override file entries.
- Backward Compatibility: Modern `CODE_*` variables take precedence; legacy `CLAUDE_*` variables are fully supported as automatic fallbacks.
- Migration: Install scripts (`Install.command`, `modern-install.command`) migrate legacy `~/.code-agent-env` and `~/.claude-agent-env` into `~/.code-agent/env`.
- Key variables:
  - Runtime & Providers: `CODE_PROVIDER` (legacy `CLAUDE_PROVIDER`), `CODE_MODEL` (legacy `CLAUDE_MODEL`), `GEMINI_API_KEY`, `GEMINI_THINKING` (legacy `CLAUDE_GEMINI_THINKING`), `ANTHROPIC_API_KEY`, `OPENAI_BASE_URL`, `OPENAI_API_KEY`.
  - Tool execution & safety: `CODE_AUTO_MODE` (legacy `CLAUDE_AUTO_MODE`), `CODE_SHELL_TIMEOUT` (legacy `CLAUDE_SHELL_TIMEOUT`), `CODE_SHELL_MAX_OUTPUT` (legacy `CLAUDE_SHELL_MAX_OUTPUT`), `CODE_FETCH_MAX_OUTPUT` (legacy `CLAUDE_FETCH_MAX_OUTPUT`).
  - Terminal & Retries: `CODE_TYPE_DELAY` (legacy `CLAUDE_TYPE_DELAY`), `CODE_MAX_RETRIES` (legacy `CLAUDE_MAX_RETRIES`), `CODE_RETRY_DELAY` (legacy `CLAUDE_RETRY_DELAY`).
  - Compaction & Sessions: `CODE_AUTO_COMPACT` (legacy `CLAUDE_AUTO_COMPACT`), `CODE_COMPACT_THRESHOLD_CHARS` (legacy `CLAUDE_COMPACT_THRESHOLD_CHARS`), `CODE_COMPACT_THRESHOLD_TURNS` (legacy `CLAUDE_COMPACT_THRESHOLD_TURNS`), `CODE_SESSIONS_DIR` (legacy `CLAUDE_SESSIONS_DIR`), `CODE_MAX_SESSIONS` (legacy `CLAUDE_MAX_SESSIONS`), `CODE_SESSION_AUTO_TITLE` (legacy `CLAUDE_SESSION_AUTO_TITLE`).
  - Lifecycle hooks: `CODE_HOOKS` (`0` = kill switch, any other value enabled), `CODE_HOOKS_DIR` (default `~/.code-agent/hooks`), `CODE_HOOK_TIMEOUT` (default `10` seconds). Hooks receive `CODE_AGENT_HOOK_EVENT`, `CODE_AGENT_SESSION_ID`, `CODE_AGENT_CWD`, `CODE_AGENT_TOOL_NAME`, `CODE_AGENT_AGENT_TYPE` and the recursion guard `CODE_AGENT_IN_HOOK=1`. The `examples/hooks/post-tool-use.pl` audit log defaults to `~/.code-agent/audit.jsonl` (`CODE_AUDIT_LOG`).
  - Environment & Toolchain: `CODE_SYSTEM_INFO_FILE` (legacy `CLAUDE_SYSTEM_INFO_FILE`), `CODE_CURL` (legacy `CLAUDE_CURL`), `CODE_CACERT` (legacy `CLAUDE_CACERT`), `CODE_MCP_CONFIG` (legacy `CLAUDE_MCP_CONFIG`), `CODE_MCP_SERVERS` (legacy `CLAUDE_MCP_SERVERS`), `CODE_MCP_TASK_TIMEOUT` (legacy `CLAUDE_MCP_TASK_TIMEOUT`, default `120`).
- Interactive `/openai` (and `/local`) switching automatically normalizes base URLs (via `normalize_openai_endpoint()`) and can persist them to `~/.code-agent/env` via `save_env_vars()`.
- Remote MCP server configuration is discovered from `~/.code-agent/mcp.json`, `./mcp_servers.json`, or environment variables.

### Session Persistence & Lifecycle
- Sessions are identified by short human-friendly IDs (`MMDD-XXXX`, e.g. `1128-a1b2`) and persisted as schema-v1 JSON under `~/.code-agent/sessions/<id>.json` (`0600` permissions) with metadata cached in `~/.code-agent/sessions/index.json`.
- Automatic saving triggers after each assistant turn and upon exit. Automatic titling generates concise, descriptive titles (< 25 chars) after the first complete exchange.
- Slash commands:
  - `/sessions`: Interactive menu to browse and resume recent sessions in current directory.
  - `/sessions all`: Browse and resume recent sessions across all directories.
  - `/session <id>`: Switch directly to session by exact ID or unique case-insensitive prefix.
  - `/session delete <id>`: Delete saved session and purge from index.
  - `/sysinfo` (or `/system`): Display detected hardware and software environment info in formatted ASCII table.
- CLI startup flag: `--session <id>` (or `--session=<id>`) resumes target session immediately at startup.
- Configuration:
  - `CODE_SESSIONS_DIR` (legacy `CLAUDE_SESSIONS_DIR`): Custom directory for session storage (default: `~/.code-agent/sessions`).
  - `CODE_MAX_SESSIONS` (legacy `CLAUDE_MAX_SESSIONS`): Retention limit for saved sessions (default: `100`; oldest pruned by `updated_at`).
  - `CODE_SESSION_AUTO_TITLE` (legacy `CLAUDE_SESSION_AUTO_TITLE`): Enable/disable background LLM auto-titling (default: `1`).

### Verification & Testing
```bash
# Perl syntax check
perl -c code-agent.pl

# Verify strict Perl 5.8.6 syntax compatibility across repository
perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl

# Run full test suite
prove -I. t/*.t

# Verify context documentation integrity
python3 ~/.claude/skills/codebase-context-generator/scripts/verify_context.py --root .
```

---

## 3. Architecture & Context Navigation

For in-depth architectural details, refer to the documentation in the [`context/`](./context/) directory:

- [**context/index.md**](./context/index.md): Documentation map and quick index.
- [**context/architecture.md**](./context/architecture.md): High-level system design, subsystem relationships, and data flows.
- [**context/modules.md**](./context/modules.md): Complete module catalog with public interfaces and responsibilities.
- [**context/signatures.md**](./context/signatures.md): Searchable index of all function signatures, parameters, and return types.
- [**context/dependencies.md**](./context/dependencies.md): Internal call graphs and third-party dependencies.
- [**context/conventions.md**](./context/conventions.md): Code style, error handling patterns, and test standards.

### Key Entry Points & Core Components
| Component / File | Role | Type |
| :--- | :--- | :--- |
| [`code-agent.pl`](./code-agent.pl) | Standalone interactive CLI agent loop, JSON engine, API adapters, and tool executors | Entrypoint / Distribution Artifact |
| [`build.pl`](./build.pl) | Pure Perl 5.8.6 manifest-driven build script that compiles `src/*.pl` into `code-agent.pl` | Build Tool |
| [`src/`](./src/) | Modular source files (17 functional modules, see breakdown below) | Source Tree |
| [`scripts/check_minimum_version.pl`](./scripts/check_minimum_version.pl) | Perl 5.8.6 static syntax checker and compatibility verification tool | Verification Tool |
| [`scripts/detect_system_info.pl`](./scripts/detect_system_info.pl) | Standalone CLI hardware/software detection and ASCII table formatter | Utility / CLI |
| [`Install.command`](./Install.command) | Interactive setup script for PowerPC Tiger (Finder and terminal, toolchain deployment, API key setup) | Installer Entrypoint |
| [`modern-install.command`](./modern-install.command) | Interactive setup script for modern macOS (Intel/Apple Silicon) and Linux | Installer Entrypoint |
| [`curl`](./curl) | Prebuilt TLS 1.2/1.3 PowerPC Tiger curl binary | Binary Utility |
| [`cacert.pem`](./cacert.pem) | Mozilla root certificate bundle for TLS verification | Security Asset |
| [`README.txt`](./README.txt) | User installation and operational manual | Documentation |

### Modular Source Layout (`src/*.pl`) & Build System
`code-agent.pl` is generated from 18 modular files in `src/` concatenated in an explicit manifest order:
1. `src/header.pl`: Pragmas, config, colors, cursor, env helpers, globals, `configure_provider`.
2. `src/system_info.pl`: Hardware and environment detection, `system.info` persistence, ASCII table formatter, and dynamic environment prompt generator.
3. `src/prompts.pl`: System prompts (`$SYSTEM_PROMPT`), sub-agent instructions (`$SUBAGENT_PLAN_PROMPT`, `$SUBAGENT_BUILD_PROMPT`), AGENTS.md discovery and prompt composition helpers.
4. `src/json.pl`: Pure-Perl JSON parser & encoder (`MiniJSON`).
5. `src/transport.pl`: Curl invocation (`call_api`) and shell quotation (`quote`).
6. `src/providers.pl`: Provider adapters for Anthropic, Gemini, OpenAI, model discovery.
7. `src/models_menu.pl`: Interactive curses-like terminal model selection menu.
8. `src/session_store.pl`: Session persistence (schema v1), atomic JSON file writes (`0600`), rebuildable index (`index.json`), retention pruning, and exact/prefix ID resolution.
9. `src/session.pl`: Session lifecycle, state accessors, slash command handlers (`/new`, `/compact`, `/stats`, `/ctx`, `/session`, `/sessions`, `/sysinfo` / `/system`, LLM auto-titling).
10. `src/sessions_menu.pl`: Interactive curses-like terminal session switcher (`/sessions`, `/sessions all`), non-TTY fallback, and recent session query helpers.
11. `src/hooks.pl`: Lifecycle hook runner (`run_hook`, `hook_pre_tool_use`, `hook_post_tool_use`, `hook_user_prompt_submit`, `hook_session_start`, `hook_session_end`): runs `~/.code-agent/hooks/<event>.pl` with a JSON payload on stdin, fail-open, safety checks (regular file, no symlink, owner-only), `CODE_HOOK_TIMEOUT` with process-group kill, capability tiers per event.
12. `src/tools.pl`: Tool definitions (`@TOOLS`, including `invoke_subagent`), confirmation helpers, Gemini setup helpers, `run_tool`.
13. `src/subagents.pl`: Sub-agent orchestration (`run_subagent`), custom model resolution (`_resolve_subagent_model`), turn budgeting, and sub-agent tool-call loop.
14. `src/mcp.pl`: Remote Model Context Protocol (MCP 2.0 / 1.x) client, JSON-RPC 2.0 protocol engine, `server/discover` + 1.x fallback, async tasks (`tasks/get`, `tasks/cancel`), interactive elicitation (`tasks/update`), remote `skills/list` & `resources/read`, dynamic tool discovery, curl transport, and `/mcp` command handler.
15. `src/terminal.pl`: Pure-Perl interactive readline implementation with history and ANSI cursor positioning.
16. `src/markdown.pl`: Pure-Perl 5.8.6 Markdown renderer tailored for Mac OS X 10.4 Tiger `Terminal.app` (`render_markdown`, `format_inline_markdown`, ASCII tables, and standalone CLI preview mode).
17. `src/ui.pl`: Formatting helpers for tool calls, session resume summaries, sub-agent tree visuals, summaries, thinking status, and ANSI-aware `slow_print`.
18. `src/main.pl`: Guarded entrypoint under `unless (caller)` with CLI argument parsing (`--session`), session auto-saving, REPL loop, and turnaround.

### Lifecycle Hooks (`src/hooks.pl`)
Optional user scripts `~/.code-agent/hooks/<event>.pl` (events: `pre-tool-use`, `user-prompt-submit`, `post-tool-use`, `session-start`, `session-end`) run as `perl <script>` with a JSON payload on stdin. See the README "Lifecycle Hooks" section for the full protocol; key invariants:
- Fail-open: any hook failure is a visible warning and the agent proceeds. Missing hook file = silent skip, no fork.
- Capability tiers: `pre-tool-use` block + rewrite input (`updatedInput`); `user-prompt-submit` block + append context; `post-tool-use` rewrite/annotate result (exit 2 becomes feedback, not a block); `session-start` context injection only; `session-end` no effect.
- Session-end reasons: `exit|new|switch|delete` (deleting the current session fires `session-end('delete')` then `session-start('new')`). Session-start sources: `startup|resume|new|switch`. Sub-agents never fire session hooks.
- Safety: only files under the hooks dir, regular, not a symlink, owned by the user, not group/world-writable (same for the directory). Timeout (`CODE_HOOK_TIMEOUT`, default 10s) kills the whole process group; grandchildren left by a normally exiting hook are not killed. Output caps (64 KB stdout / 8 KB stderr) are enforced on read.
- The displayed tool call and the saved transcript show the input the model sent, not the `updatedInput` rewrite.
- Hooks cannot rely on `JSON::PP` (absent on Perl 5.8.6); examples in `examples/hooks/` fall back to regexes. They are best-effort, not a sandbox.
- Hook logic belongs in `src/hooks.pl`, not `tools.pl`, to keep modules within the 500-line limit.

#### Build Tool Usage (`build.pl`)
- `perl build.pl`: Concatenates `src/*.pl`, applies `chmod 0755`, runs `perl -c code-agent.pl`.
- `perl build.pl --check`: Non-destructive sync check; returns exit code 0 if `code-agent.pl` matches `src/`, non-zero otherwise.
- `perl build.pl --src-dir <dir>`: Custom source directory (default: `src`).
- `perl build.pl --output <file>`: Custom output artifact path (default: `code-agent.pl`).

---

## 4. Agent Rules & Operational Constraints

Follow these rules on every task:

1. **Zero External Perl Dependencies**: `code-agent.pl` MUST remain 100% self-contained in standard Perl 5.8.6. Never introduce `cpan` dependencies or modern modules (e.g., `JSON::XS`, `LWP::UserAgent`, `Mojo::*`).
2. **Mac OS X 10.4 Tiger Compatibility**: Do not use Perl features newer than 5.8.6 (avoid `state` variables, `say`, defined-or `//`, named regex captures, modern unicode properties). Compatibility is mechanically enforced in CI and verified via `scripts/check_minimum_version.pl`.
3. **Surgical Changes & Source Editing**: Touch only lines necessary for requested features or fixes. Do not reformat unrelated subroutines or comments. When modifying functionality, edit the appropriate source file in `src/*.pl` and run `perl build.pl` to regenerate `code-agent.pl`.
4. **Preserve Raw STDIN / UTF-8 Separation**: Keep STDIN as raw bytes to prevent multibyte boundary corruption in Perl 5.8.6 PerlIO. Decode explicitly at line or buffer boundaries.
5. **Preserve User Confirmations on Side Effects**: All filesystem modifications (`write_file`, `edit_file`), command executions (`run_shell`), and remote MCP tool calls (`mcp__<server>__<tool>`) MUST check user permissions via `confirm_tool()`, which respects `$AUTO_MODE` (controlled by `/auto` and `/manual` slash commands or `$ENV{CODE_AUTO_MODE}` with fallback to `$ENV{CLAUDE_AUTO_MODE}`) and delegates to interactive `confirm()` when in manual mode. Outputs from remote MCP tools and file/shell executions must remain protected via untrusted output spotlighting (`<untrusted_tool_output>`). Direct user prompts (e.g. saving API keys) must continue using `confirm()`.
6. **Preserve Strict Tool Pairing During Compaction**: When managing session context and compaction (`compact_session_history`), every `tool_result` block MUST remain paired with its corresponding `tool_use_id` and retain its role in the message sequence. Never produce orphaned tool uses or results.
7. **500-Line Maximum File Size**: Hand-maintained Perl files (`build.pl`, `src/*.pl`, `t/*.t`, `scripts/*.pl`, `examples/hooks/*.pl`) MUST NOT exceed 500 lines (excluding the generated `code-agent.pl` artifact). Split oversized files along functional boundaries rather than growing them past 500 lines. Enforced via `scripts/check_line_limit.pl` and `t/file_line_limit.t`.

---

## 5. Automatic Context & Graph Maintenance (Post-Change Instruction)

> [!IMPORTANT]
> **Always Keep Context & Symbol Graphs In Sync**:
> If any code was created, modified, or deleted during your task, you MUST refresh the symbol graph and context artifacts.

Run the following update sequence:

```bash
# 1. Rescan AST and update symbol/call graphs
python3 ~/.claude/skills/codebase-context-generator/scripts/ast_scanner.py --root .
python3 ~/.claude/skills/codebase-context-generator/scripts/dependency_graph.py --manifest .context_cache/ast_manifest.json
python3 ~/.claude/skills/codebase-context-generator/scripts/symbol_graph.py \
  --manifest .context_cache/ast_manifest.json \
  --save-graph .context_cache/symbol_graph.json \
  --export-signatures context/signatures.md

# 2. Verify documentation integrity
python3 ~/.claude/skills/codebase-context-generator/scripts/verify_context.py --root .
```
