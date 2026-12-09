# Validate tab headings before they become generated Markdown.
source('R/presentation_helpers.R')
for (plots in list(list(1), setNames(list(1), ''), setNames(list(1), NA_character_))) {
  stopifnot(inherits(try(print_tabs(plots), silent = TRUE), 'try-error'))
}
stopifnot(identical(capture.output(print_tabs(list())), c('  ', '### Figure  ')))
output <- capture.output(print_tabs(list(First = 1, Second = 2)))
stopifnot(any(output == '### First   '), any(output == '### Second   '))
message('Tab-heading validation and empty fallback passed.')

for (model in list(NULL, character(), NA_character_, "", "  ", "AI model name")) {
  stopifnot(identical(prompt_reply_label(model), "Agent reply"))
}
stopifnot(
  identical(prompt_reply_label("Codex, GPT-6.1 Sol"), "GPT-6.1 Sol"),
  identical(prompt_reply_label("Claude Opus 5.5"), "Claude Opus 5.5")
)
message('Reply labels preserve model names and handle unavailable configuration.')

# Each title-slide metadata item is its own paragraph. Markdown hard breaks made of two
# trailing spaces are invisible and are stripped by editors and copy routes, which merges
# author, organisation and date into one line (#6).
source_lines <- readLines('presentation.qmd', warn = FALSE)
meta_start <- grep('^::: *\\{\\.title-meta\\}', source_lines)
stopifnot(length(meta_start) == 1L)
meta_end <- meta_start + which(grepl('^:::', source_lines[-seq_len(meta_start)]))[[1L]]
meta_lines <- source_lines[(meta_start + 1L):(meta_end - 1L)]
filled <- nzchar(trimws(meta_lines))
if (any(filled[-1L] & filled[-length(filled)]) || any(grepl(' +$', meta_lines))) {
  stop('Separate the .title-meta items in presentation.qmd with blank lines, not trailing spaces.')
}
message('Title-slide metadata items are separate paragraphs.')

# Helpers that read rendered Quarto documents (R/document_inputs.R), on a minimal document
# with Quarto's figure, table and title-block markup.
source('R/document_inputs.R')
fixture <- file.path(tempdir(), 'document-inputs')
dir.create(fixture, showWarnings = FALSE)
image <- array(1, c(20, 30, 3))
image[6:15, 11:20, ] <- 0.2
image_file <- file.path(fixture, 'figure.png')
png::writePNG(image, image_file)
encoded <- jsonlite::base64_enc(readBin(image_file, 'raw', file.size(image_file)))
writeLines(c(
  '<html><body><header><p class="date">December 1, 2026</p></header>',
  '<p>The recommended model explains 42.5% of the deviance in 1&nbsp;591 hauls.</p>',
  '<div id="fig-index" class="quarto-float quarto-figure"><figure>',
  paste0('<img src="data:image/png;base64,', encoded, '">'),
  '<figcaption id="fig-index-caption-1">Figure&nbsp;1: Biomass index.</figcaption></figure></div>',
  '<div id="tbl-models" class="cell quarto-float"><table><thead><tr><th>Model</th><th>AIC</th></tr></thead>',
  '<tbody><tr><td>A</td><td>1 020.4</td></tr><tr><td>B</td><td>−1.5</td></tr></tbody></table></div>',
  '</body></html>'
), file.path(fixture, 'report.html'))
docs <- doc_registry(c(model = 'report.html'), root = fixture, titles = c(model = 'Model report'),
                     url = 'https://example.org/', prefix = 'test')
figure <- doc_figure(docs, 'model', 'fig-index', transparent = 'edge', out_dir = fixture)
alpha <- png::readPNG(figure)[, , 4]
stopifnot(
  alpha[1, 1] == 0, alpha[10, 15] == 1,
  identical(doc_caption(docs, 'model', 'fig-index'), 'Biomass index.'),
  identical(doc_number(doc_table(docs, 'model', 'tbl-models')$AIC), c(1020.4, -1.5)),
  identical(doc_match(docs, 'model', 'explains ([0-9.]+)% of the deviance in ([0-9 ]+) hauls'), c('42.5', '1 591')),
  identical(doc_version(docs, 'model'), 'December 1, 2026'),
  identical(doc_note(docs, 'model', 'fig-index'),
            'Source: [Model report](https://example.org/report.html) (version December 1, 2026). Biomass index.')
)
for (failing in list(
  quote(doc_figure(docs, 'model', 'fig-renamed', out_dir = fixture)),
  quote(doc_table(docs, 'model', 'tbl-renamed')),
  quote(doc_match(docs, 'model', 'explained ([0-9.]+)')),
  quote(doc_text(doc_registry(c(gone = 'missing.html'), root = fixture), 'gone'))
)) {
  stopifnot(inherits(try(eval(failing), silent = TRUE), 'try-error'))
}
stamp <- file.path(fixture, 'cache-stamp.rds')
write_cache_stamp(list(family = 'tweedie'), stamp)
stopifnot(
  isTRUE(check_cache_stamp(list(family = 'tweedie'), stamp)),
  inherits(try(check_cache_stamp(list(family = 'gamma'), stamp), silent = TRUE), 'try-error')
)
message('Document inputs read figures, captions, tables, sentences, versions and stamps, and stop on renamed labels.')
