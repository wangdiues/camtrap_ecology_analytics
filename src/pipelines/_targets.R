library(targets)

tar_option_set(
  packages = c("yaml"),
  format = "rds"
)

source("src/R/stage_registry.R")
source("src/R/pipeline_runtime.R")
source("src/R/02_merge_metadata.R")
source("src/R/03_clean_validate.R")

# Special-cased stages have their own runner functions (build_records, clean_validate).
# All other stages dispatch generically through run_stage().
special_runners <- c("build_records", "clean_validate")

make_stage_target <- function(stage_name, upstream_target = NULL) {
  target_name <- ct_stage_to_target(stage_name)

  if (stage_name %in% special_runners) {
    runner_name <- sprintf("run_stage_%s", stage_name)
    runner_call <- as.call(list(as.name(runner_name), as.name("cfg")))
  } else {
    runner_call <- as.call(list(as.name("run_stage"), stage_name, as.name("cfg")))
  }

  command <- if (is.null(upstream_target)) {
    runner_call
  } else {
    bquote({
      .(as.name(upstream_target))
      .(runner_call)
    })
  }

  tar_target_raw(name = target_name, command = command)
}

stage_sequence <- ct_stage_sequence(include_build_records = TRUE)
stage_targets <- vector(mode = "list", length = length(stage_sequence))
upstream <- NULL

for (i in seq_along(stage_sequence)) {
  stage_name <- stage_sequence[[i]]
  stage_targets[[i]] <- make_stage_target(stage_name, upstream_target = upstream)
  upstream <- ct_stage_to_target(stage_name)
}

c(
  list(tar_target(cfg, load_project_config("config/config.yml"))),
  stage_targets
)
