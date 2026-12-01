# Implementation Todo: Reposition Code Agent (Issue #50)

## Phase 1: READMEs
- [x] **Task 1**: Reposition `README.md` and `README.txt` to *Lightweight, Portable, Environment-Aware AI Coding Agent* (*"Modern AI. Vintage Hardware. Minimal Footprint."*), adding ~9–15 MB RAM footprint, environment-awareness overview, PowerPC G4 Leopard game showcase, minimal Linux & 3-tier RAM matrix, and fixing stale counts (`44` tests, `16` modules, `/sysinfo`).
- [x] **Checkpoint — READMEs**: Verify voice consistency, valid Markdown tables/Mermaid diagrams, 80-col `README.txt` readability, and `verify_context.py`.

## Phase 2: In-Repo Technical Docs
- [x] **Task 2**: Surgically update positioning & target-platform framing in `AGENTS.md`, `context/index.md`, and `context/architecture.md` (preserving all rules, commands, and diagrams).
- [x] **Task 3**: Surgically update positioning & platform-baseline framing in `context/modules.md`, `context/conventions.md`, and `context/dependencies.md`.
- [x] **Checkpoint — In-Repo Docs**: Run `verify_context.py`, `perl build.pl --check`, and `prove -I. t/*.t`.

## Phase 3: Promo Page
- [x] **Task 4**: Reposition and refresh `promo/index.html` (title, meta, hero, `~9–15 MB` stats band, philosophy/comparison cards, features grid, PowerPC G4 game showcase, `CODE_*` provider tabs, Quick Start & platform/RAM-tier compatibility table, CTA, footer).
- [x] **Checkpoint — Promo Page**: Verify inline JS syntax (`node --check`), zero stale `CLAUDE_PROVIDER`/`CLAUDE_MODEL` references, and valid HTML structure.

## Phase 4: GitHub Wiki (`https://github.com/larchanka/ppc-code-ai-agent.wiki.git`)
- [x] **Task 5**: Clone wiki to `/tmp/ppc-code-ai-agent.wiki` (never inside main repo) and update core pages (`Home.md`, `_Sidebar.md`, `_Footer.md`, `Installation-Guide.md`, `Architecture-&-Internals.md`).
- [x] **Task 6**: Author new `Platforms-&-Benchmarks.md` wiki page covering PowerPC G4 Leopard showcase, minimal Linux distros (Alpine, antiX, Tiny Core, Debian Minimal, Puppy, OpenWrt, Raspberry Pi), 3 RAM tiers (2 GB / 512 MB / 128–256 MB), and 8-point honest benchmark checklist.
- [x] **Task 7**: Align positioning and fix stale drift in user-facing wiki guides (`User-Guide.md`, `Model-Providers.md`, `Session-Management.md`, `Configuration-&-Environment.md`).
- [x] **Task 8**: Align positioning and fix stale drift in reference wiki guides (`Tools-Reference.md`, `Model-Context-Protocol.md`, `Skills-&-Custom-Instructions.md`, `Developer-Guide.md`), verify all internal wiki links, and commit cleanly in `/tmp/ppc-code-ai-agent.wiki`.

## Final Verification & Publish Handoff
- [x] **Checkpoint — Complete**: Cross-surface positioning audit across all 4 surfaces, verify `verify_context.py`, `perl build.pl --check`, `prove -I. t/*.t`, confirm no `wiki/` dir in main repo, review both main repo diff and `/tmp/ppc-code-ai-agent.wiki` commit, then push wiki commit & open PR on main repo during publishing.
