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
