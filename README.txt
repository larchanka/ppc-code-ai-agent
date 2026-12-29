PPCodeAgent -- Lightweight, Portable, Environment-Aware AI Coding Agent
======================================================================
Lightweight. Portable. Environment-aware.
Modern AI. Vintage Hardware. Minimal Footprint.
"A modern AI coding agent that doesn't need a modern computer."

OVERVIEW
--------
PPCodeAgent is a pure-Perl 5.8.6 AI coding agent with zero CPAN dependencies
and a ~9-15 MB RAM process footprint. It runs anywhere Perl 5.8.6+ and curl
are available -- from vintage PowerPC Macs (Mac OS X 10.4 Tiger / 10.5
Leopard) to minimal Linux distributions and modern macOS/Linux.

- Proven on Real Vintage Hardware: On a PowerPC G4 running Mac OS X Leopard,
  PPCodeAgent used autonomous sub-agents to build a playable game end-to-end.
- Environment-Aware: Detects host OS, CPU, RAM, shell, HTTPS curl support,
  and Perl/Python runtimes into ~/.code-agent/system.info, injects
  <system_environment> rules into the prompt, and exposes /sysinfo so
  generated code actually runs on the target machine.
- Honest Resource Model: LLM inference runs remotely (Anthropic Claude,
  Google Gemini, or LAN Ollama / llama.cpp), while the local agent loop,
  file I/O, shell, and sub-agent orchestration stay in a ~9-15 MB Perl
  process (separate from spawned child processes and remote MCP servers).

HOW TO INSTALL
--------------
No Node.js, Python 3, Xcode, MacPorts, Homebrew, or CPAN required.

Option A -- Linux (Minimal / Legacy / Modern) & Modern macOS:
1. Ensure "perl" (5.8.6+) and "curl" are installed. On minimal images such
   as Alpine Linux, install them first:
       apk add perl curl bash
   (Or run "perl code-agent.pl" directly with only perl and curl.)
2. Run the installer:
       ./modern-install.command

Option B -- PowerPC Mac (Mac OS X 10.4 Tiger / 10.5 Leopard):
1. Copy this folder to your PowerPC Mac (USB, AFP/SMB, FTP, or Target Disk).
2. Double-click "Install.command" or run "./Install.command" in Terminal
   (deploys the bundled TLS 1.2/1.3 PowerPC curl and cacert.pem).

Finish Setup:
- Choose Anthropic (Claude) or Gemini (Google -- free tier, no credit card)
  and enter your API key. (Local OpenAI-compatible endpoints can be
  configured afterward via /openai or ~/.code-agent/env.)
- When setup finishes, open a NEW terminal window and run:
      code
  (or "code-agent" if VS Code is installed, or "perl code-agent.pl").

USING THE AGENT
---------------
Chat naturally or enter slash commands at the prompt:
- /new     : Start a new conversation (clears history, resets context)
- /session : Switch or delete saved session (/session <id>, delete <id>)
- /sessions: Interactive menu to browse recent sessions (/sessions [all])
- /compact : Compact history by truncating older tool outputs
- /stats   : View session statistics (duration, tokens, turns, tools)
- /sysinfo : View detected hardware & OS environment table (alias: /system)
- /models  : View and switch available AI models
- /ctx     : View or set max output tokens (default: 16k; e.g. /ctx 64k)
- /mcp     : Manage remote MCP servers (/mcp list, add, remove, refresh, skills)
- /claude  : Switch to Anthropic Claude
- /gemini  : Switch to Google Gemini
- /openai  : Switch to OpenAI/local endpoint (prompts URL; alias: /local)
- /auto    : Enable autonomous mode (run tools without confirmation)
- /manual  : Enable manual mode (require confirmation for side effects)
- /help    : Show available commands
- exit     : Exit the agent (or press Ctrl-D)

Keyboard shortcuts:
- Esc x 2 (within 0.5s) : Interrupt an in-progress request cleanly and return
                          to the User> prompt (stops streaming/API calls,
                          shell/fetch_url processes, MCP tasks, and sub-agents)
- Left / Right Arrow    : Move cursor in the input line (UTF-8 aware)
- Up / Down Arrow       : Cycle session history (or navigate /models, /sessions)
- Esc / Ctrl-C          : Cancel interactive menus (/models, /sessions) or setup
- Ctrl-D (empty line)   : Save session and exit

Command-line options:
    code --session <id>           Resume a specific session by ID or prefix
    code -c  (or --continue)      Resume latest session in current directory
                                  (starts a new session if none exists)
    code -p '<prompt>'            Run a single prompt non-interactively,
         (or --print '<prompt>')  print response, save session, and exit
    code -c -p '<follow up>'      Resume latest project session (or start new)
                                  and run a single follow-up prompt
    (Use "perl code-agent.pl ..." if running without installing the wrapper.)
    Note: --session and -c/--continue cannot be used together. For headless
    -p/--print runs that modify files or run shell/MCP tools, set
    CODE_AUTO_MODE=1 to auto-approve tool confirmations.

The agent can autonomously delegate tasks to isolated sub-agents ("plan"
for read-only exploration, "build" for implementation) to keep main context
clean and fast on constrained CPUs.

AGENT TOOLS & CAPABILITIES
--------------------------
Nine native tools (plus optional remote MCP tools):
- read_file      : Read file contents, with optional line range slices
- write_file     : Create or overwrite files
- edit_file      : Surgically replace, insert, or delete line ranges
- list_dir       : Browse directories and inspect repository structure
- grep           : In-process pure-Perl regex search with line numbers
                   (path:line:match) and optional glob filter; zero fork
- glob           : Pure-Perl recursive wildcard discovery (**/*.pl, *.txt)
- run_shell      : Run host shell commands with process-group timeout
                   (default 30s) and 8 KB cap to avoid hangs and OOMs
- fetch_url      : Fetch web pages or APIs over TLS 1.2/1.3 (system curl or
                   bundled PPC curl), 32 KB cap, and injection fencing
- invoke_subagent: Delegate to isolated "plan" (read-only) or "build"
                   sub-agents with dedicated 50-turn budgets and optional
                   custom "model" override (defaults to main agent model)

SESSION PERSISTENCE & RESUMPTION
--------------------------------
Sessions auto-save as schema-v1 JSON (0600) under ~/.code-agent/sessions/
with a rebuildable index.json:
- Short session IDs: MMDD-XXXX (e.g. 1128-a1b2)
- Automatic titles : Generated after the first assistant turn (< 25 chars)
- Automatic saving : Triggers after each assistant turn and upon exit
- Fast switching   : "/session <id>" (exact or unique prefix), "/sessions"
- Retention pruning: Keeps the most recent 100 sessions (configurable)

REMOTE MCP, INSTRUCTIONS & SKILLS
---------------------------------
Configure remote HTTP/JSON-RPC MCP servers in ~/.code-agent/mcp.json,
./mcp_servers.json, or environment variables:
{
  "mcpServers": {
    "weather": {
      "url": "http://192.168.1.50:8000/mcp",
      "headers": { "Authorization": "Bearer token123" }
    }
  }
}
Supports MCP 2.0 (2026-07-28 stateless server/discover, async tasks,
elicitation, and remote skills/list via mcp_read_resource) with automatic
fallback to MCP 1.x (2024-11-05). Custom instructions load automatically from
~/.agents/AGENTS.md and ./AGENTS.md. Reusable skills in ~/.agents/skills/<name>/SKILL.md and
./.agents/skills/<name>/SKILL.md are indexed by frontmatter and loaded on
demand via read_file.

COMPATIBILITY & HARDWARE TIERS
------------------------------
Strict compatibility floor: Mac OS X 10.4 Tiger (Perl 5.8.6).
- Modern Desktop / Server (4 GB+ RAM): Verified on modern macOS & Linux.
- PowerPC Flagship (512 MB - 1.5 GB RAM): Verified on PowerPC G4/G5 running
  Mac OS X 10.4.11 Tiger (iBook G4 PowerBook6,5) and 10.5 Leopard.
- Standard Legacy (2 GB RAM): Old x86/x64 laptops/PCs running Linux.
- Constrained (512 MB RAM): Raspberry Pi, old PC, Alpine Linux (primary
  minimal-Linux target; minimal images need "apk add perl curl").
- Extreme (128-256 MB RAM): Minimal Linux targets (Alpine, antiX, Tiny
  Core, Debian Minimal, Puppy Linux; OpenWrt experimental).

Providers: Anthropic API key (pay-as-you-go at console.anthropic.com),
Google Gemini API key (free tier at aistudio.google.com/apikey), or a local
LAN OpenAI-compatible server (Ollama / llama.cpp).

WHAT'S INSIDE
-------------
- code-agent.pl         : Standalone single-file Perl 5.8.6 agent (no CPAN)
- build.pl              : Pure-Perl build script assembling src/ into agent
- src/                  : 18 modular source files (header.pl,
                          system_info.pl, prompts.pl, json.pl, transport.pl,
                          providers.pl, models_menu.pl, session_store.pl,
                          session.pl, sessions_menu.pl, hooks.pl, tools.pl,
                          subagents.pl, mcp.pl, terminal.pl, markdown.pl,
                          ui.pl, main.pl)
- examples/hooks/      : Example lifecycle hook scripts (see LIFECYCLE HOOKS)
- scripts/              : Verification & utility scripts
                          (check_minimum_version.pl, detect_system_info.pl)
- Install.command       : Installer for PowerPC Mac OS X Tiger / Leopard
- modern-install.command: Installer for Linux & modern macOS (Intel / ARM)
- curl                  : Prebuilt TLS 1.2/1.3 curl for PowerPC Tiger
- cacert.pem            : Current Mozilla CA certificate bundle
- t/                    : 49 automated unit and integration test suites

CONFIGURATION & ENVIRONMENT
---------------------------
Settings and API keys live in ~/.code-agent/env (permissions 0600).
All CODE_* settings fall back automatically to legacy CLAUDE_* variables:

- CODE_PROVIDER                 : "gemini", "anthropic", or "openai"
- GEMINI_API_KEY                : Google Gemini API key
- GEMINI_THINKING               : Gemini extended thinking (1 or 0)
- ANTHROPIC_API_KEY             : Anthropic Claude API key
- OPENAI_BASE_URL               : Local/OpenAI URL (e.g. .../v1)
- OPENAI_API_KEY                : OpenAI/local key ("none" if unused)
- CODE_MODEL                    : Override active model name
- CODE_AUTO_MODE                : "1" autonomous, "0" manual confirmations
- CODE_STREAM                   : Real-time SSE streaming ("1" = on, "0" = off)
- CODE_MAX_RETRIES              : Max LLM API retries (default: 3)
- CODE_RETRY_DELAY              : Seconds between retries (default: 5)
- CODE_AUTO_COMPACT             : Enable auto compaction (default: 1)
- CODE_COMPACT_THRESHOLD_CHARS  : Auto-compact char limit (default: 100000)
- CODE_COMPACT_THRESHOLD_TURNS  : Auto-compact turn limit (default: 10)
- CODE_SHELL_TIMEOUT            : Shell timeout seconds (default: 30)
- CODE_SHELL_MAX_OUTPUT         : Shell output cap bytes (default: 8192)
- CODE_FETCH_MAX_OUTPUT         : fetch_url cap bytes (default: 32768)
- CODE_CURL                     : Custom path to TLS 1.2+ curl binary
- CODE_CACERT                   : Custom path to CA bundle (cacert.pem)
- CODE_SESSIONS_DIR             : Custom saved sessions directory
- CODE_MAX_SESSIONS             : Max saved sessions kept (default: 100)
- CODE_SESSION_AUTO_TITLE       : LLM session auto-titling (1 or 0)
- CODE_MCP_CONFIG               : Custom path to MCP JSON config file
- CODE_MCP_SERVERS              : Inline JSON string of MCP server defs
- CODE_MCP_TASK_TIMEOUT         : Async MCP task polling timeout (default: 120)
- CODE_SYSTEM_INFO_FILE         : Path to detected system.info profile
- CODE_HOOKS                    : "0" disables all hooks (default: enabled)
- CODE_HOOKS_DIR                : Hook scripts directory (~/.code-agent/hooks)
- CODE_HOOK_TIMEOUT             : Per-hook timeout seconds (default: 10)

Edit config: nano ~/.code-agent/env
Reset setup: rm -rf ~/.code-agent && ./modern-install.command
             (or ./Install.command on PowerPC Tiger / Leopard)
Legacy ~/.code-agent-env and ~/.claude-agent-env migrate automatically.

LIFECYCLE HOOKS
---------------
Hooks are your own Perl scripts, run at fixed events as "perl <script>" with
a JSON payload on stdin. Put them in ~/.code-agent/hooks/<event>.pl (override
the directory with CODE_HOOKS_DIR). A missing hook file is a silent skip.
Copy ready-made examples from examples/hooks/.

Events and what each hook may do:
- pre-tool-use       : block the tool call, or rewrite its input (updatedInput)
- user-prompt-submit : block the prompt, or append context (additionalContext)
- post-tool-use      : rewrite the result (updatedResult) or annotate it
                       (additionalContext); exit 2 becomes feedback appended
                       to the result, it does not block
- session-start      : context injection only (additionalContext, added to
                       the system prompt); source = startup|resume|new|switch
- session-end        : no effect; reason = exit|new|switch|delete

Deleting the current session fires session-end("delete") and then
session-start("new"). session-end("exit") fires on exit, /exit and EOF
(best-effort; not guaranteed on Ctrl+C). Sub-agents never fire session hooks.

Protocol: payload JSON on stdin (event, session_id, cwd, agent_type,
hook_version, plus tool_name/tool_input/tool_result/prompt/source/reason as
relevant). Env vars CODE_AGENT_HOOK_EVENT, _SESSION_ID, _CWD, _TOOL_NAME,
_AGENT_TYPE are set too, and CODE_AGENT_IN_HOOK=1 (recursion guard: an agent
started from a hook runs no hooks). Exit 0 = proceed, exit 2 = block (stderr
is the reason), other = error. Optional JSON on stdout: {"decision":"block",
"reason":"..."}, "updatedInput" (object), "updatedResult" (string),
"additionalContext" (string; capped at 8 KB). Keys an event may not use are
ignored with a warning.

The tool call shown on screen and the saved transcript show the input the
model sent, not the input rewritten by a pre-tool-use hook.

Safety: a hook runs only if it is under the hooks directory, is a regular
file (not a symlink), is owned by you and is not group/world-writable, and
its directory is owned by you and not group/world-writable. Otherwise it is
skipped with a warning.

Fail-open: a crash, bad exit code, timeout, invalid JSON, oversized output
or unsafe file prints a "[hook:<event>]" warning and the agent proceeds.
Timeout is CODE_HOOK_TIMEOUT seconds (default 10); a timeout kills the whole
process group, but grandchildren left running by a hook that exited normally
are NOT killed. Output caps (64 KB stdout, 8 KB stderr) are enforced on read;
the timeout bounds the disk a chatty hook can use.

CODE_HOOKS=0 is the kill switch; any other value counts as enabled.

Perl 5.8.6 has no JSON::PP (it arrived in 5.14), so hooks cannot rely on it:
use regexes on the stdin JSON and write output JSON by hand. The examples try
JSON::PP and fall back to regexes.

The examples are best-effort, not a sandbox. pre-tool-use.pl cannot see
through variable indirection, command substitution or encoded payloads; its
header lists the known gaps (rm -rf . , rm -rf /usr/local, rm -rf
/home/user, find / -delete, curl x | python3) and a deliberate false positive
(echo "curl x | sh"). post-tool-use.pl writes an audit log to
~/.code-agent/audit.jsonl (override with CODE_AUDIT_LOG).

BUILDING FROM SOURCE
--------------------
If modifying source files in src/:
1. perl build.pl                (assemble code-agent.pl)
2. perl build.pl --check        (verify source-to-artifact sync)
3. perl scripts/check_minimum_version.pl --perl 5.008006 \
       code-agent.pl build.pl src/*.pl scripts/*.pl
4. prove -I. t/*.t              (run all 49 test suites)

More details are in README.md and the project Wiki.
