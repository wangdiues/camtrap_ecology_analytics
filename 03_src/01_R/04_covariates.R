source("03_src/01_R/01_analysis/extract_covariates.R")

run_stage_covariates <- function(cfg) {
  started_at <- Sys.time()
  result <- run_covariate_extraction_module(cfg)
  stage_result <- list(
    stage = "covariates",
    started_at = started_at,
    finished_at = Sys.time(),
    scripts = character(0),
    module = "extract_covariates",
    result = result
  )
  log_stage_result(stage_result, cfg)
  stage_result
}
