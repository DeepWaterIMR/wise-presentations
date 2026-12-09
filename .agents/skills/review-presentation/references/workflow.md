# Review a presentation

Use this workflow when an approved or existing presentation needs rendering, visual QA, correction, or delivery.

## Inspect before rendering

Read the slide source, configuration, theme, and recent analysis outputs. Confirm that displayed values are generated from current project inputs and that required files exist. Review source rather than generated HTML for semantics.

## Render

Run `Rscript render_presentation.R` from the presentation folder or call the script by path. The script sets its own working directory, derives the browser title from `presentation.yml`, embeds resources, and reports output size. Treat missing dependencies or inputs as blockers; do not substitute stale values. R needs a UTF-8 locale for paths with non-ASCII letters: `render_presentation.R` and `capture_slides.R` switch to one when an agent shell starts R in the C locale, and stops with a message when none is available; then rerun with `LANG=en_US.UTF-8`.

## Capture and inspect

Run `Rscript capture_slides.R` or use an integrated background browser. The capture script uses an isolated profile and supports slides with background images. Do not take over the user's interactive desktop browser.

Inspect every slide for overflow, labels below 16 pt, clipped content, weak hierarchy, awkward whitespace, inconsistent spacing, crowded tables, fragment resting states, non-declarative content titles, titles ending in a full stop, a missing `.credit-note` on the final slide or one whose model is not the agent that built the deck, figures that are too small, and an unclear relationship between the title and primary evidence or explanation. For Prompt + output, an empty title is intentional: check that the prompt establishes the purpose, the one-sentence reply uses the responding model's own name (or the unavailable-name fallback), any scientific caption is below the figure and readable, and floating bubbles cover no data, axes, legends, or caption. Inspect the contact sheet for presentation-level rhythm and the individual images for detail.

Check the text budget numerically, not only by eye. Measure the smallest computed font size of visible text on each slide in the browser (for example `getComputedStyle` over elements with text, excluding notes) and fix anything below the sizes in `AGENTS.md`. Count the visible words on concept slides and cut those well above about 35. Sum the speaker-note timings against the slot. Check that the title slide carries a picture central to the talk and that no slide leaves its lower half empty. Do not infer appearance from generated HTML text.

## Correct and repeat

Fix source files, rerender, and reinspect affected slides without asking for another approval when the presentation plan is already approved. Continue until the requested result works or a real blocker remains. Check that self-contained HTML has not grown to tens of megabytes; optimize embedded media when it has.

## Deliver

Keep source, configuration, helpers, and the approved slide plan under version control. Deliver self-contained HTML and any requested PDF. Export a PDF from reveal.js's PDF mode, not from the normal view: open the HTML with `?print-pdf` appended to the address (or press E), then in Chrome choose Print, Save as PDF, Landscape, Margins None, and Background graphics on. A plain print of the normal view gives an unstyled A4 flow. For an unattended export, run headless Chrome with an isolated profile, for example `chrome --headless=new --user-data-dir=<temporary folder> --no-pdf-header-footer --virtual-time-budget=15000 --print-to-pdf=<deck>.pdf "file://<path>/<deck>.html?print-pdf"`, and check that the PDF has one page per slide (rerun if it has only one). Inspect the title slide and every layout with an absolutely positioned figure in the PDF itself. Add PowerPoint only when a separately validated export workflow is required. Report incomplete coverage or unresolved layout risks explicitly.
