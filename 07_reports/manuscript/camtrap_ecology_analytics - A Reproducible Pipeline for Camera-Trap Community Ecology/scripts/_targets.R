library(targets)
library(crew)

tar_option_set(
  packages    = c("yaml", "readr", "dplyr", "lubridate", "stringr"),
  format      = "rds",
  controller  = crew_controller_local(workers = 1)
)

source("03_src/01_R/stage_registry.R")
source("03_src/01_R/pipeline_runtime.R")
source("03_src/01_R/02_merge_metadata.R")
source("03_src/01_R/03_clean_validate.R")
source("03_src/01_R/04_covariates.R")

# Special-cased stages have their own runner functions.
# All other stages dispatch generically through run_stage().
special_runners <- c("build_records", "clean_validate", "covariates")

# Explicit dependency graph: each stage lists the target names it depends on.
# Stages that can run in parallel share the same upstream target(s).
stage_deps <- list(
  build_records = character(0),
  clean_validate = "stage_build_records",
  covariates = "stage_clean_validate",
  phase2 = "stage_clean_validate",
  phase3 = "stage_clean_validate",
  phase4 = "stage_phase3",
  phase5 = c("stage_phase4", "stage_covariates"),
  behaviormap = "stage_clean_validate",
  tiger_prey = "stage_clean_validate",
  tiger_human = "stage_clean_validate",
  bayesian = "stage_phase3",
  extensions = "stage_phase5",
  operational = c(
    "stage_extensions", "stage_bayesian",
    "stage_behaviormap", "stage_tiger_prey", "stage_tiger_human"
  ),
  community_ecology = "stage_clean_validate",
  spatial_disturbance = "stage_clean_validate",
  temporal_behaviour = "stage_clean_validate",
  community_structure = "stage_clean_validate",
  synthesis = c(
    "stage_spatial_disturbance", "stage_temporal_behaviour",
    "stage_community_structure", "stage_community_ecology",
    "stage_extensions", "stage_bayesian", "stage_behaviormap"
  ),
  advanced_models = c(
    "stage_synthesis", "stage_phase3", "stage_community_ecology"
  ),
  mark_recapture = c(
    "stage_clean_validate"
  )
)

make_stage_target <- function(stage_name, upstream_targets = character(0)) {
  target_name <- ct_stage_to_target(stage_name)

  if (stage_name %in% special_runners) {
    runner_name <- sprintf("run_stage_%s", stage_name)
    runner_call <- as.call(list(as.name(runner_name), as.name("cfg")))
  } else {
    runner_call <- as.call(list(as.name("run_stage"), stage_name, as.name("cfg")))
  }

  command <- if (length(upstream_targets) == 0) {
    runner_call
  } else {
    upstream_refs <- lapply(upstream_targets, as.name)
    as.call(c(list(as.name("{")), upstream_refs, list(runner_call)))
  }

  tar_target_raw(name = target_name, command = command)
}

stage_targets <- lapply(names(stage_deps), function(stage_name) {
  make_stage_target(stage_name, upstream_targets = stage_deps[[stage_name]])
})

c(
  list(tar_target(cfg, load_project_config("01_config/config.yml"))),
  stage_targets
)
