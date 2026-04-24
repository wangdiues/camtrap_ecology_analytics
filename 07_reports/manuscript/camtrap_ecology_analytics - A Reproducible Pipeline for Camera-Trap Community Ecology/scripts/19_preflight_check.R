#!/usr/bin/env Rscript
# Preflight check: verify environment before pipeline run
# Usage: Rscript 05_tools/00_permanent/19_preflight_check.R

cat("=== Preflight Check ===\n\n")
ok <- TRUE

# 1. R version
rv <- getRversion()
if (rv < "4.4.0") {
  cat(sprintf("[FAIL] R version %s < 4.4.0\n", rv))
  ok <- FALSE
} else {
  cat(sprintf("[OK]   R version %s\n", rv))
}

# 2. Required packages
required_pkgs <- c(
  "targets", "crew", "yaml", "readr", "dplyr", "tidyr", "lubridate",
  "ggplot2", "unmarked", "sf", "terra", "testthat"
)
missing <- required_pkgs[!vapply(required_pkgs, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing) > 0) {
  cat(sprintf("[FAIL] Missing packages: %s\n", paste(missing, collapse = ", ")))
  ok <- FALSE
} else {
  cat(sprintf("[OK]   All %d required packages installed\n", length(required_pkgs)))
}

# 3. Config file
if (!file.exists("01_config/config.yml")) {
  cat("[FAIL] 01_config/config.yml not found\n")
  ok <- FALSE
} else {
  cat("[OK]   01_config/config.yml exists\n")
}

# 4. Logging config
if (!file.exists("01_config/logging.yml")) {
  cat("[FAIL] 01_config/logging.yml not found\n")
  ok <- FALSE
} else {
  cat("[OK]   01_config/logging.yml exists\n")
}

# 5. Raw data
raw_records <- "02_data/04_raw/station_metadata/combined_station_records.csv"
if (!file.exists(raw_records)) {
  cat(sprintf("[FAIL] Raw data not found: %s\n", raw_records))
  ok <- FALSE
} else {
  cat("[OK]   Raw data file exists\n")
}

# 6. Cleaned data
cleaned <- "02_data/02_interim/camera_trap_data_canonical.csv"
if (!file.exists(cleaned)) {
  cat("[WARN] Cleaned data not found (will be created by clean_validate stage)\n")
} else {
  cat("[OK]   Cleaned data file exists\n")
}

# 7. Spatial data
gpkg <- "02_data/01_external/spatial_data.gpkg"
if (!file.exists(gpkg)) {
  cat("[WARN] GeoPackage not found (some spatial analyses may fail)\n")
} else {
  cat("[OK]   Spatial GeoPackage exists\n")
}

# 8. Disk space
tryCatch({
  tmp <- tempfile()
  writeLines("test", tmp)
  file.remove(tmp)
  cat("[OK]   Disk is writable\n")
}, error = function(e) {
  cat("[FAIL] Cannot write to disk\n")
  ok <<- FALSE
})

cat("\n")
if (ok) {
  cat("=== Preflight: ALL CHECKS PASSED ===\n")
} else {
  cat("=== Preflight: SOME CHECKS FAILED ===\n")
  quit(status = 1)
}
