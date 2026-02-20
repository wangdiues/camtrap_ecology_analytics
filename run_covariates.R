suppressPackageStartupMessages({
  if (!requireNamespace("yaml", quietly = TRUE)) {
    stop("Package 'yaml' is required. Install with install.packages('yaml').", call. = FALSE)
  }
  if (!requireNamespace("sf", quietly = TRUE) || !requireNamespace("terra", quietly = TRUE)) {
    stop("Packages 'sf' and 'terra' are required. Install them first.", call. = FALSE)
  }
})

source("src/analysis_scripts/extract_external_covariates.R")
