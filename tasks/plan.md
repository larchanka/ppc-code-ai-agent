# Implementation Plan: Make Mascot Logo `.svg` and Add to `README.md` (Issue #38)

## Overview
Create a square vector `.svg` logo derived from PPCodeAgent's terminal mascot (`█·█·█` / ` ▀ ▀ ` in `src/ui.pl`) and integrate it into the hero header of `README.md`, fulfilling GitHub Issue #38 (*"Make logo .svg — From Mascot: [ ] square .svg file, [ ] added to README.md"*).

## Architecture Decisions
- **Asset Location**: Place the logo at `assets/logo.svg` to keep the repository root uncluttered while using a standard, intuitive relative path for `README.md` (`<img src="assets/logo.svg" ...>`).
- **Pure Geometric Vector Shapes (No `<text>` Dependencies)**: Render the mascot (`█·█·█` body + ` ▀ ▀ ` legs) using explicit SVG `<rect>` elements on a pixel-aligned grid rather than `<text>` with Unicode block characters. This guarantees identical proportions and crisp alignment across all browsers, operating systems, and GitHub's image proxy (`camo`), regardless of installed monospace fonts.
- **Square Format & Theme-Safe Badge**: Use a strict square canvas (`viewBox="0 0 128 128"`, `width="128"`, `height="128"`) with a dark rounded-square terminal background (`#0d1117` with subtle `#232a38` border) and bright terminal-blue mascot blocks (`#3b82f6` / `#60a5fa`, matching `$COLOR_CODE` in `src/header.pl` and `src/ui.pl`). The dark tile ensures high contrast on both GitHub light and dark themes.
- **GitHub SVG Sanitizer Compatibility**: Use only static SVG elements (`<svg>`, `<rect>`) with explicit `xmlns="http://www.w3.org/2000/svg"`, `viewBox`, `width`, and `height`—no `<script>`, external references, or event handlers.
- **README Integration**: Add `<img src="assets/logo.svg" alt="PPCodeAgent Mascot Logo" width="120" height="120">` inside the centered `<p align="center">` hero header in `README.md`, replacing the misaligned `<pre>` mascot snippet at the top while preserving the full terminal demo block and badges below.

## Task List

### Phase 1: Create Square Mascot SVG

## Task 1: Design and create square `assets/logo.svg` from the terminal mascot

**Description:** Create `assets/logo.svg` as a 128×128 square SVG depicting the PPCodeAgent terminal mascot (`█·█·█` on row 1, ` ▀ ▀ ` on row 2) using crisp, grid-aligned `<rect>` primitives inside a rounded dark terminal tile.

**Acceptance criteria:**
- [ ] `assets/logo.svg` exists and is a valid XML/SVG document with `xmlns="http://www.w3.org/2000/svg"`.
- [ ] The SVG has square dimensions (`viewBox="0 0 128 128"`, `width="128"`, `height="128"`).
- [ ] The vector geometry faithfully represents the 5-column × 2-row mascot (`█·█·█` and ` ▀ ▀ `) with high-contrast colors on a dark rounded-square background.

**Verification:**
- [ ] XML/SVG well-formedness & square-dimension check: `python3 -c "import xml.etree.ElementTree as ET; r = ET.parse('assets/logo.svg').getroot(); assert r.attrib['width'] == r.attrib['height'] == '128' and r.attrib['viewBox'] == '0 0 128 128'; print('OK')"`
- [ ] Visual inspection of `assets/logo.svg` geometry and proportions.

**Dependencies:** None

**Files likely touched:**
- `assets/logo.svg` (new)

**Estimated scope:** XS (1 new file)

---

### Phase 2: Integrate into `README.md` & Verify

## Task 2: Add `assets/logo.svg` to `README.md` hero header

**Description:** Update the top `<p align="center">` hero section of `README.md` to display `assets/logo.svg` via a centered `<img>` tag with explicit square dimensions (`width="120" height="120"`) and descriptive `alt` text, replacing the top `<pre>` block that breaks `<p align="center">` centering in GitHub Markdown while keeping all badges and the terminal session demo intact.

**Acceptance criteria:**
- [ ] `README.md` references `assets/logo.svg` in the top hero section using `<img src="assets/logo.svg" alt="PPCodeAgent Mascot Logo" width="120" height="120">`.
- [ ] All existing badges, tagline, and the terminal demo code block (`█·█·█  PPCodeAgent v1.4.6`) remain intact.
- [ ] No broken relative image links exist in `README.md`.

**Verification:**
- [ ] Link & file check: `grep -n 'assets/logo.svg' README.md && test -f assets/logo.svg`
- [ ] Existing repo checks pass: `perl build.pl --check && prove -I. t/*.t`

**Dependencies:** Task 1

**Files likely touched:**
- `README.md`

**Estimated scope:** XS (1 file)

---

### Checkpoint: Complete
- [ ] `assets/logo.svg` is valid, square, and faithful to the `█·█·█` / ` ▀ ▀ ` mascot.
- [ ] `README.md` displays the logo cleanly in the centered hero header.
- [ ] `perl build.pl --check` and `prove -I. t/*.t` pass with zero regressions.
- [ ] Ready for review.

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| GitHub SVG sanitizer strips attributes or rejects malformed XML | Medium | Use minimal static `<rect>` elements, explicit `xmlns`, `width`, `height`, `viewBox`, and validate with `xml.etree.ElementTree`. |
| Poor contrast on GitHub light or dark theme | Low | Enclose mascot in a dark `#0d1117` rounded-square terminal badge with a subtle `#232a38` border so it looks consistent in both themes. |
| Mascot proportions look stretched or off-center | Low | Map the 5-col × 2-row terminal grid (1:2 cell aspect ratio) symmetrically onto the 128×128 `viewBox`. |

## Open Questions
- None (issue requirements are clear and self-contained).
