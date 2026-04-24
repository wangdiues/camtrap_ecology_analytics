args <- commandArgs(trailingOnly = TRUE)

if (length(args) == 0) {
  stop(
    "Usage: Rscript run_stage.R <stage>\nExample: Rscript run_stage.R phase3",
    call. = FALSE
  )
}

stage <- args[[1]]
source("03_src/01_R/stage_registry.R")
source("03_src/01_R/pipeline_runtime.R")

# Initialise file-based logging if enabled in 01_config/logging.yml
cfg_for_log <- tryCatch(load_project_config(), error = function(e) NULL)
if (!is.null(cfg_for_log)) init_pipeline_logging(cfg_for_log)

suppressPackageStartupMessages({
  if (!requireNamespace("targets", quietly = TRUE)) {
    stop("Package 'targets' is required. Install with install.packages('targets').", call. = FALSE)
  }
  library(targets)
})

ct_validate_stage_name(stage)
target_name <- ct_stage_to_target(stage)

tar_make(script = "03_src/03_pipelines/_targets.R", names = target_name)
