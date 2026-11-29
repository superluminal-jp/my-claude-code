---
name: create-presentation
description: Write explanatory material as HTML built on the components of the Digital Agency Design System (DADS, デジタル庁デザインシステム), as slides (fixed 16:9, one per screen and per PDF page) or as a page that scrolls, and check the result in a browser. Use when asked for slides, a deck, a presentation, or an explanatory page in the DADS style, or to add to or fix material made this way. Do not use for PowerPoint or Keynote files, or for a web application's own interface.
---

# Create a presentation with the DADS components

The material is plain HTML that opens from the file system: no server and no build. This skill carries a copy of the DADS components (`assets/dads/`, one tagged release, under the MIT License) and copies into the project only the files the material links; it adds only what DADS does not provide.

## Before starting

Settle these with the person, in one message, when the request does not say:

- **Format**: slides, a page, or both. Slides suit a talk; a page suits material read alone.
- **Content**: the source to explain, the reader, and the one thing the reader should keep.
- **Language** of the material. Set `lang` on `<html>` to match.
- **Classification**: the confidentiality level, 1, 2, or 3 (2 unless the person says otherwise), and the handling scope, such as 組織内 or チーム内. See "Classification mark".

The templates load Noto Sans JP from Google Fonts as the DADS samples do. Say so before the first run in a project; to stay offline, remove the three font lines from `<head>`.

## Steps

1. **Place the base.** In the project root, create `presentation/` and copy `${CLAUDE_SKILL_DIR}/assets/base/` into it as `presentation/base/`. If `presentation/base/` already exists, keep it unless the person asks for the newer base.
2. **Start from a template.** Copy `${CLAUDE_SKILL_DIR}/assets/templates/slides.html` or `page.html` to `presentation/<name>.html`. Each pattern in it is marked with a `<!-- Pattern: ... -->` comment. Keep the patterns the content needs and delete the rest.
3. **Write the content.** One claim per slide, stated in the slide's heading; the body supports it. Choose components with `references/components.md`.
4. **Copy the DADS files.** Run `bash ${CLAUDE_SKILL_DIR}/scripts/copy-dads.sh presentation`. It replaces `presentation/dads/` with the license, `global.css`, and each component file the HTML files link. Run it again whenever a file links a new component.
5. **Check in a browser.** Run `node ${CLAUDE_SKILL_DIR}/scripts/check.cjs --screenshots <dir> presentation/<name>.html`, with `<dir>` outside the project. Fix every `FAIL`, then look at the screenshots: the check finds content that is cut off, not content that is ugly.
6. **Report** the files written, the result of the check, and what was not checked.

## Rules that keep the material working

- **Never edit a file under `presentation/dads/`**: `copy-dads.sh` replaces that directory. Add what is missing to `presentation/base/deck.css`, with DADS colour tokens (the custom properties in `global.css`).
- **Write every size in `rem`.** `slide.css` sets the root font size to the window width / 1280 x 24px, so a component appears at 1.5 times its web size and scales with the window. A size in `px` does not scale.
- **Link each DADS stylesheet the page uses**, after `global.css` and before `base/`. A component without its stylesheet is unstyled. Link it as `dads/components/<name>/<name>.css`; a component with a script, such as `tab`, also needs its `<script>` linked the same way.
- **On slides, use `data-size="28"` for headings, `data-size="dense"` for tables, and `data-size="small"` for step navigation.** At 1.5 times, the default sizes do not fit one slide.
- **Put nothing on a slide that needs a click to read.** Accordions and tabs lose their content in print; use them in the page format only.
- **Content past the edge of a slide is not shown** (`overflow: hidden`). When a slide is full, split it; do not shrink the text.
- **Take the markup of a DADS component from its sample HTML**, in the component's directory under `${CLAUDE_SKILL_DIR}/assets/dads/components/`, not from memory. Only the components marked usable in `references/components.md` are carried.

## Slide layouts

`<section class="slide">` is one slide. `data-layout` selects the kind.

| `data-layout` | Use |
|---|---|
| `cover` | The first slide: title and one line under it |
| `toc` | The table of contents: only its heading is written |
| `section` | Opens a chapter, which runs to the next `section` slide: only an `<h2>` with the chapter's name is written |
| `statement` | One sentence the audience should keep |
| (none) | A heading and a body in `<div class="slide__body">` |

The cover is white with the key colour as an accent only. Do not fill a slide with the key colour: it is tiring to look at on a screen.

## Chapters

`base/slide.js` builds the chapters from the `<h2>` of each `section` slide when the slides open: the numbered list on the `toc` slide, linked to each chapter; the same list on each `section` slide, with that chapter in the key colour; and the chapter's number and name above the heading of each slide in it. Write a chapter's name only in its `section` slide, and no chapter number or list of chapters anywhere: to add, rename, or reorder chapters, change the `section` slides. Slides before the first `section` slide belong to no chapter. The `toc` slide holds about six chapters.

## Classification mark

`<body data-confidentiality="2" data-limited-to="組織内">` declares the mark once; `base/deck.js` shows 機密性2情報 and 組織内限り in one box at the top right of every slide, or of the page. `data-limited-to` is the scope before 限り; leave it out when there is none. `data-handling` is a label shown as written, for one that is not a scope, such as 公開情報 for public material. Leave out both attributes only when the material is outside such a scheme. In the page format the mark is at the top of the page only, not on each printed page.

## Decisions to tick

A table of decisions is the DADS selectable table (`data-selectable`) with a checkbox in the first column, as in the template's decisions pattern. `base/deck.js` names each checkbox by the next cell of its row, and keeps its tick in the browser's localStorage, so a reload keeps it. A tick stays in that browser: it is not written into the file or shared with anyone. Say so when the material is meant for several people to tick.

## What `deck.css` adds

| Class | Use |
|---|---|
| `deck-columns` | Equal columns; `data-cols="3"` for three |
| `deck-panel` | A bordered box for one of several parallel items |
| `deck-code` | A code block, on `<pre>` |
| `deck-tree` | A tree diagram from a nested list; `data-orientation="vertical"` (root at the top) or `"horizontal"` (root at the left) |
| `deck-stack` | Vertical space between the children of a container |

Choose the horizontal tree when the leaves are many: a vertical tree uses its width up first.

## When the check cannot run

`check.cjs` needs Node.js and Playwright with a Chromium browser. Exit status 2 means it did not run. Do not install anything to make it run without asking; report that the material was not checked in a browser, and what the person can open to check it.
