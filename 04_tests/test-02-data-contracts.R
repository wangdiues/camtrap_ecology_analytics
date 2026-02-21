suppressPackageStartupMessages({
  library(testthat)
  library(readr)
})

resolve_cleaned_path <- function() {
  cfg_path <- file.path("01_config", "config.yml")
  if (file.exists(cfg_path) && requireNamespace("yaml", quietly = TRUE)) {
    cfg <- yaml::read_yaml(cfg_path)
    p <- cfg$paths$cleaned_data_file
    if (!is.null(p) && nzchar(p) && file.exists(p)) return(p)
  }
  NA_character_
}

test_that("cleaned data file exists in configured or legacy location", {
  p <- resolve_cleaned_path()
  expect_false(is.na(p))
})

test_that("cleaned data has required columns", {
  p <- resolve_cleaned_path()
  skip_if(is.na(p), "No cleaned data file available.")
  dat <- read_csv(p, show_col_types = FALSE)
  required <- c("station", "Species", "DateTimeOriginal", "Date", "Time", "latitude", "longitude")
  expect_true(all(required %in% names(dat)))
})

test_that("key columns are not missing", {
  p <- resolve_cleaned_path()
  skip_if(is.na(p), "No cleaned data file available.")
  dat <- read_csv(p, show_col_types = FALSE)
  expect_equal(sum(is.na(dat$station) | dat$station == ""), 0)
  expect_equal(sum(is.na(dat$Species) | dat$Species == ""), 0)
  expect_equal(sum(is.na(dat$DateTimeOriginal) | dat$DateTimeOriginal == ""), 0)
})
