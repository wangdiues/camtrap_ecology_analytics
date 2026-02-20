suppressPackageStartupMessages({
  if (!requireNamespace("renv", quietly = TRUE)) {
    stop("renv is required. Install with install.packages('renv').", call. = FALSE)
  }
})

renv::consent(TRUE)
renv::settings$use.cache(FALSE)
renv::snapshot(prompt = FALSE)
cat("renv.lock finalized from current project library.\n")
