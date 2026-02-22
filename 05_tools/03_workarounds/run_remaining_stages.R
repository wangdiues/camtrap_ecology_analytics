setwd("F:/camtrap_ecology_analytics")
source("03_src/01_R/pipeline_runtime.R")
cfg <- load_project_config("01_config/config.yml")

for (stage in c("behaviormap", "tiger_prey", "tiger_human", "extensions")) {
  message(sprintf("=== Running stage: %s ===", stage))
  tryCatch({
    run_stage(stage, cfg)
    message(sprintf("=== %s complete ===", stage))
  }, error = function(e) {
    message(sprintf("!!! %s FAILED: %s", stage, e$message))
  })
}
message("=== All remaining stages done ===")
