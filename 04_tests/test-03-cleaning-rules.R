suppressPackageStartupMessages({
  library(testthat)
  library(readr)
})

# testthat changes CWD to the test directory; restore to project root for
# this file only, then allow testthat to restore its own CWD on exit.
proj_root <- Sys.getenv("CAMTRAP_PROJ_ROOT", unset = normalizePath(".."))
old_wd <- setwd(proj_root)
on.exit(setwd(old_wd), add = TRUE)

resolve_cleaned_path <- function() {
  cfg_path <- file.path("01_config", "config.yml")
  if (file.exists(cfg_path) && requireNamespace("yaml", quietly = TRUE)) {
    cfg <- yaml::read_yaml(cfg_path)
    p <- cfg$paths$cleaned_data_file
    if (!is.null(p) && nzchar(p) && file.exists(p)) return(p)
  }
  if (file.exists("camera_trap_data_cleaned.csv")) return("camera_trap_data_cleaned.csv")
  NA_character_
}

test_that("coordinates are in valid ranges", {
  p <- resolve_cleaned_path()
  skip_if(is.na(p), "No cleaned data file available.")
  dat <- read_csv(p, show_col_types = FALSE)
  lat <- as.numeric(dat$latitude)
  lon <- as.numeric(dat$longitude)
  expect_true(all(!is.na(lat)))
  expect_true(all(!is.na(lon)))
  expect_true(all(lat >= -90 & lat <= 90))
  expect_true(all(lon >= -180 & lon <= 180))
})

test_that("date-time values are parseable for majority of rows", {
  p <- resolve_cleaned_path()
  skip_if(is.na(p), "No cleaned data file available.")
  dat <- read_csv(p, show_col_types = FALSE)
  parsed <- suppressWarnings(as.POSIXct(dat$DateTimeOriginal, tz = "UTC"))
  parse_rate <- mean(!is.na(parsed))
  expect_gte(parse_rate, 0.95)
})
