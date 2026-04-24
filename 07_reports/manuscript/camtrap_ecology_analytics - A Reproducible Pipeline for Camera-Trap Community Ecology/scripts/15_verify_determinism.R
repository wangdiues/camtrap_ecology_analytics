#!/usr/bin/env Rscript
# verify_determinism.R
# Verifies that two sequential pipeline runs produce identical outputs.
#
# USAGE (from repo root):
#   Rscript 05_tools/00_permanent/15_verify_determinism.R
#
# The script:
#   1. Checksums all 08_results/ files after the current run (or runs the pipeline first).
#   2. Destroys the targets cache.
#   3. Reruns the full pipeline.
#   4. Recomputes checksums and compares.
#   5. Reports PASS/FAIL with details of any mismatches.
#
# Known non-deterministic outputs (timestamp-named files):
#   07_reports/pipeline/session_info_<stage>_<timestamp>.txt — excluded by design.
#   08_results/pipeline/stage_execution_log.csv — timestamps differ; excluded.
#
# NOTE: Full two-pass run requires 2× pipeline runtime and 2× peak RAM.
# On a 16 GB Windows machine this takes approximately 4–6 hours.

set.seed(42)

suppressPackageStartupMessages({
  library(tools)   # md5sum
  library(targets) # tar_destroy, tar_make
})

RESULTS_DIR   <- "08_results"
EXCLUDE_PATTERNS <- c(
  "stage_execution_log\\.csv$",        # timestamps differ
  "session_info_.*\\.txt$",            # timestamp in filename
  "error_log_.*\\.txt$"               # timestamp in filename
)

# -------------------------------------------------------------------------
checksum_results <- function() {
  files <- list.files(RESULTS_DIR, recursive = TRUE, full.names = TRUE)
  files <- files[!sapply(files, function(f) {
    any(sapply(EXCLUDE_PATTERNS, function(p) grepl(p, f)))
  })]
  if (length(files) == 0) return(character(0))
  md5s <- md5sum(files)
  names(md5s) <- sub(paste0("^", RESULTS_DIR, "/"), "", files)
  md5s
}

run_pipeline <- function() {
  message("[determinism] Running pipeline ...")
  source("run_all.R")
}

# -------------------------------------------------------------------------
message("[determinism] Pass 1: checksumming current 08_results/ ...")

run1_files <- list.files(RESULTS_DIR, recursive = TRUE)
if (length(run1_files) == 0) {
  message("[determinism] 08_results/ is empty — running pipeline for Pass 1 ...")
  run_pipeline()
}

checksums1 <- checksum_results()
message(sprintf("[determinism] Pass 1: %d files checksummed.", length(checksums1)))

message("[determinism] Destroying targets cache ...")
tar_destroy(ask = FALSE)

message("[determinism] Pass 2: rerunning pipeline ...")
run_pipeline()

checksums2 <- checksum_results()
message(sprintf("[determinism] Pass 2: %d files checksummed.", length(checksums2)))

# -------------------------------------------------------------------------
message("[determinism] Comparing checksums ...")

all_names <- union(names(checksums1), names(checksums2))
report <- data.frame(
  file      = all_names,
  pass1_md5 = checksums1[all_names],
  pass2_md5 = checksums2[all_names],
  status    = ifelse(
    is.na(checksums1[all_names]), "only_in_pass2",
    ifelse(is.na(checksums2[all_names]), "only_in_pass1",
           ifelse(checksums1[all_names] == checksums2[all_names], "MATCH", "MISMATCH"))
  ),
  stringsAsFactors = FALSE
)

mismatches <- report[report$status %in% c("MISMATCH", "only_in_pass1", "only_in_pass2"), ]
matches    <- sum(report$status == "MATCH")

report_dir <- "07_reports/pipeline"
dir.create(report_dir, recursive = TRUE, showWarnings = FALSE)
report_path <- file.path(report_dir, sprintf("determinism_report_%s.csv", format(Sys.Date(), "%Y-%m-%d")))
write.csv(report, report_path, row.names = FALSE)
message(sprintf("[determinism] Full report written to: %s", report_path))

if (nrow(mismatches) == 0) {
  message(sprintf("[determinism] PASS — all %d output files are identical across both runs.", matches))
  quit(status = 0)
} else {
  message(sprintf("[determinism] FAIL — %d file(s) differ between runs:", nrow(mismatches)))
  for (i in seq_len(nrow(mismatches))) {
    message(sprintf("  [%s] %s", mismatches$status[i], mismatches$file[i]))
  }
  message("See report for details.")
  quit(status = 1)
}
