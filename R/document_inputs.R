# Inputs read from rendered Quarto documents (self-contained HTML).
#
# A deck that follows a changing analysis can take its figures, tables and numbers from the
# rendered analysis documents instead of retyping them. Each helper finds its object by the
# Quarto label (`fig-...`, `tbl-...`) or by a sentence pattern and stops when it is gone, so a
# renamed label or reworded sentence breaks the render instead of leaving a stale slide.
# Refresh order: rerender the documents, then the deck.
#
# Packages: jsonlite (figures), xml2 and rvest (tables, captions, text), png and jpeg
# (make_transparent()). They are checked when a helper needs them, not attached.

`%||%` <- function(x, fallback) {
  if (is.null(x) || length(x) == 0 || identical(x, "")) fallback else x
}

need_packages <- function(packages, what) {
  missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing)) {
    stop(what, " needs the R package(s) ", paste(missing, collapse = ", "), ".", call. = FALSE)
  }
}

#' Register the rendered documents a deck reads from
#'
#' @param files Named character vector of HTML files, relative to `root`; the names are the
#'   keys used by the other helpers.
#' @param root Folder of the rendered documents, relative to the deck or absolute.
#' @param titles Optional named character vector of display titles (defaults to the keys).
#' @param url Optional base URL of the published documents, for `doc_link()`.
#' @param prefix Optional prefix for image files written by `doc_figure()`.
#' @return A registry (environment) passed as `docs` to the other helpers.
doc_registry <- function(files, root = ".", titles = NULL, url = NULL, prefix = NULL) {
  if (is.null(names(files)) || any(!nzchar(names(files)))) {
    stop("doc_registry(): name every file, for example c(model = \"model-report.html\").")
  }
  registry <- new.env(parent = emptyenv())
  registry$files <- files
  registry$root <- root
  registry$titles <- titles %||% stats::setNames(names(files), names(files))
  registry$url <- url
  registry$prefix <- prefix
  registry$cache <- new.env(parent = emptyenv())
  registry
}

doc_path <- function(docs, key) {
  if (!key %in% names(docs$files)) stop("Unknown document key '", key, "'.", call. = FALSE)
  file.path(docs$root, docs$files[[key]])
}

#' Source HTML of a rendered document (cached); stops when the file is missing
doc_text <- function(docs, key) {
  if (!is.null(docs$cache[[key]])) return(docs$cache[[key]])
  path <- doc_path(docs, key)
  if (!file.exists(path)) {
    stop("Rendered document missing: ", path, ". Render it before the deck.", call. = FALSE)
  }
  text <- paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  assign(key, text, envir = docs$cache)
  text
}

# The HTML of one figure: from its id to the start of the next figure.
doc_figure_block <- function(docs, key, fig) {
  text <- doc_text(docs, key)
  start <- regexpr(sprintf('id="%s"', fig), text, fixed = TRUE)
  if (start < 0) {
    stop("Figure '", fig, "' not found in ", doc_path(docs, key), ". Was the label renamed?", call. = FALSE)
  }
  rest <- substr(text, start + 1, nchar(text))
  next_figure <- regexpr('id="fig-(?![^"]*-caption-)', rest, perl = TRUE)
  if (next_figure > 0) rest <- substr(rest, 1, next_figure)
  rest
}

#' Write the image of a document figure to a file and return its path
#'
#' @param fig Quarto figure label, for example "fig-index".
#' @param n Which image of the figure, for a figure with several panels or images.
#' @param transparent FALSE keeps the image; "edge" or "all" pass it to `make_transparent()`.
#' @param out_dir Folder for the extracted image (ignored by Git in the template).
doc_figure <- function(docs, key, fig, n = 1, transparent = FALSE, out_dir = "assets/generated") {
  need_packages("jsonlite", "doc_figure()")
  block <- doc_figure_block(docs, key, fig)
  hits <- regmatches(block, gregexpr('src="data:image/(png|jpeg);base64,[^"]+"', block))[[1]]
  if (length(hits) < n) {
    stop("Figure '", fig, "' in ", doc_path(docs, key), " has ", length(hits), " embedded image(s), not ", n,
         ". Render the document with embed-resources: true.", call. = FALSE)
  }
  ext <- if (grepl("data:image/png", hits[[n]], fixed = TRUE)) "png" else "jpg"
  encoded <- sub('"$', "", sub('^src="data:image/[a-z]+;base64,', "", hits[[n]]))
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  name <- paste(c(docs$prefix, key, sub("^fig-", "", fig), n), collapse = "-")
  out <- file.path(out_dir, paste0(name, ".", ext))
  writeBin(jsonlite::base64_dec(encoded), out)
  if (!isFALSE(transparent)) out <- make_transparent(out, all = identical(transparent, "all"))
  out
}

#' Caption of a document figure, without the "Figure N:" prefix
doc_caption <- function(docs, key, fig) {
  need_packages("xml2", "doc_caption()")
  block <- doc_figure_block(docs, key, fig)
  caption <- regmatches(block, regexpr("(?s)<figcaption[^>]*>.*?</figcaption>", block, perl = TRUE))
  if (!length(caption)) return("")
  caption <- xml2::xml_text(xml2::read_html(paste0("<p>", gsub("<[^>]+>", "", caption), "</p>")))
  caption <- gsub(" ", " ", caption)
  trimws(sub("^Figure\\s*\\d+\\s*:\\s*", "", trimws(caption)))
}

#' A table of a document by its Quarto label, as a tibble of character columns
doc_table <- function(docs, key, tbl) {
  need_packages(c("xml2", "rvest", "tibble"), "doc_table()")
  node <- rvest::html_element(xml2::read_html(doc_text(docs, key)), paste0("#", tbl))
  if (inherits(node, "xml_missing")) {
    stop("Table '", tbl, "' not found in ", doc_path(docs, key), ". Was the label renamed?", call. = FALSE)
  }
  table <- rvest::html_table(rvest::html_element(node, "table"), convert = FALSE)
  tibble::as_tibble(table, .name_repair = "unique")
}

#' Visible text of a document without code, scripts or styles (cached)
doc_plain <- function(docs, key) {
  need_packages(c("xml2", "rvest"), "doc_plain()")
  cache_key <- paste0(key, "\r_plain")
  if (!is.null(docs$cache[[cache_key]])) return(docs$cache[[cache_key]])
  html <- xml2::read_html(doc_text(docs, key))
  xml2::xml_remove(rvest::html_elements(html, "script, style, pre, .sourceCode"))
  text <- gsub("\\s+", " ", gsub(" ", " ", rvest::html_text2(html)))
  assign(cache_key, text, envir = docs$cache)
  text
}

#' Capture groups of the first match of a Perl regular expression in a document's text
#'
#' Stops when the sentence is reworded, so a result title never shows a stale or missing value.
#' Returns the whole match when the pattern has no groups.
doc_match <- function(docs, key, pattern) {
  text <- doc_plain(docs, key)
  match <- regmatches(text, regexec(pattern, text, perl = TRUE))[[1]]
  if (!length(match)) {
    stop("Pattern not found in ", doc_path(docs, key), ": ", pattern, ". Was the text reworded?", call. = FALSE)
  }
  if (length(match) == 1) match else match[-1]
}

#' Number from table or text, such as "1 591", "15%", "−0.42" or "0.424"
doc_number <- function(x) {
  as.numeric(gsub("[^0-9.eE+-]", "", gsub("−", "-", x)))
}

#' Version shown in a document's title block: the date, or a pattern's first group
doc_version <- function(docs, key, pattern = '<p class="date">([^<]+)</p>') {
  match <- regmatches(doc_text(docs, key), regexec(pattern, doc_text(docs, key)))[[1]]
  if (!length(match)) {
    stop("No version found in ", doc_path(docs, key), " with pattern ", pattern, ".", call. = FALSE)
  }
  trimws(match[[2]])
}

#' Markdown link to the published document, or its title when no URL is registered
doc_link <- function(docs, key) {
  if (is.null(docs$url)) return(docs$titles[[key]])
  sprintf("[%s](%s%s)", docs$titles[[key]], docs$url, docs$files[[key]])
}

#' Speaker-note line naming the source of a figure: document, version and caption
doc_note <- function(docs, key, fig) {
  sprintf("Source: %s (version %s). %s", doc_link(docs, key), doc_version(docs, key), doc_caption(docs, key, fig))
}

#' Make the white background of an image transparent
#'
#' By default only white connected to the image edge is removed (a flood fill), so white
#' inside the figure stays: use this for maps, whose ocean or land may be white. `all = TRUE`
#' removes every near-white pixel, including the panel backgrounds of charts. Pixels next to
#' the removed area get partial transparency to avoid a white halo.
#'
#' @param path PNG or JPEG file.
#' @param tol Lightness tolerance for "white"; JPEG noise needs more than PNG.
#' @param soft Width of the partial-transparency ramp at the edge.
#' @return Path of the PNG written beside `path` with the suffix "-transparent".
make_transparent <- function(path, all = FALSE, tol = NULL, soft = 0.15) {
  is_png <- grepl("\\.png$", path, ignore.case = TRUE)
  need_packages(if (is_png) "png" else c("png", "jpeg"), "make_transparent()")
  tol <- tol %||% if (is_png) 0.06 else 0.12
  img <- if (is_png) png::readPNG(path) else jpeg::readJPEG(path)
  if (length(dim(img)) == 2) img <- array(img, c(dim(img), 3))
  h <- dim(img)[1]
  w <- dim(img)[2]
  rgb <- img[, , 1:3, drop = FALSE]
  lightness <- pmin(rgb[, , 1], rgb[, , 2], rgb[, , 3])
  white <- lightness >= 1 - tol
  reach <- if (all) white else matrix(FALSE, h, w)
  reach[c(1, h), ] <- white[c(1, h), ]
  reach[, c(1, w)] <- reach[, c(1, w)] | white[, c(1, w)]
  # Fill along whole runs of white pixels, alternating columns and rows, until stable.
  fill_runs <- function(reach, white) {
    rows <- nrow(white)
    start <- white & rbind(TRUE, !white[-rows, , drop = FALSE])
    run <- matrix(cumsum(start), rows) * white
    hit <- unique(run[reach & white])
    matrix(run %in% hit[hit > 0], rows)
  }
  while (!all) {
    before <- sum(reach)
    reach <- fill_runs(reach, white)
    reach <- t(fill_runs(t(reach), t(white)))
    if (sum(reach) == before) break
  }
  near <- reach
  near[-1, ] <- near[-1, ] | reach[-h, ]
  near[-h, ] <- near[-h, ] | reach[-1, ]
  near[, -1] <- near[, -1] | reach[, -w]
  near[, -w] <- near[, -w] | reach[, -1]
  alpha <- if (dim(img)[3] == 4) img[, , 4] else matrix(1, h, w)
  edge <- near & !reach
  alpha[edge] <- pmin(alpha[edge], pmax(0, (1 - lightness[edge]) / soft))
  alpha[reach] <- 0
  out <- sub("\\.(png|jpe?g)$", "-transparent.png", path, ignore.case = TRUE)
  png::writePNG(array(c(rgb, alpha), c(h, w, 4)), out)
  out
}

#' Record the specification that cached results were computed from
#'
#' Call from the analysis after its caches are written. `spec` is any R object that defines
#' the results: model settings from a configuration file, data file hashes, a version string.
write_cache_stamp <- function(spec, stamp_file) {
  dir.create(dirname(stamp_file), recursive = TRUE, showWarnings = FALSE)
  saveRDS(spec, stamp_file)
  invisible(stamp_file)
}

#' Stop the render when cached results were computed from another specification
#'
#' Call at the top of a deck that reads caches or documents built from them, with the
#' specification the deck expects (usually read from the same configuration file).
check_cache_stamp <- function(spec, stamp_file) {
  if (!file.exists(stamp_file)) {
    stop("Cache stamp missing: ", stamp_file, ". Rerun the analysis that writes the caches.", call. = FALSE)
  }
  if (!identical(readRDS(stamp_file), spec)) {
    stop("The caches behind ", stamp_file, " were computed from another specification. ",
         "Rerun the analysis and rerender its documents before the deck.", call. = FALSE)
  }
  invisible(TRUE)
}
