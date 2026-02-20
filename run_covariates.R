source("03_src/01_R/pipeline_runtime.R")
source("03_src/01_R/01_analysis/extract_covariates.R")

cfg <- load_project_config("01_config/config.yml")
res <- run_covariate_extraction_module(cfg)

message("Covariate extraction complete.")
message(sprintf("Stations processed: %s", res$n_stations))
message(sprintf("Station covariates: %s", res$station_covariates))
message(sprintf("Event-level enriched data: %s", res$event_covariates))
message(sprintf("Coverage summary: %s", res$coverage_summary))
