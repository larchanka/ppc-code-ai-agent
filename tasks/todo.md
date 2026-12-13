# Task Checklist: Animated Dark-Theme SVG Interface Examples (Issue #39)

## Task 1: Define shared SVG terminal template & create `assets/screenshots/start-screen.svg`
**Description:** Establish the shared dark-theme terminal SVG structure (`#0d1117` background, `#161b26` title bar, `#232a38` border, traffic lights, `#e6edf3` default text, and `src/header.pl` ANSI color classes) and create `assets/screenshots/start-screen.svg` matching `show_banner()` in `src/ui.pl` (mascot `█·█·█` / ` ▀ ▀ `, `PPCodeAgent v1.4.9`, `AI everywhere`, provider/model/mode line, MCP status line, `/help` hint, and animated typing prompt with blinking cursor).

**Acceptance criteria:**
- [x] `assets/screenshots/start-screen.svg` exists, is valid XML, and has explicit `viewBox`, `width`, and `height`
- [x] Uses dark `#0d1117` background, `#e6edf3` default font, and exact `src/ui.pl` / `src/header.pl` colors
- [x] Includes pure CSS `@keyframes` animation (banner reveal + blinking cursor) with no `<script>` tags

**Verification:**
- [x] XML validation: `python3 -c "import xml.etree.ElementTree as ET; ET.parse('assets/screenshots/start-screen.svg')"`
- [x] Manual check: Verify no `<script>` or external URLs and all text lines fit within `viewBox`

**Dependencies:** None

**Files likely touched:**
- `assets/screenshots/start-screen.svg`

**Estimated scope:** Small (1 file)

---

## Task 2: Create `assets/screenshots/sub-agents.svg`
**Description:** Create `assets/screenshots/sub-agents.svg` depicting a `User>` prompt delegating a task to a `plan` sub-agent, matching `format_subagent_start()`, `format_subagent_tool_call()`, and `format_subagent_finish()` in `src/ui.pl` with cyan (`#22d3ee`) tree connectors (`┌──`, `│`, `└──`), amber (`#fbbf24`) turn counters (`[Turn 1/50]`..`[Turn 3/50]`) and status, plus staggered line-by-line CSS animation.

**Acceptance criteria:**
- [x] `assets/screenshots/sub-agents.svg` is valid XML with explicit `viewBox`, `width`, `height`
- [x] Matches `src/ui.pl` sub-agent tree formatting and colors (`#22d3ee` cyan, `#fbbf24` amber, `#e6edf3` default)
- [x] Animates turn progression cleanly in a loop without `<script>`

**Verification:**
- [x] XML validation: `python3 -c "import xml.etree.ElementTree as ET; ET.parse('assets/screenshots/sub-agents.svg')"`
- [x] Manual check: Verify tree connectors align cleanly and fit within `viewBox`

**Dependencies:** Task 1

**Files likely touched:**
- `assets/screenshots/sub-agents.svg`

**Estimated scope:** Small (1 file)

---

## Checkpoint: After Tasks 1–2
- [x] Both `start-screen.svg` and `sub-agents.svg` parse cleanly as XML
- [x] Consistent terminal chrome, font stack, and color palette across both files

---

## Task 3: Create `assets/screenshots/models-selection.svg`
**Description:** Create `assets/screenshots/models-selection.svg` showing the interactive `/models` selection menu matching `_render_menu_lines()` in `src/models_menu.pl` (`Select Model [1-6] ...`, numbered model rows, `(current)` tag, reverse-video `\x1b[1;7m` highlight bar stepping across options via CSS `@keyframes`, and confirmation message).

**Acceptance criteria:**
- [x] `assets/screenshots/models-selection.svg` is valid XML with explicit `viewBox`, `width`, `height`
- [x] Matches `src/models_menu.pl` header, numbering, `(current)` indicator, and reverse-video selection bar
- [x] Animates cursor selection movement across rows cleanly using pure CSS

**Verification:**
- [x] XML validation: `python3 -c "import xml.etree.ElementTree as ET; ET.parse('assets/screenshots/models-selection.svg')"`
- [x] Manual check: Verify highlight bar aligns with text rows and loops cleanly

**Dependencies:** Task 1

**Files likely touched:**
- `assets/screenshots/models-selection.svg`

**Estimated scope:** Small (1 file)

---

## Task 4: Create `assets/screenshots/systeminfo-screen.svg`
**Description:** Create `assets/screenshots/systeminfo-screen.svg` showing the `/sysinfo` command and ASCII table output matching `format_system_info_table()` in `src/system_info.pl` (`OS`, `Host`, `CPU`, `RAM`, `Bash`, `Perl`, `Python` rows for a PowerPC Mac OS X Tiger/Leopard host) with staggered row-reveal CSS animation.

**Acceptance criteria:**
- [x] `assets/screenshots/systeminfo-screen.svg` is valid XML with explicit `viewBox`, `width`, `height`
- [x] Matches `src/system_info.pl` `+--------+---...---+` table borders and `Item` / `Value` columns
- [x] Table columns and borders align cleanly with `xml:space="preserve"` and animate smoothly

**Verification:**
- [x] XML validation: `python3 -c "import xml.etree.ElementTree as ET; ET.parse('assets/screenshots/systeminfo-screen.svg')"`
- [x] Manual check: Verify ASCII table borders align vertically without wrapping or clipping

**Dependencies:** Task 1

**Files likely touched:**
- `assets/screenshots/systeminfo-screen.svg`

**Estimated scope:** Small (1 file)

---

## Checkpoint: After Tasks 3–4
- [x] `models-selection.svg` and `systeminfo-screen.svg` parse cleanly as XML
- [x] Both match their respective `src/*.pl` output formats

---

## Task 5: Create `assets/screenshots/sessions-example.svg`
**Description:** Create `assets/screenshots/sessions-example.svg` showing the `/sessions` interactive switcher matching `_render_session_menu_lines()` in `src/sessions_menu.pl` (recent sessions with `*` current marker, title, `[id]`, timestamp, message count, reverse-video cursor highlight) transitioning to the resumed session summary (`=== Resumed Session: ... ===` from `src/ui_session.pl`).

**Acceptance criteria:**
- [x] `assets/screenshots/sessions-example.svg` is valid XML with explicit `viewBox`, `width`, `height`
- [x] Matches `src/sessions_menu.pl` row format and `src/ui_session.pl` resume summary colors (`#e879f9` header, `#fbbf24` dim notes)
- [x] Animates cursor selection and resumed session summary reveal via pure CSS

**Verification:**
- [x] XML validation: `python3 -c "import xml.etree.ElementTree as ET; ET.parse('assets/screenshots/sessions-example.svg')"`
- [x] Manual check: Verify columns and resume summary fit within `viewBox`

**Dependencies:** Task 1

**Files likely touched:**
- `assets/screenshots/sessions-example.svg`

**Estimated scope:** Small (1 file)

---

## Task 6: Create `assets/screenshots/stats-example.svg`
**Description:** Create `assets/screenshots/stats-example.svg` showing `/stats` output matching `format_session_stats()` in `src/ui_session.pl` (`=== Session Statistics ===`, `Activity:`, `Token Usage:`, `Tool Invocations:`, and `Context Compaction:` sections) with bold magenta header (`#e879f9`), bold section titles, light `#e6edf3` metrics, and staggered section reveal animation.

**Acceptance criteria:**
- [x] `assets/screenshots/stats-example.svg` is valid XML with explicit `viewBox`, `width`, `height`
- [x] Matches `src/ui_session.pl` section names, field labels, and comma-formatted numbers
- [x] Animates section-by-section reveal cleanly using pure CSS

**Verification:**
- [x] XML validation: `python3 -c "import xml.etree.ElementTree as ET; ET.parse('assets/screenshots/stats-example.svg')"`
- [x] Manual check: Verify alignment and bounds within `viewBox`

**Dependencies:** Task 1

**Files likely touched:**
- `assets/screenshots/stats-example.svg`

**Estimated scope:** Small (1 file)

---

## Task 7: Embed SVGs in `README.md` and run repository verification
**Description:** Add `<img src="assets/screenshots/..." ...>` embeds for all six SVGs into the appropriate sections of `README.md` (Overview/Start, Sub-Agents, Interactive Slash Commands / Models / Sessions / Sysinfo, and Session Statistics), and run repository checks to confirm no regressions.

**Acceptance criteria:**
- [x] All 6 SVGs in `assets/screenshots/` are referenced with valid relative paths in `README.md`
- [x] Every SVG passes XML parsing and contains zero `<script>` elements
- [x] Repository test suite and line-limit check pass

**Verification:**
- [x] XML check on all `assets/screenshots/*.svg`
- [x] `prove -I. t/*.t`
- [x] `perl scripts/check_line_limit.pl`

**Dependencies:** Tasks 1, 2, 3, 4, 5, 6

**Files likely touched:**
- `README.md`

**Estimated scope:** Small (1 file)

---

## Checkpoint: Complete
- [x] All 6 SVG files created in `assets/screenshots/` and embedded in `README.md`
- [x] All acceptance criteria and verification checks pass
