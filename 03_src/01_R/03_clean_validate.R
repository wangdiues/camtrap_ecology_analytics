source("03_src/01_R/01_analysis/clean_validate.R")

run_stage_clean_validate <- function(cfg) {
  started_at <- Sys.time()
  result <- run_clean_validate_module(cfg)
  stage_result <- list(
    stage = "clean_validate",
    started_at = started_at,
    finished_at = Sys.time(),
    scripts = character(0),
    module = "integrated_clean_validate",
    result = result
  )
  log_stage_result(stage_result, cfg)
  stage_result
}
