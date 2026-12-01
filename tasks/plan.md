# Implementation Plan: Reposition Code Agent Across Docs, READMEs, Promo Page & Wiki (Issue #50)

## Overview
Reposition `ppc-code-ai-agent` (Code Agent) across all four public and internal documentation surfaces — **READMEs** (`README.md`, `README.txt`), **in-repo technical docs** (`AGENTS.md`, `context/*.md`), the **single-file promo page** (`promo/index.html`), and the **standalone GitHub Wiki** (`ppc-code-ai-agent.wiki.git`) — from a PowerPC-Tiger-only retro curiosity into a **lightweight, portable, environment-aware AI coding agent** (*"Modern AI. Vintage Hardware. Minimal Footprint."* / *"A modern AI coding agent that doesn't need a modern computer."*). While preserving PowerPC Mac OS X 10.4 Tiger / 10.5 Leopard as both the strict Perl 5.8.6 compatibility floor and the flagship proof point (building a full game end-to-end on a PowerPC G4 with sub-agents), every surface will clearly communicate the ~9–15 MB RAM footprint, zero CPAN dependencies, host environment detection/adaptation (`system.info`, `<system_environment>`, `/sysinfo`), and cross-platform portability to minimal and legacy Linux systems (Alpine Linux, antiX, Tiny Core, Debian Minimal, Puppy Linux, Raspberry Pi, 128–512 MB RAM boxes) as well as modern macOS and Linux.

## Architecture Decisions
- **Canonical Messaging Pillars (Single Source of Truth across all 4 surfaces)**:
  - **Identity**: *Lightweight, portable, environment-aware AI coding agent* (pure Perl 5.8.6, zero CPAN dependencies, ~9–15 MB RAM running process).
  - **Taglines**: *"Lightweight. Portable. Environment-aware."*, *"Modern AI. Vintage Hardware. Minimal Footprint."*, *"A modern AI coding agent that doesn't need a modern computer."*, *"A coding agent that runs anywhere."*
  - **Differentiation Philosophy**: Do not compete with bloated modern agents (Node/Electron/Python-heavy) on raw feature sprawl; differentiate on minimal RAM footprint, zero dependency hell, portability across architectures, and **environment awareness** (inspecting OS, CPU, RAM, shell, Perl/Python runtimes so generated code actually runs on the target machine).
  - **Flagship Proof Point**: Already proven on a **PowerPC G4 running Mac OS X Leopard**, where the agent used autonomous sub-agents to write an entire playable game.
  - **Honest Resource Framing**: LLM inference runs remotely (Anthropic Claude, Google Gemini, or LAN Ollama/llama.cpp), while local file I/O, shell, Git, and sub-agent orchestration stay inside a ~9–15 MB Perl process (explicitly distinguishing main agent RAM from child processes and remote MCP servers).
  - **Target Hardware / RAM Tiers & Minimal Linux Roadmap**:
    - Standard legacy: Old laptop (2 GB RAM)
    - Constrained: Raspberry Pi / old PC / Alpine Linux (512 MB RAM)
    - Extreme: Minimal Linux (128–256 MB RAM)
    - Target distros: Alpine Linux (noting minimal images may require installing `perl` and `curl`), antiX Linux, Tiny Core Linux, Debian Minimal, Puppy Linux, OpenWrt (experimental).
- **Zero Code Changes**: This issue is strictly a documentation, positioning, promo-page, and wiki overhaul. Do NOT alter `src/*.pl`, `code-agent.pl`, `build.pl`, or installers; verify `perl build.pl --check` and `prove -I. t/*.t` stay green.
- **No Local `wiki/` Directory in Main Repo**: Per prior repository decision, the GitHub Wiki is versioned exclusively in `https://github.com/larchanka/ppc-code-ai-agent.wiki.git`. Stage wiki edits in a separate temporary clone (`/tmp/ppc-code-ai-agent.wiki`), verify links and diffs cleanly during review, and push to `origin master` of the wiki repo during publishing — never commit a `wiki/` folder into the main repository.
- **Opportunistic Factual Drift Cleanup (Scoped to Touched Docs Only)**: While updating positioning in touched files, align known factual drift against the actual source code (`src/header.pl`, `src/session.pl`, `src/tools.pl`, `src/ui.pl`):
  - `promo/index.html`: replace stale `CLAUDE_PROVIDER` / `CLAUDE_MODEL` examples with `CODE_PROVIDER` / `CODE_MODEL`.
  - `README.md` / `Developer-Guide.md`: align test suite count to actual `44` test suites in `t/*.t`.
  - `README.txt`: update `15 modular source files` → `16 modular source files` and add `/sysinfo` to slash command list.
  - Wiki `User-Guide.md`, `Model-Providers.md`, `Configuration-&-Environment.md`, `Session-Management.md`, `Tools-Reference.md`: align stale giant ASCII banner → compact `█·█·█ CodeAgent`, `~/.code-agent-env` → `~/.code-agent/env`, `search_files` → `grep`/`glob` (9 native tools), and exact defaults (`CODE_SHELL_TIMEOUT=30`, `CODE_SHELL_MAX_OUTPUT=8192`, `CODE_FETCH_MAX_OUTPUT=32768`, `CODE_COMPACT_THRESHOLD_CHARS=100000`, `CODE_COMPACT_THRESHOLD_TURNS=10`).
- **Preserve Technical Invariants & `verify_context.py` Integrity**: Keep all Perl 5.8.6 compatibility rules, safety/confirmation invariants, and markdown relative links in `AGENTS.md` and `context/*.md` intact so `verify_context.py` passes with zero broken links.

## Dependency Graph
```text
Canonical Positioning Pillars (Issue #50)
    │
    ├── Phase 1: READMEs (Task 1: README.md, README.txt)
    │       │
    │       ├── Phase 2: In-Repo Docs (Task 2: AGENTS.md, context/index.md, context/architecture.md)
    │       │                         (Task 3: context/modules.md, context/conventions.md, context/dependencies.md)
    │       │
    │       ├── Phase 3: Promo Page   (Task 4: promo/index.html)
    │       │
    │       └── Phase 4: GitHub Wiki  (Task 5: Core pages & navigation)
    │                                       ├── Task 6: Platforms-&-Benchmarks.md (new page)
    │                                       ├── Task 7: User-facing guides alignment
    │                                       └── Task 8: Reference guides alignment & wiki commit/push
    │
    └── Final Cross-Surface Consistency Audit & Verification
```

## Task List

### Phase 1: READMEs

## Task 1: Reposition `README.md` and `README.txt`
**Description:** Rewrite the hero/header, badges, overview, platform/compatibility matrix, and quick-start framing in `README.md` and `README.txt` around the new identity (*Lightweight, Portable, Environment-Aware AI Coding Agent* — *"Modern AI. Vintage Hardware. Minimal Footprint."*). Highlight the ~9–15 MB RAM footprint, zero CPAN dependencies, environment-aware code generation (`system.info` / `/sysinfo`), the PowerPC G4 Leopard full-game sub-agent showcase, minimal/legacy Linux portability (Alpine, antiX, Tiny Core, Debian Minimal, Puppy, Raspberry Pi) with the 3 RAM tiers (2 GB / 512 MB / 128–256 MB), and honest remote-LLM vs local-process resource accounting. Fix minor stale counts (`28` → `44` test suites in `README.md`; `15` → `16` source modules and `/sysinfo` command in `README.txt`) while preserving all accurate command, tool, architecture, and environment variable references.

**Acceptance criteria:**
- [ ] `README.md` opens with the new positioning ("Lightweight. Portable. Environment-aware." / "Modern AI. Vintage Hardware. Minimal Footprint."), badges covering footprint (~9–15 MB RAM), portability, Perl 5.8.6, zero CPAN, TLS 1.2/1.3, and MIT license.
- [ ] `README.md` includes the PowerPC G4 Leopard game showcase, environment-awareness explanation, Quick Start for both Linux/modern macOS (including minimal Alpine `perl` + `curl` note) and PowerPC Tiger/Leopard, and a Compatibility & Hardware Tiers table (2 GB / 512 MB / 128–256 MB).
- [ ] `README.txt` reflects the same positioning, covers both `Install.command` and `modern-install.command`, includes `/sysinfo`, and accurately lists 16 modular source files in `src/`.

**Verification:**
- [ ] Grep audit: `README.md` and `README.txt` contain zero outdated "created specifically for vintage PowerPC Macs" exclusivity claims and keep all `CODE_*` env vars intact.
- [ ] Context link verification passes: `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .`
- [ ] Manual check: Render/read both files top-to-bottom to confirm cohesive voice, valid Markdown tables/Mermaid syntax, and plain-text 80-col readability in `README.txt`.

**Dependencies:** None

**Files likely touched:**
- `README.md`
- `README.txt`

**Estimated scope:** Small (2 files)

### Checkpoint: READMEs
- [ ] `README.md` and `README.txt` share consistent positioning, taglines, footprint numbers, and platform scope.
- [ ] No broken markdown links or tables.

---

### Phase 2: In-Repo Technical Docs

## Task 2: Update positioning framing in `AGENTS.md`, `context/index.md`, and `context/architecture.md`
**Description:** Surgically update the project overview and target platform framing in `AGENTS.md`, `context/index.md`, and `context/architecture.md` so AI agents and contributors understand the project as a lightweight (~9–15 MB RAM), portable, environment-aware pure-Perl 5.8.6 coding agent targeting constrained and legacy Unix systems (PowerPC Macs on OS X 10.4 Tiger / 10.5 Leopard, minimal Linux distros like Alpine/Debian Minimal/Raspberry Pi, and modern macOS/Linux) with Mac OS X 10.4 Tiger Perl 5.8.6 as the strict compatibility floor. Preserve every command, rule, operational constraint, subsystem breakdown, and Mermaid diagram.

**Acceptance criteria:**
- [ ] `AGENTS.md` Section 1 (`Project Overview`) reflects the lightweight, portable, environment-aware positioning while keeping all Section 2–5 commands, rules, and Perl 5.8.6 constraints unchanged.
- [ ] `context/index.md` `Quick Facts` updates `Target Platform` to portable Unix / constrained hardware (PowerPC Tiger/Leopard, minimal & legacy Linux, modern macOS/Linux; Perl 5.8.6 baseline).
- [ ] `context/architecture.md` `High-Level Overview` explains both the minimal-footprint cross-platform design (including environment-aware prompt synthesis via `src/system_info.pl`) and why Tiger Perl 5.8.6 + bundled PowerPC curl serve as the baseline.

**Verification:**
- [ ] Context integrity check passes: `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .`
- [ ] Diff check: `git diff AGENTS.md context/index.md context/architecture.md` confirms strictly surgical edits with no altered commands or rules.

**Dependencies:** Task 1

**Files likely touched:**
- `AGENTS.md`
- `context/index.md`
- `context/architecture.md`

**Estimated scope:** Small (3 files)

## Task 3: Update positioning framing in `context/modules.md`, `context/conventions.md`, and `context/dependencies.md`
**Description:** Surgically align the overview and platform-baseline language in `context/modules.md`, `context/conventions.md`, and `context/dependencies.md` with the new portable, low-resource, environment-aware positioning while retaining strict Perl 5.8.6 and Tiger compatibility invariants.

**Acceptance criteria:**
- [ ] `context/modules.md` Section 1 overview describes `code-agent.pl` as a lightweight, portable, environment-aware single-file Perl 5.8.6 agent with zero CPAN dependencies.
- [ ] `context/conventions.md` Section 2 frames zero-CPAN, raw UTF-8 STDIN, and low-CPU display invariants as serving constrained/legacy Unix systems with Mac OS X 10.4 Tiger (Perl 5.8.6) as the compatibility floor.
- [ ] `context/dependencies.md` accurately describes `stty` as a POSIX/Unix system utility (macOS / Linux) and clarifies bundled PowerPC `curl` vs system `curl` on modern macOS and Linux.

**Verification:**
- [ ] Context integrity check passes: `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .`
- [ ] Build & test sanity check: `perl build.pl --check && prove -I. t/*.t`

**Dependencies:** Task 2

**Files likely touched:**
- `context/modules.md`
- `context/conventions.md`
- `context/dependencies.md`

**Estimated scope:** Small (3 files)

### Checkpoint: In-Repo Docs & Repo Integrity
- [ ] `verify_context.py` passes with 0 errors.
- [ ] `perl build.pl --check` passes and all 44 test suites pass (`prove -I. t/*.t`).

---

### Phase 3: Promo Page

## Task 4: Reposition and refresh `promo/index.html`
**Description:** Update the standalone single-file animated promo page (`promo/index.html`) to lead with the new positioning (*Lightweight. Portable. Environment-aware.* / *Modern AI. Vintage Hardware. Minimal Footprint.* / *A modern AI coding agent that doesn't need a modern computer.*) while keeping the existing dark terminal aesthetic, CSS variables, animations, responsive layout, interactive terminal demo, provider tabs, sub-agent animation, and slash-command filter intact and zero-dependency. Update `<title>`, meta description, hero copy/badge/meta/terminal demo, stats band (`~9–15 MB` RAM footprint), Philosophy/Idea section (including PowerPC G4 Leopard game showcase and constrained-hardware comparison cards), Features grid (elevating environment awareness and minimal footprint), Providers tab code snippets (fixing stale `CLAUDE_PROVIDER`/`CLAUDE_MODEL` → `CODE_PROVIDER`/`CODE_MODEL`), Quick Start steps (Linux/macOS + PowerPC Tiger/Leopard + Alpine `perl`/`curl` note), Compatibility & Target Hardware Tiers table (PowerPC Tiger/Leopard + Minimal Linux / 2 GB / 512 MB / 128–256 MB tiers), CTA, and footer.

**Acceptance criteria:**
- [ ] `<title>`, `<meta name="description">`, hero headline/lead/badge/meta, stats band (`~9–15 MB` RAM), `#idea` section, CTA, and footer consistently convey the new lightweight, portable, environment-aware positioning and highlight the PowerPC G4 Leopard game showcase.
- [ ] Features grid explicitly covers environment-aware prompt adaptation (`/sysinfo` / `<system_environment>`) and minimal ~9–15 MB RAM footprint alongside bundled PowerPC TLS 1.2/1.3 curl, sub-agents, MCP, sessions, and compaction.
- [ ] Providers section uses modern `CODE_PROVIDER` and `CODE_MODEL` env vars (zero stale `CLAUDE_PROVIDER` / `CLAUDE_MODEL` references), and Quick Start + Compatibility table cover both minimal/modern Linux/macOS and PowerPC Macs across the 2 GB / 512 MB / 128–256 MB resource tiers.
- [ ] All inline JS (hero typewriter, terminal replay/speed controls, provider tabs, sub-agent animation, slash-command filter, mobile nav) remains syntactically valid and self-contained with zero external assets.

**Verification:**
- [ ] Inline JS syntax check via `node --check` on extracted `<script>` block (or headless/syntax verification).
- [ ] Grep audit: zero occurrences of `CLAUDE_PROVIDER` or `CLAUDE_MODEL` in `promo/index.html`; verify balanced HTML tags and valid external GitHub URLs.
- [ ] Manual check: inspect rendered sections / DOM structure for responsive layout integrity and consistent copy.

**Dependencies:** Task 1

**Files likely touched:**
- `promo/index.html`

**Estimated scope:** Small (1 file)

### Checkpoint: Promo Page
- [ ] `promo/index.html` inline script passes syntax check and preserves all interactive widgets.
- [ ] Copy matches `README.md` positioning, numbers, and `CODE_*` env vars.

---

### Phase 4: GitHub Wiki (`ppc-code-ai-agent.wiki.git`)

> [!IMPORTANT]
> The GitHub Wiki lives in a separate repository: `https://github.com/larchanka/ppc-code-ai-agent.wiki.git`. Clone it into `/tmp/ppc-code-ai-agent.wiki` (NEVER inside the main repo working tree). Commit changes cleanly on `master` in `/tmp/ppc-code-ai-agent.wiki` for review, and push to `origin master` during the publishing step.

## Task 5: Update core GitHub Wiki landing, navigation, installation, and architecture pages
**Description:** Clone `https://github.com/larchanka/ppc-code-ai-agent.wiki.git` into `/tmp/ppc-code-ai-agent.wiki` and update the core narrative and onboarding pages (`Home.md`, `_Sidebar.md`, `_Footer.md`, `Installation-Guide.md`, `Architecture-&-Internals.md`) to adopt the new positioning (*Lightweight, Portable, Environment-Aware AI Coding Agent* — *"Modern AI. Vintage Hardware. Minimal Footprint."*). Highlight the ~9–15 MB RAM footprint, environment-aware `<system_environment>` synthesis, PowerPC G4 Leopard full-game proof point, and Linux/minimal-distro installation prerequisites (including installing `perl` and `curl` on minimal images like Alpine Linux). Add navigation links to the new `Platforms-&-Benchmarks` page in `Home.md` and `_Sidebar.md`.

**Acceptance criteria:**
- [ ] `Home.md` and `_Footer.md` present Code Agent as a lightweight, portable, environment-aware AI coding agent spanning PowerPC Macs, minimal/legacy Linux, and modern macOS/Linux, with the PowerPC G4 Leopard game showcase and updated Quick Navigation table.
- [ ] `_Sidebar.md` links to `Platforms-&-Benchmarks` cleanly without breaking existing wiki links.
- [ ] `Installation-Guide.md` leads with cross-platform requirements (Perl 5.8.6+ and `curl`), documents both Linux/modern macOS (`modern-install.command`, plus Alpine `apk add perl curl bash` / direct `perl code-agent.pl`) and PowerPC Tiger/Leopard (`Install.command`).
- [ ] `Architecture-&-Internals.md` reframes Section 1 around minimal-footprint portability with Mac OS X 10.4 Tiger Perl 5.8.6 as the strict baseline, and elevates Section 4 (Environment Detection) as the core environment-aware differentiator.

**Verification:**
- [ ] Link audit across updated files confirming every `[Title](Page-Name)` target matches an actual `.md` filename in `/tmp/ppc-code-ai-agent.wiki`.
- [ ] Confirm `git status` in the main repository shows NO untracked `wiki/` directory.

**Dependencies:** Task 1

**Files likely touched (in `/tmp/ppc-code-ai-agent.wiki`):**
- `Home.md`
- `_Sidebar.md`
- `_Footer.md`
- `Installation-Guide.md`
- `Architecture-&-Internals.md`

**Estimated scope:** Medium (5 files in wiki repo)

## Task 6: Author `Platforms-&-Benchmarks.md` in the GitHub Wiki
**Description:** Create a new dedicated wiki page `Platforms-&-Benchmarks.md` in `/tmp/ppc-code-ai-agent.wiki` capturing the full platform compatibility matrix, showcase, and honest benchmark methodology from Issue #50: the flagship PowerPC G4 Leopard full-game case study, candidate minimal/legacy Linux distributions (Alpine Linux, antiX Linux, Tiny Core Linux, Debian Minimal, Puppy Linux, OpenWrt, Raspberry Pi) with Perl/curl prerequisite notes, the three hardware/RAM tiers (2 GB / 512 MB / 128–256 MB), the 8-point real-world verification checklist (distinguishing main agent ~9–15 MB RAM vs child processes vs MCP servers, and noting remote LLM inference vs local execution), and the *"Can it run on this?"* showcase series.

**Acceptance criteria:**
- [ ] `Platforms-&-Benchmarks.md` covers the PowerPC G4 Leopard game showcase, the 6 minimal Linux targets (highlighting Alpine Linux on 512 MB RAM as the primary next benchmark), and Perl availability caveats on minimal images.
- [ ] Includes the 3-tier hardware/RAM table (2 GB / 512 MB / 128–256 MB) and all 8 real-world verification checks from Issue #50.
- [ ] Explicitly distinguishes local agent memory (~9–15 MB) from child processes, remote MCP servers, and remote LLM API/LAN inference.

**Verification:**
- [ ] Cross-check against `Home.md` and `_Sidebar.md` links (`Platforms-&-Benchmarks` resolves cleanly).
- [ ] Manual read-through verifying clear English prose, valid GFM tables, and zero unverified claims (clearly separating verified PowerPC G4 results from upcoming/target Linux benchmark tiers).

**Dependencies:** Task 5

**Files likely touched (in `/tmp/ppc-code-ai-agent.wiki`):**
- `Platforms-&-Benchmarks.md`

**Estimated scope:** Small (1 file in wiki repo)

## Task 7: Align positioning and fix stale drift in user-facing Wiki guides
**Description:** Surgically align positioning language and fix factual drift in `User-Guide.md`, `Model-Providers.md`, `Session-Management.md`, and `Configuration-&-Environment.md` in `/tmp/ppc-code-ai-agent.wiki`. Broaden PowerPC-only phrasing to low-RAM and legacy Unix systems (including PowerPC Macs and minimal Linux), update the outdated giant ASCII banner in `User-Guide.md` to the current compact `█·█·█ CodeAgent` banner, replace stale `~/.code-agent-env` references in `Model-Providers.md` with `~/.code-agent/env`, and align documented defaults in `Configuration-&-Environment.md` and `Session-Management.md` with actual `src/header.pl` / `src/session.pl` defaults (`30s` shell timeout, `8192` shell max output, `32768` fetch max output, `100000` compact chars, `10` compact turns).

**Acceptance criteria:**
- [ ] `User-Guide.md` displays the current compact `█·█·█ CodeAgent` banner and frames terminal/80-column ergonomics for both vintage Macs and constrained Linux TTY/SSH terminals.
- [ ] `Model-Providers.md` uses `~/.code-agent/env` consistently (zero stale `~/.code-agent-env` mentions) and explains remote API / LAN LLM inference paired with a ~9–15 MB local client.
- [ ] `Configuration-&-Environment.md` and `Session-Management.md` match actual code defaults (`CODE_SHELL_TIMEOUT=30`, `CODE_SHELL_MAX_OUTPUT=8192`, `CODE_FETCH_MAX_OUTPUT=32768`, `CODE_COMPACT_THRESHOLD_CHARS=100000`, `CODE_COMPACT_THRESHOLD_TURNS=10`).

**Verification:**
- [ ] Grep audit in `/tmp/ppc-code-ai-agent.wiki` confirms zero stale `~/.code-agent-env` references and accurate defaults matching `src/header.pl` and `src/session.pl`.

**Dependencies:** Task 5

**Files likely touched (in `/tmp/ppc-code-ai-agent.wiki`):**
- `User-Guide.md`
- `Model-Providers.md`
- `Session-Management.md`
- `Configuration-&-Environment.md`

**Estimated scope:** Medium (4 files in wiki repo)

## Task 8: Align positioning in reference Wiki guides and finalize Wiki commit
**Description:** Surgically align positioning language and fix factual drift in `Tools-Reference.md`, `Model-Context-Protocol.md`, `Skills-&-Custom-Instructions.md`, and `Developer-Guide.md` in `/tmp/ppc-code-ai-agent.wiki`. Update `Tools-Reference.md` to accurately list all 9 native tools (`grep` and `glob` instead of obsolete `search_files`) and actual default limits (`30s`, `8 KB`, `32 KB`); update `Developer-Guide.md` test count (`39` → `44` test suites); broaden PowerPC-only phrasing in `Model-Context-Protocol.md` and `Skills-&-Custom-Instructions.md` to constrained/legacy Unix systems. Verify all internal wiki links across all 14 wiki markdown files and commit cleanly in `/tmp/ppc-code-ai-agent.wiki` (ready for review and push to `origin master` during publishing).

**Acceptance criteria:**
- [ ] `Tools-Reference.md` accurately documents all 9 native tools (`read_file`, `write_file`, `edit_file`, `list_dir`, `grep`, `glob`, `run_shell`, `fetch_url`, `invoke_subagent`) plus remote MCP tools with accurate defaults (`30s`, `8 KB`, `32 KB`).
- [ ] `Model-Context-Protocol.md`, `Skills-&-Custom-Instructions.md`, and `Developer-Guide.md` reflect the portable, low-footprint positioning and accurate `44` test suite count.
- [ ] All internal links across all wiki pages resolve to existing wiki page filenames, and `/tmp/ppc-code-ai-agent.wiki` has a clean commit ready to review and push to `https://github.com/larchanka/ppc-code-ai-agent.wiki.git`.

**Verification:**
- [ ] Run link-check script across `/tmp/ppc-code-ai-agent.wiki/*.md` confirming zero broken internal wiki links.
- [ ] `git -C /tmp/ppc-code-ai-agent.wiki status` is clean with a well-formatted commit; `git status` in main repo confirms no `wiki/` folder was created.

**Dependencies:** Task 6, Task 7

**Files likely touched (in `/tmp/ppc-code-ai-agent.wiki`):**
- `Tools-Reference.md`
- `Model-Context-Protocol.md`
- `Skills-&-Custom-Instructions.md`
- `Developer-Guide.md`

**Estimated scope:** Medium (4 files in wiki repo)

### Checkpoint: Complete
- [ ] Cross-surface consistency check across `README.md`, `README.txt`, `AGENTS.md`, `context/*.md`, `promo/index.html`, and all GitHub Wiki pages.
- [ ] `perl build.pl --check`, `prove -I. t/*.t`, and `verify_context.py` all pass.
- [ ] Main repo changes ready for review & PR; wiki commit in `/tmp/ppc-code-ai-agent.wiki` reviewed and pushed to `origin master` during publishing.

## Risks and Mitigations
| Risk | Impact | Mitigation |
| :--- | :--- | :--- |
| Accidentally committing a `wiki/` directory into the main repository | Med | Explicitly stage wiki edits in `/tmp/ppc-code-ai-agent.wiki` outside the workspace and verify `git status` in main repo before review/PR. |
| Pushing unreviewed wiki edits directly to live GitHub Wiki | Med | Commit wiki changes locally in `/tmp/ppc-code-ai-agent.wiki` during implementation; inspect full wiki diff during the Review phase and push to `origin master` only during Publishing. |
| Overclaiming unverified Linux benchmarks as already tested | High | Clearly distinguish **verified** results (PowerPC G4 Leopard full-game build, PowerPC Tiger 10.4, modern macOS/Linux) from **target / benchmark tiers** (Alpine 512 MB, 128–256 MB extreme Linux). |
| Breaking `promo/index.html` interactive JS or responsive CSS during copy overhaul | Med | Keep CSS/layout/JS architecture intact, touch only copy/data/tables, and run JS syntax verification on the `<script>` block. |
| Breaking `verify_context.py` links or altering technical agent rules in `AGENTS.md` | Med | Keep edits in `AGENTS.md` and `context/*.md` strictly surgical to overview/platform framing and run `verify_context.py` after Tasks 2 and 3. |
| Branch base mismatch (current branch `refactor/env-lookup-helper` has 4 commits ahead of `main`) | Low | Note for Developer/Publishing subagent: confirm whether to create a fresh `docs/reposition-agent` branch from `main` before opening the PR so Issue #50 PR is cleanly isolated from Issue #44 (`refactor/env-lookup-helper`). |

## Open Questions
- **GitHub Repository Description**: Should the GitHub repository's short description (`gh repo edit --description ...`) also be updated during publishing to match the new positioning (currently `"Terminal 🤖 AI coding agent for PowerPC Tiger/Leopard 💻 Macs..."`)? (Easy 1-command addition during publishing if desired; not modifying without approval.)
- **Branch Targeting**: The workspace is currently checked out on `refactor/env-lookup-helper` (4 commits ahead of `origin/main`). Unless the coordinator intends to stack on that branch, creating a new branch from `main` (e.g. `docs/reposition-agent`) will keep the Issue #50 PR clean and independent.
