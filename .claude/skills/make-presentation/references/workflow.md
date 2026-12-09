# Make a presentation

Use this workflow to plan and build a scientific Quarto presentation from this template. Treat the requested presentation folder as the presentation root.

## Orient

Read `README.md`, `AGENTS.md`, `presentation.yml`, and `slide-plan.md`, then learn the surrounding analysis project. Identify its purpose, workflow, compact result objects, data-loading scripts, and candidate figures, images, tables, and explanatory diagrams. Keep local absolute paths, credentials, private URLs, and unpublished personal details out of committed files.

## Agree on the presentation

Discuss the audience, duration, meeting context, purpose, one-sentence story, and HTML output filename. Propose a descriptive, searchable filename in the form `<topic>-<meeting>-<YYYY-MM-DD>.html` (lowercase, hyphen-separated, for example `cod-assessment-afwg-2026-04-21.html`) and record the agreed name in `render.output_file` in `presentation.yml`. Do not leave the generic `presentation.html`, which is hard to find later with desktop search; it is only the fallback when no name is configured. Budget time before slides: give each slide a speaking time (about one minute for a concept slide, one to two for a demo) and keep the total at about three quarters of the slot, leaving the rest for questions. Plan fewer slides rather than denser ones. Update `slide-plan.md` with one message, one primary source of evidence or explanation, one named layout, draft visible text, notes, and status per slide.

Show the proposed overview and wait for explicit approval before expanding `presentation.qmd` or rendering a new presentation. Approval of the plan is the hard gate.

## Build from stable inputs

Use the live learning hub when choosing a layout; in the template repository, `slide-layouts.yml` is the catalogue source. Give each content slide a declarative sentence title, without a closing full stop, and use the matching named class. Prompt + output may instead use an empty heading when the prompt already establishes the purpose. When a figure or image is present, give it most of the slide's content area.

Keep analysis logic in the analysis project or small helpers. Read numbers and figures from `data.summary_file`, named `data.inputs`, or a project data-loading script; never transcribe model results from another presentation.

When no compact summary exists, add project-relative inputs and a focused adapter or refresh helper. Fail clearly when required inputs are missing. Reuse plotting helpers when a figure appears more than once. Keep inline graphics at screen resolution and pre-optimize large external images.

Move detail into speaker notes, preserve scientific meaning and uncertainty, and follow the text budget and type sizes in `AGENTS.md`. Start each speaker note with its time, for example `**1:00.**`. Add captions when the analyst wants them; for scientific Prompt + output figures, recommend a short caption when axes and legends leave needed context.

On the title slide, keep author, organisation and date as separate paragraphs (a blank line between them) inside `.title-meta`, also when copying the block from another deck. Never separate lines with Markdown hard breaks made of trailing spaces: editors and copy routes strip them, and the three items then run together on one line.

Finish the final slide with the `.credit-note` production line from `AGENTS.md`, and append the exact name of the model you are running as to the `project.ai_model` list in `presentation.yml` (replace only the template placeholder; keep models already listed).

## Decks fed from rendered documents

When the deck must follow an analysis that keeps changing (a benchmark, an assessment rerun after model changes), take figures, tables and numbers from the analysis project's rendered Quarto documents so that no result is typed by hand. Render those documents with `embed-resources: true` and give every figure and table a Quarto label. In the deck's setup chunk, `source("R/document_inputs.R")` and register the documents once:

```r
docs <- doc_registry(
  c(data = "data-report.html", model = "model-report.html"),
  root = "../reports",
  titles = c(data = "Data report", model = "Model report"),
  url = "https://<published site>/"
)
```

- `doc_figure(docs, "model", "fig-index")` writes the figure's embedded image to `assets/generated/` and returns its path for `![](...)`. Pass `transparent = "edge"` for maps (white connected to the image edge becomes transparent, so a white sea inside the map stays) or `"all"` for charts (all near-white pixels, including panel backgrounds); `make_transparent()` does the same for any PNG or JPEG.
- `doc_table(docs, key, "tbl-label")` returns a table as character columns; convert cells with `doc_number()`.
- `doc_match(docs, key, pattern)` returns the capture groups of a sentence in the document's text, for a number in a title or note.
- `doc_note(docs, key, "fig-label")` gives a speaker-note source line with the document's link, version (`doc_version()`) and the figure caption; `doc_link()` gives the link alone.
- Compute result titles with inline R from the analysis configuration (the selected model, its terms and family, thresholds) or from `doc_match()`, never as typed text.
- When the deck reads cached model results, have the analysis call `write_cache_stamp(spec, file)` with the specification that produced them, and call `check_cache_stamp(spec, file)` at the top of the deck with the specification read from the same configuration, so the render stops when the caches are older than the model.

Every helper stops with a message naming the document when a file, label or sentence is gone; fix the label or pattern rather than falling back to a typed value. Refresh in order: rerun the analysis, rerender its documents, then rerender the deck and review it. Redraw a figure in the deck instead when the document's version is unsuitable for slides (for example a JPEG map with a white sea, or small labels), using the analysis project's own data and plotting functions.

## Demonstrate prompts

Use `.prompt-output` by default, adding `.prompt-output-above` or `.prompt-output-floating` when the output needs a different composition. Keep the prompt short and the reply to one first-person sentence describing what was done. Label the reply with the responding model's own concise name via `prompt_reply_label(cfg$project$ai_model)`, falling back to “Agent reply” only when unavailable. Prefer a graphical output that suits the request. Reuse rerenderable results and distinguish any estimated or simulated preview from an executed analysis. A short scientific caption belongs directly below the output; keep detailed methods in notes. For floating bubbles, check data, axes, legends, and captions and change arrangement if no empty region is available.

## PowerPoint

This pack delivers RevealJS HTML (and PDF); it has no PowerPoint layouts yet. When the user needs a .pptx, say so first, then build a separate, plain deck rather than converting the HTML one:

- Use Quarto's native `format: pptx`. It needs only R and Quarto. Use the institute's PowerPoint template as `reference-doc` when one is available, and insert the analysis project's own figure files so the deck matches the report.
- Use the R packages officer and mschart only when the user asks for editable native charts. They are optional: install them through `r-package-setup` with the user's consent.
- Check the deck visually in PowerPoint or LibreOffice when either is available. Without them, say that the slides were not checked visually, and check what can be read from the file: slide count, text length per placeholder, and image sizes within the slide.

After building, follow the `review-presentation` skill. The presentation is not complete until the rendered path has been visually reviewed.
