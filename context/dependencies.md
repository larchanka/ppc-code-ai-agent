# Dependencies & Ecosystem

This document inventories internal module relationships, system toolchains, bundled binaries, and external network APIs.

---

## Internal Dependency Graph

- **Application Entrypoint**:
  - [`code-agent.pl`](../code-agent.pl): Standalone agent. Invokes `curl` (bundled PowerPC binary on OS X 10.4/10.5, or system `curl` on modern macOS and Linux) via shell/exec for HTTPS operations.
- **Installer Entrypoint**:
  - [`Install.command`](../Install.command): Copies and provisions `code-agent.pl`, `curl`, and `cacert.pem` into `$HOME/.code-agent/toolchain` and `$HOME/.code-agent/build` for PowerPC Tiger, removing old standalone directories if present.
  - [`modern-install.command`](../modern-install.command): Provisions `code-agent.pl` and `cacert.pem` into `$HOME/.code-agent/build` using system `curl` and `perl` on modern macOS and Linux.
- **Generated Wrapper**:
  - `$HOME/bin/code` and `$HOME/bin/code-agent`: Sourced shell wrappers pointing to `$HOME/.code-agent/env`, curl, and `$HOME/.code-agent/build/code-agent.pl`.
- **System Detection Utility**:
  - [`scripts/detect_system_info.pl`](../scripts/detect_system_info.pl): Standalone pure-Perl hardware and software detection script called during installation or via CLI to generate `system.info`.
- **Environment, Session & MCP Configuration**:
  - `$HOME/.code-agent/env`: Persistent credentials and preferences file (`0600` permissions). Sourced by wrapper scripts and parsed by `src/header.pl`. Legacy files are migrated on installation.
  - `$HOME/.code-agent/system.info`: Persistent system environment profile (`0644` permissions). Created during installation or on demand; read by `src/system_info.pl` to build dynamic system prompts (overridable via `CODE_SYSTEM_INFO_FILE` / `CLAUDE_SYSTEM_INFO_FILE`).
  - `$HOME/.code-agent/mcp.json` / `mcp_servers.json`: Persistent MCP server configuration file discovered by `src/mcp.pl` (or configured via `CODE_MCP_CONFIG` / `CLAUDE_MCP_CONFIG` / `CODE_MCP_SERVERS` / `CLAUDE_MCP_SERVERS`).
  - `$HOME/.code-agent/hooks/<event>.pl`: Optional user lifecycle hook scripts run by `src/hooks.pl` (`CODE_HOOKS_DIR`, `CODE_HOOKS`, `CODE_HOOK_TIMEOUT`); examples in [`examples/hooks/`](../examples/hooks/). The example audit hook writes `~/.code-agent/audit.jsonl` (`CODE_AUDIT_LOG`).
  - `$HOME/.code-agent/sessions/`: Persistent session storage directory containing `<id>.json` files (`0600` permissions, schema version 1) and cached `index.json`.

---

## Third-Party Libraries & Bundled Assets

| Asset / Library | Type | Purpose | Key Usage Files |
| :--- | :--- | :--- | :--- |
| [`curl`](../curl) | Prebuilt PPC Darwin binary | Bundled TLS 1.2/1.3-capable HTTPS transport for PowerPC Mac OS X 10.4 Tiger / 10.5 Leopard (statically linked against OpenSSL 1.0.2u) | [`Install.command`](../Install.command), [`code-agent.pl`](../code-agent.pl) |
| `curl` (system) | Host System Utility (macOS / Linux) | Native TLS-capable HTTPS transport used on modern macOS and Linux (minimal Linux images such as Alpine may require installing `curl` alongside `perl`) | [`modern-install.command`](../modern-install.command), [`code-agent.pl`](../code-agent.pl) |
| [`cacert.pem`](../cacert.pem) | CA Cert Bundle | Mozilla root certificates for verifying TLS certificates | [`Install.command`](../Install.command), [`modern-install.command`](../modern-install.command), [`code-agent.pl`](../code-agent.pl) |
| `Encode` | Perl Core Module | Character set conversion (UTF-8) with fallback handling (`FB_DEFAULT`) | [`code-agent.pl`](../code-agent.pl) |
| `stty` | POSIX/Unix System Utility (macOS / Linux) | Terminal line discipline configuration (raw mode, echo toggling) | [`code-agent.pl`](../code-agent.pl), [`Install.command`](../Install.command), [`modern-install.command`](../modern-install.command) |

---

## External Services & Network APIs

| Endpoint | Protocol | Provider | Purpose |
| :--- | :--- | :--- | :--- |
| `https://api.anthropic.com/v1/messages` | HTTPS (TLS 1.2/1.3) | Anthropic | Claude 3.5 Sonnet / Claude Sonnet 4.5 LLM chat completions and tool calls |
| `https://generativelanguage.googleapis.com/v1beta/models/{MODEL}:generateContent` | HTTPS (TLS 1.2/1.3) | Google | Gemini models (`gemini-3.5-flash-lite`, etc.) chat and tool use |
| `http://{LAN_HOST}:{PORT}/v1/chat/completions` | HTTP/HTTPS | Local / Self-Hosted | OpenAI-compatible local LLM endpoints (Ollama, llama.cpp, LM Studio) |
| `http://{HOST}:{PORT}/...` | HTTP/HTTPS (JSON-RPC 2.0) | Remote MCP Servers | Model Context Protocol dynamic tool discovery (`tools/list`) and execution (`tools/call`) |
