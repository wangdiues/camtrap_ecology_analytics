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
