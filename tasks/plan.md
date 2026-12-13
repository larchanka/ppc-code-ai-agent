# Implementation Plan: Animated Dark-Theme SVG Interface Examples (Issue #39)

## Overview
Create six self-contained, animated, dark-themed SVG terminal screenshots under `assets/screenshots/` illustrating PPCodeAgent's core interactive screens — Start Screen, Sub-agents, Models Selection, System Info (`/sysinfo`), Sessions (`/sessions`), and Session Statistics (`/stats`) — and embed them into `README.md`. Each SVG will use a cohesive dark terminal palette (`#0d1117` background, `#e6edf3` default light text, and exact hex equivalents of the ANSI colors defined in `src/header.pl`), pure CSS `@keyframes` animations compatible with GitHub `<img>` embedding (no `<script>`, no external `@import`), and accurate terminal text matching the actual formatting in `src/*.pl`.

## Architecture Decisions
- **Location & Naming**: Store all six SVGs in `assets/screenshots/` (`start-screen.svg`, `sub-agents.svg`, `models-selection.svg`, `systeminfo-screen.svg`, `sessions-example.svg`, `stats-example.svg`), keeping `assets/logo.svg` at the `assets/` root.
- **GitHub-Safe Animation Strategy**: GitHub strips `<script>` and external stylesheets when rendering SVGs via `<img>`. All animations will use inline `<style>` with pure CSS `@keyframes` (staggered line reveals, cursor stepping, blinking block cursor) and `animation-iteration-count: infinite` with a clean hold phase at the end of each loop.
- **Visual Design System**:
  - **Window Chrome**: Rounded `#0d1117` terminal body (`rx="12"`), `#232a38` border, `#161b26` macOS-style title bar with traffic lights (`#ff5f57`, `#febc2e`, `#28c840`) and monospace title.
  - **Typography**: System monospace stack (`'SF Mono', Menlo, Monaco, 'Cascadia Code', Consolas, 'Liberation Mono', monospace`), `xml:space="preserve"` and explicit `x`/`y` coordinates for tabular alignment (`80`-column proportions).
  - **Color Mapping (`src/header.pl` + `assets/logo.svg`)**:
    - Default text: `#e6edf3`
    - `$COLOR_CODE` / mascot body (`\x1b[34m`, `\x1b[1;34m`): `#60a5fa` (legs `#3b82f6`)
    - `$COLOR_GRAY` / `$COLOR_USER` (`\x1b[90m`): `#8b949e`
    - `$COLOR_MODEL` (`\x1b[35m`): `#d2a8ff`
    - `$COLOR_HEADER` (`\x1b[1;35m`): `#e879f9` (bold)
    - `$COLOR_DIM` (`\x1b[33m`): `#fbbf24`
    - `$COLOR_SUBAGENT` (`\x1b[36m`): `#22d3ee`
    - Reverse-video menu highlight (`\x1b[1;7m`): `#e6edf3` fill with `#0d1117` bold text
- **README Integration**: Embed the SVGs in `README.md` using `<img src="assets/screenshots/..." alt="...">` in relevant feature sections (replacing or complementing static `text` blocks where appropriate) so readers see both the visual UI and command documentation.

## Task List

### Phase 1: Foundation & Start Screen
- [ ] Task 1: Define shared SVG terminal template & create `assets/screenshots/start-screen.svg`
- [ ] Task 2: Create `assets/screenshots/sub-agents.svg`

### Checkpoint: Core Screens (Tasks 1–2)
- [ ] Both SVGs pass XML validation (`xmllint` / Python `ElementTree`) and contain no `<script>` or external URLs
- [ ] Text coordinates fit cleanly within `viewBox` with no horizontal/vertical clipping

### Phase 2: Interactive Menus & Environment Screens
- [ ] Task 3: Create `assets/screenshots/models-selection.svg`
- [ ] Task 4: Create `assets/screenshots/systeminfo-screen.svg`

### Checkpoint: Menus & Sysinfo (Tasks 3–4)
- [ ] Both SVGs pass XML validation and match `src/models_menu.pl` / `src/system_info.pl` output formats
- [ ] Cursor highlight animation in `models-selection.svg` loops cleanly

### Phase 3: Sessions, Stats & Documentation Integration
- [ ] Task 5: Create `assets/screenshots/sessions-example.svg`
- [ ] Task 6: Create `assets/screenshots/stats-example.svg`
- [ ] Task 7: Embed all six SVGs into `README.md` and run repository verification checks

### Checkpoint: Complete
- [ ] All 6 SVGs valid, animated, dark-themed, and linked in `README.md`
- [ ] `prove -I. t/*.t` and `perl scripts/check_line_limit.pl` pass

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| GitHub `camo` proxy blocks `<script>` or external fonts | High | Use zero `<script>` tags, zero external URLs, system monospace font stack, and pure CSS `@keyframes` |
| Monospace text alignment shifts across OSes in ASCII tables (`/sysinfo`, `/stats`) | Medium | Use `xml:space="preserve"`, `font-variant-ligatures: none`, and explicit `x` coordinates for table borders/columns where needed |
| Animation loops too fast to read terminal output | Medium | Include a 3–4s hold state at the end of each animation cycle before looping |
