ct_stage_map <- function() {
  c(
    clean_validate = "stage_clean_validate",
    covariates = "stage_covariates",
    phase2 = "stage_phase2",
    phase3 = "stage_phase3",
    phase4 = "stage_phase4",
    phase5 = "stage_phase5",
    behaviormap = "stage_behaviormap",
    tiger_prey = "stage_tiger_prey",
    tiger_human = "stage_tiger_human",
    extensions = "stage_extensions",
    bayesian = "stage_bayesian",
    operational = "stage_operational",
    community_ecology = "stage_community_ecology",
    spatial_disturbance = "stage_spatial_disturbance",
    temporal_behaviour = "stage_temporal_behaviour",
    community_structure = "stage_community_structure",
    synthesis = "stage_synthesis",
    advanced_models = "stage_advanced_models",
    mark_recapture  = "stage_mark_recapture"
  )
}

ct_stage_sequence <- function(include_build_records = TRUE) {
  user_stages <- names(ct_stage_map())
  if (isTRUE(include_build_records)) {
    c("build_records", user_stages)
  } else {
    user_stages
  }
}

ct_stage_to_target <- function(stage_name) {
  if (identical(stage_name, "build_records")) {
    return("stage_build_records")
  }
  unname(ct_stage_map()[[stage_name]])
}

ct_validate_stage_name <- function(stage_name) {
  stage_map <- ct_stage_map()
  if (!stage_name %in% names(stage_map)) {
    stop(
      sprintf(
        "Unknown stage '%s'. Valid: %s",
        stage_name,
        paste(names(stage_map), collapse = ", ")
      ),
      call. = FALSE
    )
  }
  invisible(TRUE)
}
