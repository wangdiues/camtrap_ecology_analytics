#!/usr/bin/env Rscript
# Pipeline benchmark: runs full pipeline and reports per-stage timings
# Usage: Rscript 05_tools/00_permanent/22_benchmark_pipeline.R

cat("=== Pipeline Benchmark ===\n")
cat(sprintf("Started: %s\n\n", format(Sys.time(), tz = "UTC", usetz = TRUE)))

script_args <- commandArgs(trailingOnly = FALSE)
script_file <- sub("^--file=", "", script_args[grep("^--file=", script_args)])
script_dir  <- if (length(script_file) > 0) dirname(normalizePath(script_file, winslash = "/")) else getwd()
setwd(normalizePath(file.path(script_dir, "..", ".."), winslash = "/", mustWork = TRUE))

total_start <- Sys.time()

# Run full pipeline
tryCatch(
  source("run_all.R"),
  error = function(e) {
    cat(sprintf("[ERROR] Pipeline failed: %s\n", e$message))
  }
)

total_end <- Sys.time()
total_dur <- as.numeric(difftime(total_end, total_start, units = "secs"))

cat(sprintf("\n=== Total runtime: %.1f seconds (%.1f minutes) ===\n", total_dur, total_dur / 60))

# Read execution log for per-stage breakdown
log_path <- "08_results/pipeline/stage_execution_log.csv"
if (file.exists(log_path)) {
  log_df <- read.csv(log_path, stringsAsFactors = FALSE)
  # Show most recent run per stage
  latest <- do.call(rbind, lapply(split(log_df, log_df$stage), function(x) x[nrow(x), ]))
  latest <- latest[order(latest$started_at), ]
  cat("\nPer-stage timings (most recent run):\n")
  for (i in seq_len(nrow(latest))) {
    r <- latest[i, ]
    flag <- if (r$duration_sec > 300) " [SLOW]" else ""
    cat(sprintf("  %-25s %6.1fs  %s%s\n", r$stage, r$duration_sec, r$status, flag))
  }
}
