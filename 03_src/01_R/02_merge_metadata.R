run_stage_build_records <- function(cfg) {
  # Reserved for future metadata/record merge modularization.
  result <- list(
    stage = "build_records",
    started_at = Sys.time(),
    finished_at = Sys.time(),
    scripts = character(0)
  )
  log_stage_result(result, cfg)
  result
}
