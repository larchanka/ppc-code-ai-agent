# Agent Instructions & Codebase Guidelines

## 1. Project Overview
`ppc-code-ai-agent` is a lightweight (~9–15 MB RAM), zero-dependency terminal AI coding agent written in pure **Perl 5.8.6** for vintage PowerPC Macs (Mac OS X 10.4 Tiger / 10.5 Leopard), minimal Linux distros, and modern macOS/Linux.

---

## 2. Essential Commands & Verification

Run all commands from the repository root:

```bash
# Build & verify standalone artifact (code-agent.pl) from src/*.pl
perl build.pl
perl build.pl --check
perl -c code-agent.pl

# Verify strict Perl 5.8.6 syntax compatibility & 500-line file limit
perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl
perl scripts/check_line_limit.pl

# Run full test suite
prove -I. t/*.t
```

- **Execution**: `perl code-agent.pl [--session <id> | -c | --continue] [-p <prompt> | --print <prompt>]` (config loaded from `~/.code-agent/env` with `CODE_*` taking precedence over legacy `CLAUDE_*` fallbacks; `%ENV` overrides file entries). `-c`/`--continue` resumes the latest session for the current working directory (falling back to a new session if none exists) and is mutually exclusive with `--session`; `-p`/`--print` runs one prompt non-interactively and exits (set `CODE_AUTO_MODE=1` for headless tool runs without interactive confirmation).
- **Build options**: `build.pl` also accepts `--src-dir <dir>` and `--output <file>`.

---

## 2. Context & Reference Documentation

Detailed architecture, module catalogs, env vars, and feature specs live in `context/` and `README.md`:

- [**context/index.md**](./context/index.md) — Documentation map and quick index
- [**context/architecture.md**](./context/architecture.md) — System design, subsystems, MCP 2.0, sessions, and data flows
- [**context/modules.md**](./context/modules.md) — All 18 `src/*.pl` modules, lifecycle hooks (`src/hooks.pl`), and public interfaces
- [**context/signatures.md**](./context/signatures.md) — Searchable index of all function signatures
- [**context/dependencies.md**](./context/dependencies.md) — Internal call graphs and dependencies
- [**context/conventions.md**](./context/conventions.md) — Code style, error handling, and test standards
- [**README.md**](./README.md) — User guide, all `CODE_*` / `CLAUDE_*` env vars, slash commands, and hooks protocol

---

## 3. Agent Rules & Operational Constraints

1. **Zero External Perl Dependencies**: `code-agent.pl` MUST remain 100% self-contained in standard Perl 5.8.6. Never introduce CPAN or non-core modules (e.g., `JSON::XS`, `JSON::PP`, `LWP::UserAgent`, `Mojo::*`).
2. **Mac OS X 10.4 Tiger Compatibility**: Do not use Perl features newer than 5.8.6 (avoid `state`, `say`, `//`, named regex captures, modern Unicode properties). Verified via `scripts/check_minimum_version.pl`.
3. **Surgical Changes & Source Editing**: Edit modular files in `src/*.pl` (not `code-agent.pl` directly) and run `perl build.pl` to regenerate `code-agent.pl`. Touch only lines needed for the task.
4. **Preserve Raw STDIN / UTF-8 Separation**: Keep STDIN as raw bytes to prevent multibyte boundary corruption in Perl 5.8.6 PerlIO; decode explicitly at line or buffer boundaries.
5. **Preserve User Confirmations & Spotlighting**: File modifications (`write_file`, `edit_file`), shell execution (`run_shell`), and remote MCP calls (`mcp__<server>__<tool>`, `mcp_read_resource`) MUST gate via `confirm_tool()`, and untrusted outputs MUST remain wrapped in `<untrusted_tool_output>`. Direct user prompts must use `confirm()`.
6. **Preserve Strict Tool Pairing During Compaction**: `compact_session_history()` MUST keep every `tool_result` paired with its `tool_use_id` in the message sequence.
7. **500-Line Maximum File Size**: Hand-maintained Perl files (`build.pl`, `src/*.pl`, `t/*.t`, `scripts/*.pl`, `examples/hooks/*.pl`) MUST NOT exceed 500 lines (excluding `code-agent.pl`). Enforced via `scripts/check_line_limit.pl` and `t/file_line_limit.t`.

---

## 4. Post-Change Context & Graph Maintenance

If any code was created, modified, or deleted, refresh the symbol graph and verify context integrity:

```bash
python3 ~/.gemini/config/skills/codebase-context-generator/scripts/ast_scanner.py --root .
python3 ~/.gemini/config/skills/codebase-context-generator/scripts/dependency_graph.py --manifest .context_cache/ast_manifest.json
python3 ~/.gemini/config/skills/codebase-context-generator/scripts/symbol_graph.py \
  --manifest .context_cache/ast_manifest.json \
  --save-graph .context_cache/symbol_graph.json \
  --export-signatures context/signatures.md
python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .
```
