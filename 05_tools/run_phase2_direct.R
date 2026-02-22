################################################################################
# run_phase2_direct.R
# Runs the Phase 2 (exploratory analysis + summary tables) scripts directly,
# without going through the targets DAG. Useful for a single-stage run or
# when the upstream targets are already satisfied.
################################################################################

setwd("F:/camtrap_ecology_analytics")

source("03_src/01_R/pipeline_runtime.R")
cfg <- load_project_config("01_config/config.yml")

message("=== Running Phase 2: Exploratory Analysis ===")
run_stage("phase2", cfg)
message("=== Phase 2 complete ===")
