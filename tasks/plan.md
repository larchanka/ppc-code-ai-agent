# Implementation Plan: System Info Detection & Dynamic System Prompts

## Overview
Currently, system and environment information (e.g. Mac OS X 10.4 Tiger, PowerPC G4, Bash 2.05b, Perl 5.8.6, Python 2.3) is hardcoded directly into the agent's system prompts in `src/prompts.pl`. However, users run this agent across different hardware and OS versions—such as Mac OS X 10.5.8 Leopard on an iBook G4 with Bash 3.2, Perl 5.8.8, and Python 2.5/2.7/3.10 (as evidenced by the user's terminal screenshot), as well as PowerPC G5s, Tiger G3s, modern Intel/Apple Silicon Macs, and Linux systems.

This plan implements dynamic hardware and software environment detection during installation, stores the detected profile in `~/.code-agent/system.info` as structured key-value data, displays a clean 80-column ASCII summary table, and builds customized system prompts at runtime. The implementation maintains 100% pure Perl 5.8.6 standard library compatibility (zero CPAN modules), preserves full backward compatibility with existing tests and defaults when `system.info` is absent, and integrates seamlessly into both vintage (`Install.command`) and modern (`modern-install.command`) installation workflows.

---

## Architecture Decisions

### 1. Data Model & File Specification (`~/.code-agent/system.info`)
The file will be stored at `$HOME/.code-agent/system.info` (with runtime override support via `$ENV{CLAUDE_SYSTEM_INFO_FILE}`).
The format is a clean, human-editable key-value text format (`Key: Value`) matching the 7 items displayed in the user's uploaded terminal capture:

```ini
OS: Mac OS X 10.5.8 Leopard (Build 9L31a) - Darwin 9.8.0
Host: ibook-g4-van-ibook.local, Power Macintosh
CPU: ppc7450 (PowerPC G4), 1 core
RAM: 768 MB (805306368 bytes)
Bash: 3.2.17(1)-release (powerpc-apple-darwin9)
Perl: v5.8.8 (darwin-thread-multi-2level)
Python: 2.5.1 (default python), 2.7.18, 3.10.20
```

- **Parsing**: Standard Perl 5.8.6 regex line parsing (`/^\s*([A-Za-z0-9_-]+)\s*:\s*(.*?)\s*$/`). Comments (`#`) and blank lines are ignored.
- **Serialization**: Writes standard key-value lines with atomic write/rename pattern and `chmod 0644`.

### 2. Modular Source Architecture & Build Integration
- Create new source module: `src/system_info.pl`.
- Placed in `build.pl` `@MODULES` between `src/header.pl` and `src/prompts.pl`:
  ```perl
  my @MODULES = (
      'src/header.pl',
      'src/system_info.pl',
      'src/prompts.pl',
      ...
  );
  ```
- This allows `src/prompts.pl` to use `system_info` functions during prompt composition without circular dependencies.
- Update `build.pl`, `t/build.t`, and `AGENTS.md` (increments module count from 15 to 16).

### 3. Multi-Platform Detection Engine (`detect_system_info`)
Designed to run robustly on Darwin (Tiger 10.4, Leopard 10.5, Snow Leopard 10.6, modern macOS) and Linux without CPAN dependencies:
- **OS**:
  - Darwin: Parse `sw_vers` (product name, version, build) + OS codename lookup (Tiger, Leopard, Snow Leopard, etc.) + `uname -s -r` (e.g. `Darwin 9.8.0`).
  - Linux: Parse `/etc/os-release` (`PRETTY_NAME`) + `uname -s -r`.
- **Host**:
  - `uname -n` (hostname) + `, ` + `uname -m` (e.g. `Power Macintosh`, `arm64`, `x86_64`).
- **CPU**:
  - Darwin: `sysctl -n hw.machine` (e.g. `ppc7450`, `ppc970`, `arm64`, `x86_64`) mapped to marketing family (`PowerPC G4`, `PowerPC G5`, `PowerPC G3`, Apple Silicon) or `machdep.cpu.brand_string` + `sysctl -n hw.ncpu` (core count).
  - Linux: `/proc/cpuinfo` model + core count via `nproc` or `/proc/cpuinfo`.
- **RAM**:
  - Darwin: Query `sysctl -n hw.memsize` (with fallback to `sysctl -n hw.physmem` on Mac OS X 10.4 Tiger), format as `X MB (Y bytes)` or `X GB (Y bytes)`.
  - Linux: Parse `/proc/meminfo` `MemTotal`.
- **Bash**:
  - Execute `bash --version 2>/dev/null` and extract the version string.
- **Perl**:
  - Running Perl version string (`$^V` / `$]`) + `$Config{archname}`.
- **Python**:
  - Detect default `python` version (`python -V`), then scan PATH for additional binaries (`python2`, `python3`, `python2.7`, `python3.10`, etc.). Deduplicate and format: `2.5.1 (default python), 2.7.18, 3.10.20`.
- **Safety**:
  - All shell executions use redirection (`2>/dev/null`) and fallback to safe defaults if commands fail or aren't present.

### 4. ASCII Table Formatter (`format_system_info_table`)
Generates an 80-column terminal-friendly box-drawing ASCII table that exactly mirrors the user's screenshot:
```
+-------------------------------------------------------------------------------------+
| Item   | Value                                                                      |
+--------+----------------------------------------------------------------------------+
| OS     | Mac OS X 10.5.8 Leopard (Build 9L31a) - Darwin 9.8.0                       |
| Host   | ibook-g4-van-ibook.local, Power Macintosh                                  |
| CPU    | ppc7450 (PowerPC G4), 1 core                                               |
| RAM    | 768 MB (805306368 bytes)                                                   |
| Bash   | 3.2.17(1)-release (powerpc-apple-darwin9)                                  |
| Perl   | v5.8.8 (darwin-thread-multi-2level)                                        |
| Python | 2.5.1 (default python), 2.7.18, 3.10.20                                     |
+-------------------------------------------------------------------------------------+
```

### 5. Dynamic Prompt Builder (`src/prompts.pl`)
- **System Environment Block (`<system_environment>`)**:
  Replaces static `<tiger_env>` when `system.info` is loaded:
  - Dynamic OS, Host, Hardware (CPU, RAM).
  - Dynamic Shell guidance: adapts based on Bash version (e.g. notes `Bash 3.2` vs `Bash 2.05b`, warns about `|&` and `declare -A` only if Bash < 4.0; detects BSD vs GNU userland).
  - Dynamic Toolchain guidance: lists detected Perl and Python versions (informs model which `python` binary to invoke).
  - HTTPS / TLS guidance: adapts curl notes (`$CLAUDE_CURL --cacert $CLAUDE_CACERT` on PowerPC vs system curl on modern OS).
- **Persona Opening**:
  - Adapts `You are a concise coding agent on <OS> (<CPU>).`
  - Subagents:
    - Plan: `You are a read-only 'plan' sub-agent on <OS> (<CPU>).`
    - Build: `You are a 'build' implementation sub-agent on <OS> (<CPU>).`
- **Fallback Guarantee**:
  - If `system.info` is not found, defaults to standard Tiger 10.4 PowerPC settings. Static package globals `$SYSTEM_PROMPT`, `$SUBAGENT_PLAN_PROMPT`, `$SUBAGENT_BUILD_PROMPT` remain defined with `<tiger_env>` to ensure zero breakage for existing test suites.

### 6. Installer & CLI Integration
- `scripts/detect_system_info.pl`:
  - Standalone script with CLI flags (`--write PATH`, `--json`, `--help`).
  - Can be invoked directly or used as a library.
- `Install.command` & `modern-install.command`:
  - Execute `perl scripts/detect_system_info.pl --write "$AGENT_DIR/system.info"` during install.
  - Print the table in terminal so the user immediately sees what hardware and software was detected.
- Interactive REPL `/sysinfo` command (alias `/system`):
  - Added to `src/main.pl` and `src/session.pl`.
  - Prints the formatted system info table in the interactive REPL.

---

## Dependency Graph

```
           ┌──────────────────────────────────────────────┐
           │ Phase 1: Detection Engine & Table Formatter  │
           │ (src/system_info.pl, scripts/detect_*.pl)   │
           └──────────────────────┬───────────────────────┘
                                  │
                                  ▼
           ┌──────────────────────────────────────────────┐
           │ Phase 2: Dynamic System Prompt Builder       │
           │ (src/prompts.pl integration & fallbacks)     │
           └──────────────────────┬───────────────────────┘
                                  │
                                  ▼
           ┌──────────────────────────────────────────────┐
           │ Phase 3: Installer & /sysinfo REPL Command   │
           │ (Install.command, modern-install, REPL)      │
           └──────────────────────┬───────────────────────┘
                                  │
                                  ▼
           ┌──────────────────────────────────────────────┐
           │ Phase 4: Build, Testing & Context Sync       │
           │ (build.pl, check_minimum_version, AST sync)  │
           └──────────────────────────────────────────────┘
```

---

## Task List

### Phase 1: Detection Engine & Table Formatter

#### Task 1: Core Detection & Persistence Engine (`src/system_info.pl`)
**Description:** Implement `src/system_info.pl` with `detect_system_info()`, `load_system_info()`, `save_system_info()`, and `get_system_info()`. Support Darwin (PowerPC Tiger/Leopard, Intel, Apple Silicon) and Linux with zero CPAN dependencies.
**Acceptance criteria:**
- [ ] `detect_system_info()` successfully discovers OS, Host, CPU, RAM, Bash, Perl, and Python on current system.
- [ ] `load_system_info($path)` parses key-value pairs accurately and trims whitespace.
- [ ] `save_system_info($info, $path)` writes key-value format matching specification with secure permissions.
- [ ] `get_system_info()` loads cached info, falls back to disk file, and falls back to detection or Tiger defaults if missing.
**Verification:**
- [ ] Tests pass: `prove -I. t/system_info.t`
- [ ] Syntax check: `perl -c src/system_info.pl`
**Dependencies:** None
**Files likely touched:**
- `src/system_info.pl`
- `t/system_info.t`
**Estimated scope:** Medium (2 files)

#### Task 2: ASCII Table Formatter & Standalone CLI Script (`scripts/detect_system_info.pl`)
**Description:** Implement `format_system_info_table($info)` in `src/system_info.pl` to render the exact 80-column ASCII box table from the user's screenshot. Create executable `scripts/detect_system_info.pl` for CLI usage.
**Acceptance criteria:**
- [ ] `format_system_info_table()` generates formatted table with headers `Item` and `Value`.
- [ ] Output table fits within 80-85 columns and aligns values cleanly.
- [ ] `scripts/detect_system_info.pl` runs standalone, supports `--write <path>` and prints table.
**Verification:**
- [ ] CLI check: `perl scripts/detect_system_info.pl`
- [ ] Tests pass: `prove -I. t/system_info.t`
**Dependencies:** Task 1
**Files likely touched:**
- `src/system_info.pl`
- `scripts/detect_system_info.pl`
- `t/system_info.t`
**Estimated scope:** Small (2 files)

---

### Checkpoint: Foundation (Phase 1)
- [ ] `src/system_info.pl` compiles cleanly under Perl 5.8.6.
- [ ] Detection, file persistence, and ASCII table formatting are covered by unit tests in `t/system_info.t`.

---

### Phase 2: Dynamic System Prompt Builder

#### Task 3: Environment Rules Formatter (`format_system_environment_rules`)
**Description:** In `src/system_info.pl`, implement `format_system_environment_rules($info)` to produce an XML `<system_environment>` block derived from detected or loaded system information.
**Acceptance criteria:**
- [ ] Generates `<system_environment>` with OS, Host, Hardware, Shell, HTTPS, and Toolchain entries.
- [ ] Tailors shell advice (BSD vs GNU userland; Bash version capabilities).
- [ ] Informs model of all available Python versions and default Python binary.
- [ ] Fallback to Tiger rules if info is empty or missing.
**Verification:**
- [ ] Tests pass: `prove -I. t/system_info_prompts.t`
**Dependencies:** Task 1
**Files likely touched:**
- `src/system_info.pl`
- `t/system_info_prompts.t`
**Estimated scope:** Small (2 files)

#### Task 4: Dynamic Prompt Integration (`src/prompts.pl`)
**Description:** Update `src/prompts.pl` so `get_effective_system_prompt()` and `get_subagent_system_prompt()` utilize dynamic system environment info and persona headers while keeping static global prompt variables intact for backward compatibility.
**Acceptance criteria:**
- [ ] `get_effective_system_prompt()` incorporates dynamic system info when `$base_prompt` is undef.
- [ ] Subagents ('plan' and 'build') receive dynamic target descriptions and `<system_environment>` blocks.
- [ ] Static `$SYSTEM_PROMPT`, `$SUBAGENT_PLAN_PROMPT`, and `$SUBAGENT_BUILD_PROMPT` maintain `<tiger_env>` defaults when inspected in test harnesses.
- [ ] Existing prompt tests in `t/tool_read_edit_file.t`, `t/subagents.t`, and `t/agents_context.t` pass without modification.
**Verification:**
- [ ] Tests pass: `prove -I. t/tool_read_edit_file.t t/subagents.t t/agents_context.t t/system_info_prompts.t`
**Dependencies:** Task 3
**Files likely touched:**
- `src/prompts.pl`
- `t/system_info_prompts.t`
**Estimated scope:** Medium (2 files)

---

### Checkpoint: Core Prompts (Phase 2)
- [ ] Both main agent and subagent prompts dynamically adapt to host system info.
- [ ] All existing regression tests continue to pass with 0 failures.

---

### Phase 3: Installer & REPL Slash Command Integration

#### Task 5: Installer Detection & Display (`Install.command`, `modern-install.command`)
**Description:** Update `Install.command` and `modern-install.command` to invoke `scripts/detect_system_info.pl --write "$AGENT_DIR/system.info"` and print the ASCII table during installation.
**Acceptance criteria:**
- [ ] `Install.command` detects system info, writes `$AGENT_DIR/system.info`, and displays table.
- [ ] `modern-install.command` detects system info, writes `$AGENT_DIR/system.info`, and displays table.
- [ ] Installers handle failure gracefully (installer continues if detection emits a warning).
**Verification:**
- [ ] Syntax check: `bash -n Install.command modern-install.command`
- [ ] Simulated test run of installer detection step.
**Dependencies:** Task 2
**Files likely touched:**
- `Install.command`
- `modern-install.command`
**Estimated scope:** Small (2 files)

#### Task 6: Interactive `/sysinfo` Command & Help Integration
**Description:** Add `/sysinfo` (and alias `/system`) slash command in `src/main.pl` and `src/session.pl` to display the formatted system info table in the interactive REPL. Update `/help` command text.
**Acceptance criteria:**
- [ ] `/sysinfo` and `/system` load `system.info` and print formatted table.
- [ ] Included in `handle_help()` in `src/session.pl`.
**Verification:**
- [ ] Tests pass: `prove -I. t/sysinfo_command.t`
**Dependencies:** Task 2
**Files likely touched:**
- `src/main.pl`
- `src/session.pl`
- `t/sysinfo_command.t`
**Estimated scope:** Small (3 files)

---

### Checkpoint: Installer & UI (Phase 3)
- [ ] Installers and interactive CLI provide first-class visibility of detected system info.

---

### Phase 4: Build System, Compatibility & Context Synchronization

#### Task 7: Build System Manifest & Code Generation (`build.pl`, `t/build.t`)
**Description:** Add `src/system_info.pl` to `@MODULES` in `build.pl`. Update mock manifest in `t/build.t`. Run `perl build.pl` to compile standalone `code-agent.pl`.
**Acceptance criteria:**
- [ ] `build.pl` includes `src/system_info.pl` in correct order.
- [ ] `perl build.pl` compiles cleanly without warnings.
- [ ] `perl build.pl --check` confirms synchronization between `src/` and `code-agent.pl`.
- [ ] `t/build.t` passes.
**Verification:**
- [ ] Build execution: `perl build.pl`
- [ ] Sync check: `perl build.pl --check`
- [ ] Tests pass: `prove -I. t/build.t`
**Dependencies:** Tasks 1-6
**Files likely touched:**
- `build.pl`
- `t/build.t`
- `code-agent.pl`
**Estimated scope:** Small (3 files)

#### Task 8: Compatibility Verification & Context/Symbol Graph Maintenance
**Description:** Run strict Perl 5.8.6 compatibility check, execute entire test suite, update `AGENTS.md`, and refresh AST/symbol graphs.
**Acceptance criteria:**
- [ ] `scripts/check_minimum_version.pl --perl 5.008006` passes on all scripts.
- [ ] All test files pass: `prove -I. t/*.t`.
- [ ] `AGENTS.md` updated with the 16-module architecture.
- [ ] AST and symbol graphs synchronized and verified with `verify_context.py`.
**Verification:**
- [ ] Strict Perl version check: `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl scripts/detect_system_info.pl src/*.pl`
- [ ] Full test suite: `prove -I. t/*.t`
- [ ] Context verification: `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .`
**Dependencies:** Task 7
**Files likely touched:**
- `AGENTS.md`
- `context/signatures.md`
- `context/modules.md`
**Estimated scope:** Medium (3 files)

---

### Checkpoint: Complete
- [ ] All acceptance criteria met across all 8 tasks.
- [ ] Ready for review and execution.

---

## Risks and Mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| External tool (e.g. `sw_vers` or `sysctl`) missing or hangs on unknown UNIX | Med | Wrap all command invocations with shell redirects (`2>/dev/null`) and fallback to POSIX `uname` and pure Perl `$Config` values. |
| Incompatible Perl constructs (e.g. `//`, `say`, state vars) | High | Mechanically enforce Perl 5.8.6 compatibility with `scripts/check_minimum_version.pl` in Task 8. |
| Hardcoded tests expecting literal `<tiger_env>` in `$SYSTEM_PROMPT` | High | Retain `<tiger_env>` in default static `$SYSTEM_PROMPT`, inject dynamic `<system_environment>` only at runtime when `system.info` is loaded. |
| Python detection taking too long if PATH contains slow NFS mounts | Low | Limit python detection to specific standard binary names in `/usr/bin`, `/usr/local/bin`, `/opt/local/bin`, `/sw/bin`, `~/bin` with quick version checks. |

---

## Open Questions
- None. Requirements and implementation details are fully resolved.
