# Install this repository's skill packages into the user-level skill directories of Claude Code
# (~/.claude/skills) and Codex and other agents (~/.agents/skills), as the other Fiskwise packs
# do; --target DIR installs into one directory instead. Each package carries its workflow
# reference, so it is independent of the checkout after installation. --force moves existing
# copies to ~/.agents/skill-backups/<timestamp>/ (with --target, to skill-backups/ beside it)
# instead of deleting them.

args <- commandArgs(trailingOnly = TRUE)
value_after <- function(flag, default = NULL) {
  position <- match(flag, args)
  if (is.na(position)) return(default)
  if (position == length(args)) stop("Missing value after ", flag)
  args[[position + 1L]]
}

script_arg <- sub("^--file=", "", commandArgs(trailingOnly = FALSE)[grep("^--file=", commandArgs(trailingOnly = FALSE))][[1L]])
script_arg <- gsub("~\\+~", " ", script_arg)
repo_root <- normalizePath(file.path(dirname(normalizePath(script_arg, mustWork = TRUE)), ".."), mustWork = TRUE)
source_root <- file.path(repo_root, ".agents", "skills")
skills <- c(
  "make-presentation", "review-presentation", "maintain-presentation-template",
  "wise-presentations-install", "wise-presentations-update"
)
targets <- path.expand(value_after("--target", c("~/.claude/skills", "~/.agents/skills")))
force <- "--force" %in% args

missing_sources <- skills[!vapply(file.path(source_root, skills, "SKILL.md"), file.exists, logical(1))]
if (length(missing_sources)) stop("Missing skill packages: ", paste(missing_sources, collapse = ", "))

# An existing entry is a folder, a file, or a link (possibly broken, so test with Sys.readlink).
present <- function(path) {
  link <- Sys.readlink(path)
  file.exists(path) | (!is.na(link) & nzchar(link))
}
destinations <- as.vector(outer(targets, skills, file.path))
conflicts <- destinations[present(destinations)]
if (length(conflicts) && !force) {
  stop(
    "Skill destination already exists; review it or rerun with --force to back up only these owned ",
    "skill folders and replace them:\n  ",
    paste(conflicts, collapse = "\n  ")
  )
}
# Backups go where the other packs put them; a staged --target keeps its own beside it.
backup_base <- if (is.null(value_after("--target"))) "~/.agents/skill-backups" else
  file.path(dirname(targets[[1L]]), "skill-backups")
backup_root <- file.path(path.expand(backup_base), format(Sys.time(), "%Y%m%d-%H%M%S"))

for (target in targets) {
  dir.create(target, recursive = TRUE, showWarnings = FALSE)
  target <- normalizePath(target, mustWork = TRUE)
  for (skill in skills) {
    destination <- file.path(target, skill)
    if (present(destination)) {
      dir.create(backup_root, recursive = TRUE, showWarnings = FALSE)
      backup <- file.path(backup_root, paste0(sub("^[.]", "", basename(dirname(target))), "-", skill))
      if (!file.rename(destination, backup)) stop("Could not move ", destination, " to ", backup)
      message("Moved the existing ", destination, " to ", backup)
    }
    if (!file.copy(file.path(source_root, skill), target, recursive = TRUE)) {
      stop("Failed to install skill package: ", skill)
    }
    if (!file.exists(file.path(destination, "references", "workflow.md"))) {
      stop("Installed skill package is missing its workflow reference: ", skill)
    }
    message("Installed ", skill, " to ", destination)
  }
}
