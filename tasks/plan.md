# Implementation Plan: Top 3 ROI Improvements for ppc-code-ai-agent

## Overview
Implement the top 3 highest-ROI tool and stability improvements identified in the codebase audit for `ppc-code-ai-agent` on Mac OS X 10.4 Tiger (PowerPC G3/G4/G5) running standard Perl 5.8.6:
1. **Shell Timeout & Enforced Output Cap in `run_shell`**: Prevent runaway commands from hanging the agent or crashing vintage machines with low RAM (256MB-512MB) through POSIX process-group timeouts and strict output truncation (default 8KB).
2. **Dedicated Pure-Perl `grep` & `glob` File Search Tools**: Eliminate token waste and expensive shell invocations for code exploration. Permit these read-only search tools in the isolated 'plan' sub-agent.
3. **Dedicated `fetch_url` Web Tool**: Allow direct fetching of documentation and web APIs by reusing the bundled TLS 1.2/1.3 `curl` binary and `cacert.pem` with timeout, size caps, and prompt injection defense fences.

All changes maintain 100% pure Perl 5.8.6 compatibility (no external CPAN modules), zero stderr leakage, untrusted output spotlighting (`<untrusted_tool_output>`), and seamless provider-agnostic operation across Anthropic, Gemini, and OpenAI adapters.

---

## Architecture Decisions

### 1. Process-Group Timeout & Buffer-Capped Execution in `run_shell`
- **Hang Prevention**: Shell commands are executed in a dedicated child process group (`POSIX::setsid()` or `setpgrp(0, 0)`), allowing the agent to terminate the entire process subtree (`kill('KILL', -$pid)`) if execution exceeds a timeout (default 30 seconds, configurable via `$ENV{CLAUDE_SHELL_TIMEOUT}` or tool parameter `timeout`).
- **Memory & Output Cap**: Commands write stdout/stderr directly to a secure temporary file (`_create_secure_tempfile('shell', '.txt')`). The parent process reads at most `$max_output + 1` bytes (default 8,192 bytes / 8KB, configurable via `$ENV{CLAUDE_SHELL_MAX_OUTPUT}` or tool parameter `max_output`), preventing memory exhaustion on vintage hardware even if a command emits megabytes of data.
- **Graceful Truncation Notice**: When output exceeds the limit, it is cleanly truncated with an appended notice: `\n\n[Output truncated: exceeded 8192 bytes limit. Use specific filters, grep, or head/tail.]`.
- **Fallback**: If `fork()` is unavailable (e.g. system resource exhaustion), fall back to `eval` with `alarm()` signal handling.

### 2. Pure-Perl `grep` and `glob` Search Tools
- **Tool Definitions**:
  - `grep`: Searches file contents using Perl regular expressions. Parameters: `pattern` (required), `path` (default `.`), `glob` (optional file mask), `case_sensitive` (default `1`), `max_matches` (default 50). Returns `path:line_number:matched_line`.
  - `glob`: Discovers filenames matching wildcard patterns (`**/*.pl`, `*.txt`, etc.). Parameters: `pattern` (required), `path` (default `.`), `max_results` (default 100).
- **Pure-Perl Implementation**: Uses core `File::Find` for directory traversal without spawning child processes. Efficiently skips binary files (`-B` or null bytes) and noisy directories (`.git`, `node_modules`, `.context_cache`).
- **Sub-Agent Permissions**:
  - Add `grep` and `glob` to `@plan_tools` in `get_subagent_tools('plan')`.
  - Update `_execute_subagent_tool_call` to permit `grep` and `glob` under `subagent_type eq 'plan'`.
  - Both tools are strictly read-only and safe for exploration.
- **Security Fencing**: Register `grep` and `glob` in `%UNTRUSTED_OUTPUT_TOOLS` so returned file content/names are wrapped in `<untrusted_tool_output tool="...">` tags.

### 3. Dedicated `fetch_url` Tool Reusing Bundled Toolchain
- **Tool Definition**:
  - `fetch_url`: Downloads web pages or API endpoints. Parameters: `url` (required, `http://` or `https://`), `max_bytes` (default 32,768 / 32KB), `timeout` (default 15s).
- **Transport Execution**: Reuses `$CURL` and `$CACERT` via temporary curl config (`-K`), passing `--max-time`, `-L` (follow redirects up to 5), and `--cacert` for TLS.
- **Safety & Injection Defense**:
  - Confirmed via `confirm_tool("Fetch URL: $url")` (automatically approved in `$AUTO_MODE`).
  - Added to `%UNTRUSTED_OUTPUT_TOOLS` to protect against web-based prompt injection.
  - Excluded from 'plan' sub-agents (strictly local read-only exploration).

### 4. UI & Visual Integration
- Provide concise, 80-column terminal-friendly summaries in `format_tool_summary` (`src/ui.pl`):
  - `grep`: `grep   "pattern"   path`
  - `glob`: `glob   "*.pl"   src`
  - `fetch_url`: `fetch_url   https://...`
- Update system prompts (`$SYSTEM_PROMPT`, `$SUBAGENT_PLAN_PROMPT`, `$SUBAGENT_BUILD_PROMPT`) and `<tool_boundaries>` in `src/prompts.pl`.

---

## Dependency Graph

```
           ┌────────────────────────┐
           │ Phase 1: Shell Hardening│
           │ (Timeout & 8KB Cap)    │
           └───────────┬────────────┘
                       │
         ┌─────────────┴─────────────┐
         ▼                           ▼
┌─────────────────────────┐ ┌─────────────────────────┐
│ Phase 2: Search Tools   │ │ Phase 3: fetch_url Tool │
│ (pure-Perl grep/glob &  │ │ (bundled curl + cacert  │
│  'plan' permissions)    │ │  & injection defense)   │
└────────────┬────────────┘ └────────────┬────────────┘
             │                           │
             └─────────────┬─────────────┘
                           ▼
           ┌─────────────────────────────┐
           │ Phase 4: Integration, Build │
           │ & Context Maintenance       │
           └─────────────────────────────┘
```

---

## Task List

### Phase 1: Shell Execution Hardening (Timeout & Output Cap)

#### Task 1: Shell Execution Timeout & Process Group Management
**Description:** Implement process-group isolation and configurable timeouts in `_tool_run_shell` to prevent runaway child commands from freezing the interactive agent.

**Acceptance criteria:**
- [ ] `run_shell` terminates child processes when elapsed time exceeds configured timeout (default 30 seconds or `timeout` parameter).
- [ ] Entire process group is killed via `kill('KILL', -$pid)` to prevent orphaned background children.
- [ ] Returns clear error: `Command timed out after X second(s).` along with any partial output captured before the timeout.
- [ ] Honors `$ENV{CLAUDE_SHELL_TIMEOUT}` and per-call `timeout` parameter in tool input schema.

**Verification:**
- [ ] Tests pass: `prove -I. t/shell_timeout_truncation.t` with simulated long-running commands (`sleep 5`).
- [ ] Existing shell execution tests pass: `prove -I. t/auto_manual_commands.t t/tool_read_edit_file.t`.

**Dependencies:** None

**Files likely touched:**
- `src/tools.pl`
- `src/header.pl`
- `t/shell_timeout_truncation.t`

**Estimated scope:** Small (2 files + 1 test file)

---

#### Task 2: Output Buffer Cap & Safe Truncation
**Description:** Enforce a strict output capture cap (default 8KB / 8192 bytes) on `run_shell` stdout/stderr, reading at most `$max_output + 1` bytes into Perl memory and appending a truncation indicator.

**Acceptance criteria:**
- [ ] `run_shell` truncates output exceeding `$max_output` (default 8,192 bytes or `$ENV{CLAUDE_SHELL_MAX_OUTPUT}`).
- [ ] Appends explicit warning: `\n\n[Output truncated: exceeded 8192 bytes limit. Use specific filters, grep, or head/tail.]`.
- [ ] Output under the limit is returned completely without modification or truncation warnings.
- [ ] Does not buffer unbounded data in Perl memory even if the command produces megabytes of output.

**Verification:**
- [ ] Tests pass: `prove -I. t/shell_timeout_truncation.t` verifying output truncation at exactly 8192 bytes.
- [ ] Build succeeds: `perl build.pl && perl -c code-agent.pl`.

**Dependencies:** Task 1

**Files likely touched:**
- `src/tools.pl`
- `t/shell_timeout_truncation.t`

**Estimated scope:** Small (1 source file + 1 test file)

---

### Checkpoint: Foundation (Phase 1)
- [ ] `prove -I. t/shell_timeout_truncation.t` passes all assertions.
- [ ] Zero regressions in `t/auto_manual_commands.t` and `t/tool_read_edit_file.t`.
- [ ] `perl scripts/check_minimum_version.pl --perl 5.008006 src/*.pl` passes.

---

### Phase 2: Dedicated Pure-Perl File Search Tools (grep & glob)

#### Task 3: Pure-Perl `grep` Tool with Regex Matching & Line Numbers
**Description:** Implement a pure-Perl file search tool (`grep`) using `File::Find` that searches text files for regex matches and formats results with line numbers (`path:line:content`).

**Acceptance criteria:**
- [ ] `grep` tool added to `@TOOLS` with schema: `pattern` (required), `path`, `glob`, `case_sensitive`, `max_matches`.
- [ ] Pure Perl implementation scanning line-by-line via `File::Find`; skips binary files (`-B` / null bytes) and noisy dirs (`.git`, `node_modules`, `.context_cache`).
- [ ] Returns `path:line:content` formatted output, capped at `max_matches` (default 50) with truncation notice.
- [ ] Registered in `%UNTRUSTED_OUTPUT_TOOLS` for automatic `<untrusted_tool_output>` fencing.
- [ ] Compact UI summary formatted in `src/ui.pl` (`_summary_grep`).

**Verification:**
- [ ] Tests pass: `prove -I. t/tool_search.t` testing regex matching, line numbers, file filtering, and limits.
- [ ] Parameter alias support verified (`pattern`/`regex`/`query`, `path`/`dir`/`file`).

**Dependencies:** None (can run in parallel with Phase 1)

**Files likely touched:**
- `src/tools.pl`
- `src/ui.pl`
- `t/tool_search.t`

**Estimated scope:** Medium (2 source files + 1 test file)

---

#### Task 4: Pure-Perl `glob` Tool & 'plan' Sub-Agent Permissions
**Description:** Implement a pure-Perl file discovery tool (`glob`) supporting recursive wildcards (`**/*.pl`, `*.txt`) and permit both `grep` and `glob` in read-only 'plan' sub-agents.

**Acceptance criteria:**
- [ ] `glob` tool added to `@TOOLS` with schema: `pattern` (required), `path`, `max_results`.
- [ ] Resolves recursive wildcards (`**`) and standard glob patterns using `File::Find` in pure Perl 5.8.6.
- [ ] Returns sorted relative file paths up to `max_results` (default 100) with limit notice.
- [ ] Registered in `%UNTRUSTED_OUTPUT_TOOLS`.
- [ ] Permitted in 'plan' subagents: update `get_subagent_tools('plan')`, `_execute_subagent_tool_call`, and prompts in `src/prompts.pl`.
- [ ] Update `t/subagents.t` tool assertions to expect `glob` and `grep` in `plan_tools`.

**Verification:**
- [ ] Tests pass: `prove -I. t/tool_search.t t/subagents.t`.
- [ ] Plan sub-agent can execute `grep` and `glob` without receiving permission errors.

**Dependencies:** Task 3

**Files likely touched:**
- `src/tools.pl`
- `src/ui.pl`
- `src/prompts.pl`
- `t/tool_search.t`
- `t/subagents.t`

**Estimated scope:** Medium (3 source files + 2 test files)

---

### Checkpoint: Search Tools (Phase 2)
- [ ] `prove -I. t/tool_search.t` and `t/subagents.t` pass.
- [ ] `grep` and `glob` output is properly XML-fenced against prompt injection.
- [ ] `perl build.pl --check` succeeds.

---

### Phase 3: Dedicated `fetch_url` Tool

#### Task 5: Toolchain curl Integration & URL Validation
**Description:** Implement the `fetch_url` tool utilizing the bundled TLS 1.2/1.3 `curl` and Mozilla root certificate bundle (`cacert.pem`).

**Acceptance criteria:**
- [ ] `fetch_url` tool added to `@TOOLS` with schema: `url` (required), `max_bytes`, `timeout`.
- [ ] Validates URL protocol strictly (only `http://` and `https://` permitted; rejects `file://`, local sockets, etc.).
- [ ] Executes HTTP GET via `$CURL` with `--max-time`, `--location` (redirect follow), and `--cacert "$CACERT"` for HTTPS.
- [ ] Requires interactive confirmation `confirm_tool("Fetch URL: $url")` (auto-approved in `$AUTO_MODE`).
- [ ] Returns clear error details on non-2xx HTTP response or connection failure.

**Verification:**
- [ ] Tests pass: `prove -I. t/tool_fetch_url.t` with mock curl verifying CLI arguments, timeout, and redirect handling.
- [ ] UI summary formatted in `src/ui.pl` (`_summary_fetch_url`).

**Dependencies:** None

**Files likely touched:**
- `src/tools.pl`
- `src/ui.pl`
- `t/tool_fetch_url.t`

**Estimated scope:** Medium (2 source files + 1 test file)

---

#### Task 6: Prompt Injection Defense & Size Truncation for `fetch_url`
**Description:** Enforce prompt injection defense fencing and response size limits for external web data.

**Acceptance criteria:**
- [ ] `fetch_url` registered in `%UNTRUSTED_OUTPUT_TOOLS` so responses are wrapped in `<untrusted_tool_output tool="fetch_url">`.
- [ ] Any embedded closing tags (`</untrusted_tool_output>`) in downloaded web content are properly escaped (`<\untrusted_tool_output>`).
- [ ] Caps response body at `max_bytes` (default 32,768 bytes / 32KB) with explicit truncation warning.
- [ ] Binary / non-text content detected and cleanly reported.

**Verification:**
- [ ] Tests pass: `prove -I. t/tool_fetch_url.t t/prompt_injection.t`.
- [ ] Verify HTML with embedded `<untrusted_tool_output>` tags cannot break the fence boundary.

**Dependencies:** Task 5

**Files likely touched:**
- `src/tools.pl`
- `t/tool_fetch_url.t`
- `t/prompt_injection.t`

**Estimated scope:** Small (1 source file + 2 test files)

---

### Checkpoint: Web Fetching (Phase 3)
- [ ] `prove -I. t/tool_fetch_url.t` and `t/prompt_injection.t` pass.
- [ ] Safe fallback on TLS / connection errors.

---

### Phase 4: Integration, Build Sync & Context Maintenance

#### Task 7: Update Documentation, Prompts & Rebuild Standalone Agent
**Description:** Update user documentation, system prompts, tool boundaries, and assemble the distribution script `code-agent.pl`.

**Acceptance criteria:**
- [x] Update `$SYSTEM_PROMPT`, `$SUBAGENT_PLAN_PROMPT`, `$SUBAGENT_BUILD_PROMPT`, and `<tool_boundaries>` in `src/prompts.pl`.
- [x] Update `README.md` and `README.txt` documenting `grep`, `glob`, `fetch_url`, shell timeout, and output cap.
- [x] Run `perl build.pl` to compile modular sources into `code-agent.pl` with `chmod 0755`.
- [x] Verify `perl build.pl --check` exits with 0.

**Verification:**
- [x] `perl build.pl --check` passes.
- [x] `perl -c code-agent.pl` passes syntax verification.

**Dependencies:** Tasks 1-6

**Files likely touched:**
- `src/prompts.pl`
- `README.md`
- `README.txt`
- `code-agent.pl`

**Estimated scope:** Medium (4 files)

---

#### Task 8: Verification Suite & Context/Symbol Graph Synchronization
**Description:** Run full test suite, verify strict Perl 5.8.6 compatibility across all files, and update AST/symbol context graphs.

**Acceptance criteria:**
- [x] Full test suite passes: `prove -I. t/*.t`.
- [x] Compatibility checker passes: `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl`.
- [x] AST and dependency graphs refreshed via `ast_scanner.py`, `dependency_graph.py`, and `symbol_graph.py`.
- [x] Context documentation verified: `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .`.

**Verification:**
- [x] All verification commands exit with code 0.

**Dependencies:** Task 7

**Files likely touched:**
- `context/signatures.md`
- `context/modules.md`
- `context/architecture.md`
- `.context_cache/`

**Estimated scope:** Small (Documentation & toolchain execution)

---

### Checkpoint: Complete (Phase 4)
- [x] All 8 tasks completed and verified.
- [x] Zero external dependencies added (pure Perl 5.8.6 standard library only).
- [x] Ready for review and commit.

---

## Risks and Mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Process group `kill('KILL', -$pid)` behavior differs on older Mac OS X Tiger kernel | Med | Use `POSIX::setsid()` in child; fallback to killing direct `$pid` if process group kill returns error. Test with standard POSIX signals. |
| Large directory traversal in `grep`/`glob` consumes high CPU/memory on G4 | High | Skip hidden/build dirs (`.git`, `node_modules`, `.context_cache`) by default; limit search depth and enforce `max_matches`/`max_results` caps. |
| Memory bloat from huge file reading in `grep` | Med | Read files line-by-line (`while (my $line = <$fh>)`) instead of slurp into memory. Skip files larger than 2MB or marked as binary. |
| Malicious or runaway web responses in `fetch_url` | High | Enforce `--max-time` on curl, read response with strict byte limit (32KB default), and escape tags via `<untrusted_tool_output>` fences. |
| Existing tests fail due to changes in `@TOOLS` count or subagent tools | Med | Update `t/subagents.t`, `t/mcp.t`, and `t/tool_call_visuals.t` to explicitly account for new built-in tools. |

---

## Open Questions
- None. Requirements and interfaces are fully constrained by pure Perl 5.8.6 standard library and Tiger compatibility rules.
