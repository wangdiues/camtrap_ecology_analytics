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
  expect_equal(sum(is.na(dat$DateTimeOriginal) | as.character(dat$DateTimeOriginal) == ""), 0)
})

test_that("station coordinates fall within Bhutan bounding box", {
  p <- resolve_cleaned_path()
  skip_if(is.na(p), "No cleaned data file available.")
  dat <- read_csv(p, show_col_types = FALSE)
  skip_if(!all(c("latitude", "longitude") %in% names(dat)), "lat/lon columns absent.")
  lats <- dat$latitude[!is.na(dat$latitude)]
  lons <- dat$longitude[!is.na(dat$longitude)]
  skip_if(length(lats) == 0, "No non-NA latitude values.")
  # Bhutan bounding box with generous buffer: lat 25-29, lon 88-93
  expect_true(all(lats >= 25 & lats <= 29),
    info = sprintf("Latitude(s) outside [25, 29]: %s",
                   paste(unique(round(lats[lats < 25 | lats > 29], 4)), collapse = ", ")))
  expect_true(all(lons >= 88 & lons <= 93),
    info = sprintf("Longitude(s) outside [88, 93]: %s",
                   paste(unique(round(lons[lons < 88 | lons > 93], 4)), collapse = ", ")))
})

test_that("station coordinates show spatial spread across study area", {
  p <- resolve_cleaned_path()
  skip_if(is.na(p), "No cleaned data file available.")
  dat <- read_csv(p, show_col_types = FALSE)
  skip_if(!all(c("latitude", "longitude") %in% names(dat)), "lat/lon columns absent.")
  # Deduplicate to station level
  stations <- unique(dat[, c("station", "latitude", "longitude")])
  stations <- stations[!is.na(stations$latitude) & !is.na(stations$longitude), ]
  skip_if(nrow(stations) < 2, "Fewer than 2 stations with coordinates.")
  # SD of lat > 0.001 deg confirms stations are spread across the study area
  expect_gt(sd(stations$latitude),  0.001)
  expect_gt(sd(stations$longitude), 0.001)
})

test_that("coordinates have at least 4 decimal places of precision", {
  p <- resolve_cleaned_path()
  skip_if(is.na(p), "No cleaned data file available.")
  dat <- read_csv(p, show_col_types = FALSE)
  skip_if(!all(c("latitude", "longitude") %in% names(dat)), "lat/lon columns absent.")
  stations <- unique(dat[, c("station", "latitude", "longitude")])
  stations <- stations[!is.na(stations$latitude) & !is.na(stations$longitude), ]
  skip_if(nrow(stations) == 0, "No stations with coordinates.")
  # Count decimal places by converting to character and measuring digits after "."
  decimal_places <- function(x) {
    s <- format(x, scientific = FALSE, trim = TRUE)
    ifelse(grepl("\\.", s),
           nchar(sub("^[^.]*\\.", "", s)),
           0L)
  }
  lat_dp <- decimal_places(stations$latitude)
  lon_dp <- decimal_places(stations$longitude)
  expect_true(all(lat_dp >= 4),
    info = sprintf("Latitude precision < 4 dp at %d station(s); min dp = %d",
                   sum(lat_dp < 4), min(lat_dp)))
  expect_true(all(lon_dp >= 4),
    info = sprintf("Longitude precision < 4 dp at %d station(s); min dp = %d",
                   sum(lon_dp < 4), min(lon_dp)))
})
