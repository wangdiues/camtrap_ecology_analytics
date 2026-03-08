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
# Model AIC values are finite
# ---------------------------------------------------------------------------
test_that("model selection AIC values are finite", {
  aic_files <- list.files("08_results/phase3/tables",
                          pattern = "^model_selection_.*\\.csv$",
                          full.names = TRUE)
  skip_if(length(aic_files) == 0, "No model selection CSVs found.")
  non_finite <- character(0)
  for (f in aic_files) {
    dat <- tryCatch(read_csv(f, show_col_types = FALSE), error = function(e) NULL)
    if (is.null(dat) || nrow(dat) == 0) next
    if ("AICc" %in% names(dat)) {
      vals <- dat$AICc[!is.na(dat$AICc)]
      if (any(!is.finite(vals))) {
        non_finite <- c(non_finite, basename(f))
      }
    }
  }
  expect_equal(length(non_finite), 0,
    info = paste("Files with non-finite AIC:", paste(non_finite, collapse = ", ")))
})

# ---------------------------------------------------------------------------
# P-values in [0, 1]
# ---------------------------------------------------------------------------
test_that("goodness-of-fit p-values are in [0, 1]", {
  gof_path <- "08_results/phase3/tables/goodness_of_fit_results.csv"
  skip_if(!file.exists(gof_path), "Goodness-of-fit results not yet generated.")
  dat <- read_csv(gof_path, show_col_types = FALSE)
  skip_if(nrow(dat) == 0, "GOF results CSV is empty.")
  skip_if(!"GOF_pvalue" %in% names(dat), "Column GOF_pvalue not found.")
  vals <- dat$GOF_pvalue[!is.na(dat$GOF_pvalue)]
  skip_if(length(vals) == 0, "No non-NA p-values.")
  expect_true(all(vals >= 0 & vals <= 1),
    info = sprintf("P-values outside [0,1]: %s",
                   paste(vals[vals < 0 | vals > 1], collapse = ", ")))
})

test_that("two-species occupancy p-values are in [0, 1]", {
  coef_path <- "08_results/advanced_models/two_species_occ_tiger_coefs.csv"
  skip_if(!file.exists(coef_path), "Two-species occupancy coefficients not yet generated.")
  dat <- read_csv(coef_path, show_col_types = FALSE)
  skip_if(nrow(dat) == 0, "Tiger coefficients CSV is empty.")
  skip_if(!"p_value" %in% names(dat), "Column p_value not found.")
  vals <- dat$p_value[!is.na(dat$p_value)]
  skip_if(length(vals) == 0, "No non-NA p-values.")
  expect_true(all(vals >= 0 & vals <= 1),
    info = sprintf("P-values outside [0,1]: %s",
                   paste(vals[vals < 0 | vals > 1], collapse = ", ")))
})

# ---------------------------------------------------------------------------
# Moran's I in [-1, 1]
# ---------------------------------------------------------------------------
test_that("Moran's I statistics are finite and p-values valid", {
  moran_path <- "08_results/advanced_models/moran_spatial_autocorrelation.csv"
  skip_if(!file.exists(moran_path), "Moran autocorrelation results not yet generated.")
  dat <- read_csv(moran_path, show_col_types = FALSE)
  skip_if(nrow(dat) == 0, "Moran CSV is empty.")
  skip_if(!"moran_I" %in% names(dat), "Column moran_I not found.")
  vals <- dat$moran_I[!is.na(dat$moran_I)]
  skip_if(length(vals) == 0, "No non-NA Moran's I values.")
  # Moran test statistic can exceed [-1,1]; just check finiteness
  expect_true(all(is.finite(vals)),
    info = "Non-finite Moran's I values found")
  # p-values should be in [0,1]
  if ("p_value" %in% names(dat)) {
    pvals <- dat$p_value[!is.na(dat$p_value)]
    expect_true(all(pvals >= 0 & pvals <= 1),
      info = "Moran p-values outside [0,1]")
  }
})

# ---------------------------------------------------------------------------
# BEWS scores are finite
# ---------------------------------------------------------------------------
test_that("BEWS scores are finite", {
  bews_path <- "08_results/behaviormap/behaviormap_station_metrics.csv"
  skip_if(!file.exists(bews_path), "BEWS station metrics not yet generated.")
  dat <- read_csv(bews_path, show_col_types = FALSE)
  skip_if(nrow(dat) == 0, "BEWS CSV is empty.")
  skip_if(!"BEWS" %in% names(dat), "Column BEWS not found.")
  vals <- dat$BEWS[!is.na(dat$BEWS)]
  skip_if(length(vals) == 0, "No non-NA BEWS values.")
  expect_true(all(is.finite(vals)),
    info = sprintf("Non-finite BEWS values found: %d of %d",
                   sum(!is.finite(vals)), length(vals)))
})

# ---------------------------------------------------------------------------
# Activity overlap coefficients <= 1.0
# ---------------------------------------------------------------------------
test_that("activity overlap coefficients do not exceed 1.0", {
  ov_path <- "08_results/community_ecology/activity_overlap_matrix.csv"
  skip_if(!file.exists(ov_path), "Activity overlap matrix not yet generated.")
  dat <- read_csv(ov_path, show_col_types = FALSE)
  skip_if(nrow(dat) == 0, "Overlap matrix CSV is empty.")
  # First column is row labels; rest are numeric overlap values
  numeric_cols <- dat[, -1, drop = FALSE]
  vals <- unlist(numeric_cols, use.names = FALSE)
  vals <- vals[!is.na(vals)]
  skip_if(length(vals) == 0, "No non-NA overlap values.")
  expect_true(all(vals <= 1.0),
    info = sprintf("Overlap values > 1.0 found: max = %s", max(vals)))
})

# ---------------------------------------------------------------------------
# Moran p-values in [0, 1]
# ---------------------------------------------------------------------------
test_that("Moran autocorrelation p-values are in [0, 1]", {
  moran_path <- "08_results/advanced_models/moran_spatial_autocorrelation.csv"
  skip_if(!file.exists(moran_path), "Moran autocorrelation results not yet generated.")
  dat <- read_csv(moran_path, show_col_types = FALSE)
  skip_if(nrow(dat) == 0, "Moran CSV is empty.")
  skip_if(!"p_value" %in% names(dat), "Column p_value not found.")
  vals <- dat$p_value[!is.na(dat$p_value)]
  skip_if(length(vals) == 0, "No non-NA Moran p-values.")
  expect_true(all(vals >= 0 & vals <= 1),
    info = sprintf("Moran p-values outside [0,1]: %s",
                   paste(round(vals[vals < 0 | vals > 1], 4), collapse = ", ")))
})
