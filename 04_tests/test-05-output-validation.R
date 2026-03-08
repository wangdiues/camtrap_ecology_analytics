suppressPackageStartupMessages({
  library(testthat)
  library(readr)
})

# testthat changes CWD to the test directory; restore to project root for
# this file only, then allow testthat to restore its own CWD on exit.
proj_root <- Sys.getenv("CAMTRAP_PROJ_ROOT", unset = normalizePath(".."))
old_wd <- setwd(proj_root)
on.exit(setwd(old_wd), add = TRUE)

# ---------------------------------------------------------------------------
# Occupancy estimates in [0, 1]
# ---------------------------------------------------------------------------
test_that("occupancy estimates are in [0, 1]", {
  occ_path <- "08_results/phase3/tables/occupancy_model_results.csv"
  skip_if(!file.exists(occ_path), "Occupancy results not yet generated.")
  dat <- read_csv(occ_path, show_col_types = FALSE)
  skip_if(nrow(dat) == 0, "Occupancy results CSV is empty.")
  skip_if(!"Occupancy_Probability" %in% names(dat), "Column Occupancy_Probability not found.")
  vals <- dat$Occupancy_Probability[!is.na(dat$Occupancy_Probability)]
  skip_if(length(vals) == 0, "No non-NA occupancy values.")
  expect_true(all(vals >= 0 & vals <= 1),
    info = sprintf("Occupancy values outside [0,1]: %s",
                   paste(vals[vals < 0 | vals > 1], collapse = ", ")))
})

# ---------------------------------------------------------------------------
# Detection probabilities in [0, 1]
# ---------------------------------------------------------------------------
test_that("detection probabilities are in [0, 1]", {
  occ_path <- "08_results/phase3/tables/occupancy_model_results.csv"
  skip_if(!file.exists(occ_path), "Occupancy results not yet generated.")
  dat <- read_csv(occ_path, show_col_types = FALSE)
  skip_if(nrow(dat) == 0, "Occupancy results CSV is empty.")
  skip_if(!"Detection_Probability" %in% names(dat), "Column Detection_Probability not found.")
  vals <- dat$Detection_Probability[!is.na(dat$Detection_Probability)]
  skip_if(length(vals) == 0, "No non-NA detection probability values.")
  expect_true(all(vals >= 0 & vals <= 1),
    info = sprintf("Detection values outside [0,1]: %s",
                   paste(vals[vals < 0 | vals > 1], collapse = ", ")))
})

# ---------------------------------------------------------------------------
# RAI values are non-negative
# ---------------------------------------------------------------------------
test_that("RAI values are non-negative", {
  rai_path <- "08_results/community_ecology/rai_matrix.csv"
  skip_if(!file.exists(rai_path), "RAI matrix not yet generated.")
  dat <- read_csv(rai_path, show_col_types = FALSE)
  skip_if(nrow(dat) == 0, "RAI matrix CSV is empty.")
  # First column is station identifier; remaining columns are species RAI values
  numeric_cols <- dat[, -1, drop = FALSE]
  vals <- unlist(numeric_cols, use.names = FALSE)
  vals <- vals[!is.na(vals)]
  skip_if(length(vals) == 0, "No non-NA RAI values.")
  expect_true(all(vals >= 0),
    info = sprintf("Negative RAI values found: min = %s", min(vals)))
})

# ---------------------------------------------------------------------------
# Overlap coefficients in [0, 1]
# ---------------------------------------------------------------------------
test_that("temporal overlap coefficients are in [0, 1]", {
  ov_path <- "08_results/phase3/tables/temporal_overlap_matrix.csv"
  skip_if(!file.exists(ov_path), "Temporal overlap matrix not yet generated.")
  dat <- read_csv(ov_path, show_col_types = FALSE)
  skip_if(nrow(dat) == 0, "Overlap matrix CSV is empty.")
  # First column is row names; remaining are numeric overlap coefficients
  numeric_cols <- dat[, -1, drop = FALSE]
  vals <- unlist(numeric_cols, use.names = FALSE)
  vals <- vals[!is.na(vals)]
  skip_if(length(vals) == 0, "No non-NA overlap values.")
  expect_true(all(vals >= 0 & vals <= 1),
    info = sprintf("Overlap values outside [0,1]: min=%s, max=%s",
                   min(vals), max(vals)))
})

# ---------------------------------------------------------------------------
# Key output CSVs are non-empty (> 0 rows)
# ---------------------------------------------------------------------------
test_that("key output CSVs have at least one data row", {
  key_csvs <- c(
    "08_results/phase3/tables/occupancy_model_results.csv",
    "08_results/community_ecology/rai_matrix.csv",
    "08_results/behaviormap/behaviormap_station_metrics.csv",
    "08_results/phase3/tables/species_activity_classification.csv",
    "08_results/phase3/tables/goodness_of_fit_results.csv"
  )
  existing <- key_csvs[file.exists(key_csvs)]
  skip_if(length(existing) == 0, "No key output CSVs found (pipeline not yet run).")
  empty_files <- character(0)
  for (f in existing) {
    dat <- tryCatch(read_csv(f, show_col_types = FALSE), error = function(e) NULL)
    if (is.null(dat) || nrow(dat) == 0) {
      empty_files <- c(empty_files, f)
    }
  }
  expect_equal(length(empty_files), 0,
    info = paste("Empty CSVs:", paste(empty_files, collapse = ", ")))
})
