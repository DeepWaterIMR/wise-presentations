# Install this presentation starter into an existing analysis project.
#
# Example:
#   Rscript install_into_project.R --target /path/to/project
#   Rscript install_into_project.R \
#     --target /path/to/project \
#     --presentation-dir presentation
#   Rscript install_into_project.R --target /path/to/project --force
#   Rscript install_into_project.R --target /path/to/project --skills yes
#
# The installer does not edit or overwrite the target project's AGENTS.md or
# CLAUDE.md. Those files often contain domain-specific guidance.
#
# --skills auto (default) copies the make-presentation and review-presentation skills into
# the project root only when they are not installed for the user (~/.claude/skills or
# ~/.agents/skills, as Fiskwise and wise-presentations-install do): project copies would
# duplicate them and go stale when the pack is updated. --skills yes always copies them;
# --skills no never does.

# Paths with non-ASCII letters (for example "å") need a UTF-8 locale: in the C locale that
# agent shells often start with, system2() and sf/GDAL cannot handle them. Switch to a
# UTF-8 locale here and in the environment of child processes (git, Quarto, R), or stop
# with a message that says how to set one.
ensure_utf8_locale <- function() {
  if (isTRUE(l10n_info()[["UTF-8"]])) {
    return(invisible(TRUE))
  }
  for (candidate in c("C.UTF-8", "en_US.UTF-8", "en_GB.UTF-8")) {
    if (nzchar(suppressWarnings(Sys.setlocale("LC_CTYPE", candidate)))) {
      Sys.setenv(LANG = candidate, LC_CTYPE = candidate)
      Sys.unsetenv("LC_ALL")
      return(invisible(TRUE))
    }
  }
  stop(
    "R is not running in a UTF-8 locale. Set one before running this script, ",
    "for example: LANG=en_US.UTF-8 Rscript ...",
    call. = FALSE
  )
}
ensure_utf8_locale()

args <- commandArgs(trailingOnly = TRUE)

# The starter files are copied from beside this script, so the installer works from any
# working directory. Rscript encodes spaces in the script path as "~+~".
script_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
source_root <- if (length(script_arg)) {
  dirname(normalizePath(gsub("~+~", " ", sub("^--file=", "", script_arg[[1]]), fixed = TRUE)))
} else {
  getwd()
}

arg_value <- function(flag, default = NULL) {
  position <- match(flag, args)
  if (is.na(position)) {
    return(default)
  }
  if (position == length(args)) {
    stop("Missing value after ", flag)
  }
  args[[position + 1]]
}

target <- arg_value("--target")
if (is.null(target)) {
  stop(
    "Usage: Rscript install_into_project.R --target /path/to/project ",
    "[--presentation-dir docs/presentation] [--skills auto|yes|no] [--force]"
  )
}

target <- normalizePath(target, mustWork = TRUE)
presentation_dir <- arg_value("--presentation-dir", file.path("docs", "presentation"))
if (
  grepl("^(/|~|[[:alpha:]]:[/\\\\])", presentation_dir) ||
    any(strsplit(presentation_dir, "[/\\\\]")[[1]] == "..")
) {
  stop("--presentation-dir must be a relative folder within the target project.")
}
deck_dir <- normalizePath(
  file.path(target, presentation_dir),
  mustWork = FALSE
)
if (identical(deck_dir, target)) {
  stop("--presentation-dir must name a folder within the target project.")
}
force <- "--force" %in% args
skills_mode <- arg_value("--skills", "auto")
if (!skills_mode %in% c("auto", "yes", "no")) {
  stop("--skills must be auto, yes or no.")
}

installed_files <- character()

copy_one <- function(source, destination) {
  if (file.exists(destination) && !force) {
    stop(
      "Refusing to overwrite existing file: ",
      destination,
      "\nRerun with --force only after reviewing the existing presentation files."
    )
  }

  dir.create(dirname(destination), recursive = TRUE, showWarnings = FALSE)
  if (!file.copy(source, destination, overwrite = force)) {
    stop("Failed to copy ", source, " to ", destination)
  }
  installed_files <<- c(installed_files, destination)
}

copy_optional <- function(source, destination) {
  tryCatch(
    copy_one(source, destination),
    error = function(error) {
      warning(
        "Could not install optional agent workflow file ",
        destination,
        ": ",
        conditionMessage(error),
        call. = FALSE
      )
    }
  )
}

warn_if_ignored <- function(target, paths) {
  git <- Sys.which("git")
  if (!nzchar(git) || !dir.exists(file.path(target, ".git"))) {
    return(invisible(NULL))
  }

  relative_paths <- vapply(
    paths,
    function(path) {
      path <- normalizePath(path, mustWork = FALSE)
      prefix <- paste0(normalizePath(target, mustWork = TRUE), .Platform$file.sep)
      if (startsWith(path, prefix)) {
        substring(path, nchar(prefix) + 1)
      } else {
        path
      }
    },
    character(1)
  )

  ignored <- system2(
    git,
    args = c("-C", shQuote(target), "check-ignore", "--", shQuote(relative_paths)),
    stdout = TRUE,
    stderr = FALSE
  )
  status <- attr(ignored, "status")
  if (is.null(status)) {
    status <- 0
  }
  if (status == 0 && length(ignored)) {
    warning(
      "Some installed presentation files are ignored by the target repository:\n  ",
      paste(ignored, collapse = "\n  "),
      "\nAdd explicit .gitignore allowlist exceptions if these files should be versioned.",
      call. = FALSE
    )
  }
  invisible(NULL)
}

deck_files <- c(
  "README.md",
  "AGENTS.md",
  "CLAUDE.md",
  "presentation.qmd",
  "presentation.yml",
  "slide-plan.md",
  "render_presentation.R",
  "capture_slides.R",
  file.path("R", "package_setup.R"),
  file.path("R", "presentation_helpers.R"),
  file.path("R", "document_inputs.R"),
  file.path("assets", "theme.scss"),
  file.path("assets", "qa-fragments.html"),
  file.path("assets", "HI_logo_farger_engelsk.png"),
  file.path("assets", "fonts", "xkcd-script.ttf")
)

root_files <- c(
  file.path("agent-workflows", "make-presentation.md"),
  file.path("agent-workflows", "review-presentation.md"),
  file.path(".agents", "skills", "make-presentation", "SKILL.md"),
  file.path(".agents", "skills", "make-presentation", "references", "workflow.md"),
  file.path(".agents", "skills", "review-presentation", "SKILL.md"),
  file.path(".agents", "skills", "review-presentation", "references", "workflow.md"),
  file.path(".claude", "skills", "make-presentation", "SKILL.md"),
  file.path(".claude", "skills", "make-presentation", "references", "workflow.md"),
  file.path(".claude", "skills", "review-presentation", "SKILL.md"),
  file.path(".claude", "skills", "review-presentation", "references", "workflow.md")
)

# The deck skills are registered for the user when both have a SKILL.md in one of the
# user-level skill directories.
global_skill_dirs <- path.expand(c("~/.claude/skills", "~/.agents/skills"))
skills_registered <- vapply(
  global_skill_dirs,
  function(directory) {
    all(file.exists(file.path(directory, c("make-presentation", "review-presentation"), "SKILL.md")))
  },
  logical(1)
)
install_skills <- switch(skills_mode,
  yes = TRUE,
  no = FALSE,
  auto = !any(skills_registered)
)

message("Installing presentation starter into ", deck_dir)

for (source in deck_files) {
  copy_one(
    file.path(source_root, source),
    file.path(deck_dir, source)
  )
}

if (install_skills) {
  for (source in root_files) {
    copy_optional(file.path(source_root, source), file.path(target, source))
  }
} else if (identical(skills_mode, "auto")) {
  message(
    "Skipped the project skill copies: make-presentation and review-presentation are ",
    "installed in ", paste(global_skill_dirs[skills_registered], collapse = " and "),
    ". Use --skills yes to copy them into the project anyway."
  )
} else {
  message("Skipped the project skill copies (--skills no).")
}

warn_if_ignored(target, installed_files)

message("")
message("Wrote ", length(installed_files), " files:")
prefix <- paste0(target, .Platform$file.sep)
message(paste0("  ", sub(prefix, "", installed_files, fixed = TRUE), collapse = "\n"))
message("")
message("Next steps:")
message("  1. Familiarize yourself with the analysis project.")
message("  2. Discuss the presentation, including the HTML output filename, and update ", presentation_dir, "/slide-plan.md.")
message("  3. Show the slide plan to the user and wait for approval.")
message(
  "  4. Render from ",
  presentation_dir,
  "/, or call render_presentation.R by path from another working directory:"
)
message("     Rscript render_presentation.R --project-root ", shQuote(target))
message("  5. Capture QA screenshots from ", presentation_dir, "/:")
message("     Rscript capture_slides.R")
message("  6. Add short make-presentation and review-presentation pointers to the project's AGENTS.md.")
