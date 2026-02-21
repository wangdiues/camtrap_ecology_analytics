suppressPackageStartupMessages({
  library(testthat)
})

source("03_src/01_R/stage_registry.R")

test_that("stage registry target names are unique", {
  targets <- unname(ct_stage_map())
  expect_equal(length(targets), length(unique(targets)))
})

test_that("run entrypoints share the same stage names", {
  run_all_txt <- readLines("run_all.R", warn = FALSE)
  run_stage_txt <- readLines("run_stage.R", warn = FALSE)

  expect_true(any(grepl("ct_stage_map\\(", run_all_txt)))
  expect_true(any(grepl("ct_stage_to_target\\(", run_all_txt)))
  expect_true(any(grepl("ct_stage_to_target\\(", run_stage_txt)))
})

test_that("targets graph includes cfg and all stage targets", {
  skip_if_not_installed("targets")
  library(targets)
  pipeline <- tar_manifest(script = "03_src/03_pipelines/_targets.R")
  target_names <- pipeline$name
  expected <- c("cfg", "stage_build_records", unname(ct_stage_map()))
  expect_true(all(expected %in% target_names))
})
