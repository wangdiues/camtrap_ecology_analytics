suppressPackageStartupMessages({
  library(testthat)
})

test_that("targets pipeline file exists", {
  expect_true(file.exists("03_src/03_pipelines/_targets.R"))
})

test_that("configured stage scripts exist", {
  skip_if_not(file.exists("01_config/config.yml"), "No config file available.")
  skip_if_not(requireNamespace("yaml", quietly = TRUE), "yaml package not installed.")
  cfg <- yaml::read_yaml("01_config/config.yml")
  expect_true(!is.null(cfg$stages))

  missing <- character(0)
  for (stage_name in names(cfg$stages)) {
    scripts <- cfg$stages[[stage_name]]$scripts
    for (s in scripts) {
      p <- file.path(cfg$paths$scripts_dir, s)
      if (!file.exists(p)) {
        missing <- c(missing, p)
      }
    }
  }
  expect_equal(length(missing), 0, info = paste(missing, collapse = ", "))
})

test_that("clean_validate output directory exists and is non-empty", {
  cv_dir <- "08_results/clean_validate"
  skip_if_not(dir.exists(cv_dir), "clean_validate has not been run yet.")
  files <- list.files(cv_dir, recursive = TRUE)
  expect_gt(length(files), 0,
    label = sprintf("08_results/clean_validate/ has %d file(s)", length(files)))
})

test_that("stage execution log exists", {
  log_path <- "08_results/pipeline/stage_execution_log.csv"
  skip_if_not(file.exists(log_path), "Pipeline has not been run yet (no execution log).")
  expect_true(file.exists(log_path))
})

test_that("stage execution log contains no error-status rows", {
  log_path <- "08_results/pipeline/stage_execution_log.csv"
  skip_if_not(file.exists(log_path), "Pipeline has not been run yet (no execution log).")
  skip_if_not(requireNamespace("utils", quietly = TRUE))
  log <- read.csv(log_path, stringsAsFactors = FALSE)
  error_rows <- log[!is.na(log$status) & log$status == "error", ]
  expect_equal(
    nrow(error_rows), 0,
    info = if (nrow(error_rows) > 0)
      paste("Stages with errors:", paste(error_rows$stage, collapse = ", "))
    else ""
  )
})
