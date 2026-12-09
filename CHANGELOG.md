# Changelog

## 0.3.9 — 2026-12-09

- PDF export: Prompt + output slides (beside, above and floating) keep their 1600 × 900 box and padding in reveal.js PDF mode, so the figure is sized as on screen instead of growing to its natural size, pushing the caption off the page and showing a scrollbar.

Validation: the sampler was exported to PDF with headless Chrome before and after; only the three Prompt + output pages changed, and they now match the screen layout with their captions. All 26 screen captures are pixel-identical.

## 0.3.8 — 2026-12-09

- PDF export: the `edge-figure` slide keeps its 1600 × 900 box and its right padding in reveal.js PDF mode, so the figure fills the right half from top to bottom edge as on screen instead of drifting up over the title and bullets. Quarto's `overflow-x: auto` on `.cell-output-display` is clipped inside the full-height panel in print, where it otherwise drew a scrollbar at the slide edge.

Validation: the sampler was exported to PDF with headless Chrome before and after the change; only page 12 (`edge-figure`) changed and now matches the HTML layout, and the other 25 pages are pixel-identical. Screen captures of all 26 slides are pixel-identical. The title slide, Prompt + output, concept, map and conclusion slides were checked in the PDF; the Prompt + output slides still differ from the screen in print (scrollbar, enlarged figure, clipped caption), which this change leaves alone.

## 0.3.7 — 2026-12-09

- New `R/document_inputs.R`, installed with the deck: helpers that read figures (`doc_figure()`), captions, tables (`doc_table()`), numbers in sentences (`doc_match()`), versions and links from rendered Quarto documents by their labels, and stop when a label or sentence is gone; `make_transparent()` removes white backgrounds from maps (edge flood fill) or charts (all near-white pixels); `write_cache_stamp()` and `check_cache_stamp()` stop a render when cached results are older than the model specification. `make-presentation` gains a "Decks fed from rendered documents" section with the refresh order (#5). The helpers generalise those of a project whose decks were rebuilt several times after model changes without editing slide text.
- CI installs xml2 and rvest for the helper tests.

Validation: helper tests (a minimal document with Quarto's figure, table and title-block markup; renamed labels, reworded sentences, a missing document and a changed specification stop) and installer tests passed; the helpers were also run on a document rendered with Quarto 1.9.

## 0.3.6 — 2026-12-09

- PDF export: in reveal.js PDF mode the title slide keeps its 1600 × 900 box and padding, so the author and logo footer stays at the bottom and the title picture stays centred on the right instead of the footer collapsing under the subtitle and the picture drifting (#2, thanks @AlexRosCas for the diagnosis and fix). `review-presentation` and the README describe how to export a PDF (`?print-pdf` or E, then Save as PDF), including a headless Chrome command.

Validation: the sampler was exported to PDF with headless Chrome before and after the change; only page 1 (title slide) changed and now matches the HTML layout, and the other 25 pages are pixel-identical. A general padding restore for all slides in print mode was tried and dropped: it added a scrollbar to the floating Prompt + output slide.

## 0.3.5 — 2026-12-09

- Title slide: author, organisation and date in `.title-meta` are separate paragraphs (blank lines between them) instead of lines ended by two trailing spaces, which editors and copy routes strip so that the three items ran together on one line (#6). `scripts/test_helpers.R` fails when the block uses trailing spaces or puts two items in one paragraph, and `make-presentation` says to keep them separate when copying the block from another deck.

Validation: helper tests passed, and they fail on the previous template.

## 0.3.4 — 2026-12-09

- Installer: the `make-presentation` and `review-presentation` skill copies (and `agent-workflows/`) go into the project root only when the skills are not already installed for the user in `~/.claude/skills/` or `~/.agents/skills/` (new `--skills auto|yes|no`, default `auto`). Project copies duplicated the global skills and went stale when the pack was updated (#4). The installer now lists the files it wrote.
- `install_into_project.R`, `render_presentation.R` and `capture_slides.R` switch to a UTF-8 locale when R starts in the C locale, as agent shells often do, and pass it to child processes; paths with letters such as å or ø failed in `system2()` and in sf/GDAL. With no UTF-8 locale available they stop and say to set `LANG` (#3).

Validation: installer tests (new cases: user-level skills present, `--skills yes|no`, a non-ASCII target path in the C locale) and skill validation passed.

## 0.3.3 — 2026-12-09

- Theme: the vertical centring of short content (0.2.3) gets the space below the content from an empty in-flow `::before` spacer placed last (`order: 1`), rather than a bottom margin on the element before the speaker notes. Content no longer drops to the bottom of slides that have no notes, or whose last element is absolutely positioned (a footer or link that takes no space).

Validation: helper tests, skill validation and installer tests passed. The sampler rendered, and screenshots of all 26 slides were compared before and after the change: only `layout-guide` (a slide without notes) changed, and its table is now centred; the other 25 slides are pixel-identical.

## 0.3.2 — 2026-11-30

- `make-presentation` gains a "PowerPoint" section: a requested .pptx is a separate plain deck built with Quarto's native `pptx` format and the analysis project's figures; officer and mschart only for editable native charts; say when the slides could not be checked visually.

## 0.3.1 — 2026-11-30

- Shared package helper: `FISKWISE_INSTALL_MISSING=false` blocks installs; the old `R_AW_INSTALL_MISSING=false` still works.

## 0.3.0 — 2026-11-30

Changes from the Fiskwise ecosystem review (0.2.4–0.2.8):

- `capture_slides.R` deletes only the screenshots it wrote, runs Chrome without its sandbox only in CI or as root, and builds a percent-encoded `file://` URL that works with spaces, `#`, `?` and Windows drive letters.
- `render_presentation.R` keeps a `_files/` folder that existed before the render.
- `install_global_skills.R` installs to `~/.claude/skills` and `~/.agents/skills`, and `--force` backs up existing copies instead of deleting them. `install_into_project.R` copies from its own folder, so it runs from any working directory.
- `project.ai_model` is a list of exact model names; each agent appends its own, following wise-writing's AI-disclosure rule.
- Scripts decode Rscript's `~+~` encoding of spaces in their own path; `format_num()` accepts vectors; the shared package helper handles `repos = NULL`.
- Shorter skill descriptions with "Use when" triggers; `license` fields.

## 0.2.3 — 2026-11-20

- Theme type scale raised to the 0.2.2 rules: titles on the title slide, kickers, metadata, captions, card labels, metric notes, takeaways, tables (0.66 → 0.8 em; medium and tight densities 0.76 and 0.72 em), section labels and slide numbers. No visible sampler text is below 22 px except subscripts.
- New `.title-art` slot puts a picture central to the talk beside the title block; the sampler shows the Arctic map.
- With `center: false`, short slide content is centred vertically below the title; layouts that manage their own height (Prompt + output, edge figure, full figure, background image) are excluded.
- Sampler titles shortened to fit on one line.

Validation: helper tests, skill validation, installer tests, sampler render (5.6 MB), all 26 previews with catalogue order, site lint/build and desktop/mobile Playwright tests passed.

## 0.2.2 — 2026-11-20

- Text budget and type sizes: body text at least 26 px and captions and tables at least 22 px on the 1600×900 canvas; about 35 visible words and three or four boxes per concept slide; one-line titles; cut or split crowded slides instead of shrinking type. A picture central to the talk goes on the title slide, and short content is centred below the title. Lessons from the MeLRA 2026 deck.
- make-presentation budgets speaking time per slide (about three quarters of the slot) and starts each note with its time; review-presentation measures the smallest computed font size, counts words, sums note timings, and checks the title picture.

Validation: skill validation passed. Theme defaults and sampler layouts are unchanged.

## 0.2.1 — 2026-11-05

- Agents now propose a descriptive, searchable HTML filename (`<topic>-<meeting>-<YYYY-MM-DD>.html`) and record it in `render.output_file`; `presentation.html` is only the fallback. Updated the make-presentation workflow, AGENTS.md, slide-plan brief, README, and the `presentation.yml` comment.

Validation: skill validation and installer smoke tests passed.

## 0.2.0 — 2026-11-04

- Start the 0.2 series shared by all Fiskwise knowledge packs; add the agent-report issue form, PR template and reporting-back rule.

## 2026-10-30 — prompt and output layouts

- Added Prompt + output with beside as the default, plus above and floating alternatives, all with optional visible titles.
- Paired a concise prompt with a one-sentence model-named reply and a dominant result. Optional scientific captions appear directly below the output.
- Added shared model-label and simulated-figure helpers, copyable sampler examples, catalogue entries, and authoring/review guidance.
- Required illustrative previews to be identified and floating bubbles to be checked against data, axes, legends, and captions.

Validation: sampler render (5.3 MB), all 26 previews and catalogue order, helper checks, installer smoke tests, skill validation, and site lint/build passed. Desktop/mobile checks cover title-free slides, optional titles, captions and caption-free outputs, minimum text sizes, and learning-hub behavior.

## 2026-10-09 — review and learning-hub synchronization

- Updated layout selection guidance for Edge figure, Figure tabs, and Conclusion cards, plus title punctuation, transparent figure backgrounds, and final-slide credits.
- Replaced the browser test’s fixed 15-layout expectation with catalogue membership and order checks. The current catalogue contains 17 layouts and six features; the old assertion prevented GitHub Pages deployment.
- Removed the blank opening slide created by the first catalogue comment by placing its catalogue marker after the title heading. Screenshot validation now rejects unnamed and duplicate slides, and the catalogue generator enforces source order.
- Corrected Figure tabs styling to target RevealJS’s Tabby markup and retain labels of at least 16 pt; applied the same minimum to the final production credit. Added browser checks for tab selection and visible images.
- Kept the layout dialog focused on its heading when opened so mobile readers see the layout name and preview before the source-copy controls.
- Made Conclusion cards use equal-width columns for the documented two-to-four-card range.
- Added clear validation for missing tab titles in `print_tabs()` and regression checks in CI.

Validation: catalogue/source order and all 23 previews, sampler render (5.1 MB), helper checks, installer smoke tests, skill validation, site lint/build, and four desktop/mobile browser checks passed locally.

## 2026-10-08–09 — layout and authoring updates

- Added Figure tabs and `print_tabs()` for a named list of related plots, with an optional fallback figure.
- Added Conclusion cards with white cards, an optional generated bottom graphic, and a fragment sign-off.
- Changed Edge figure to occupy the right half from top to bottom while preserving aspect ratio; kept title, interpretation, and section label on the left.
- Aligned title-slide elements on a shared left edge and width, leaving space for an illustration on the right.
- Added `transparent_bg()` for package-themed figures and used it in the presentation theme; changed numeric thousands separators to spaces.
- Removed the top border from workflow cards and refined list and title-link styling inside cards.
- Added sampler guidance for wider canvases, vertical centering, screen-resolution figures, and file size.
- Required declarative content-slide titles without closing full stops.
- Added the final-slide `.credit-note` production line; its model name is supplied by `project.ai_model` in `presentation.yml`.

## 2026-09-02 — catalogue and dependencies

- Renamed patterns to layouts, separated layouts from features, and connected stable catalogue IDs to sampler source, rendered previews, and learning-hub links.
- Added tibble to the sampler and pinned CI dependencies.
