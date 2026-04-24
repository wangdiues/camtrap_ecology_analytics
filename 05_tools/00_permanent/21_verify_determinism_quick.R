#!/usr/bin/env Rscript
# Quick determinism check: single stage only (faster than full 15_verify_determinism.R)
# Usage: Rscript 05_tools/00_permanent/21_verify_determinism_quick.R [stage]
# Default stage: phase2

args <- commandArgs(trailingOnly = TRUE)
stage <- if (length(args) >= 1) args[1] else "phase2"

cat(sprintf("=== Quick Determinism Check: stage '%s' ===\n\n", stage))

script_args <- commandArgs(trailingOnly = FALSE)
script_file <- sub("^--file=", "", script_args[grep("^--file=", script_args)])
script_dir  <- if (length(script_file) > 0) dirname(normalizePath(script_file, winslash = "/")) else getwd()
setwd(normalizePath(file.path(script_dir, "..", ".."), winslash = "/", mustWork = TRUE))
source("03_src/01_R/pipeline_runtime.R")

run_and_hash <- function(run_id) {
  cat(sprintf("--- Run %d ---\n", run_id))
  targets::tar_destroy(ask = FALSE)
  cfg <- load_project_config()
  tryCatch(
    run_stage(stage, cfg),
    error = function(e) {
      cat(sprintf("[ERROR] Stage '%s' failed in run %d: %s\n", stage, run_id, e$message))
      return(NULL)
    }
  )
  # Hash all outputs in the stage directory
  stage_dir <- file.path("08_results", stage)
  if (!dir.exists(stage_dir)) {
    cat(sprintf("[WARN] Output dir '%s' does not exist\n", stage_dir))
    return(character(0))
  }
  files <- list.files(stage_dir, recursive = TRUE, full.names = TRUE)
  if (length(files) == 0) return(character(0))
  hashes <- tools::md5sum(files)
  names(hashes) <- gsub(paste0("^", stage_dir, "/"), "", names(hashes))
  sort(hashes)
}

h1 <- run_and_hash(1)
h2 <- run_and_hash(2)

if (length(h1) == 0 || length(h2) == 0) {
  cat("\n[FAIL] Could not complete both runs\n")
  quit(status = 1)
}

if (identical(h1, h2)) {
  cat(sprintf("\n[OK] Stage '%s' is deterministic (%d files matched)\n", stage, length(h1)))
} else {
  mismatches <- names(h1)[h1 != h2[names(h1)]]
  cat(sprintf("\n[FAIL] %d file(s) differ between runs:\n", length(mismatches)))
  for (f in mismatches) cat(sprintf("  %s\n", f))
  quit(status = 1)
}
