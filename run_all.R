suppressPackageStartupMessages({
  if (!requireNamespace("targets", quietly = TRUE)) {
    stop("Package 'targets' is required. Install with install.packages('targets').", call. = FALSE)
  }
  library(targets)
})

target_script <- "03_src/03_pipelines/_targets.R"
source("03_src/01_R/stage_registry.R")

args <- commandArgs(trailingOnly = TRUE)

stage_map <- ct_stage_map()

if (length(args) == 0) {
  message("Running full pipeline")
  tar_make(script = target_script)
} else {
  stage <- args[[1]]
  ct_validate_stage_name(stage)
  target_name <- ct_stage_to_target(stage)
  message(sprintf("Running stage: %s (%s)", stage, target_name))
  tar_make(script = target_script, names = target_name)
}
