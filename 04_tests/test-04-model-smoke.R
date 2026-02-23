suppressPackageStartupMessages({
  library(testthat)
})

# testthat changes CWD to the test directory; restore to project root for
# this file only, then allow testthat to restore its own CWD on exit.
proj_root <- Sys.getenv("CAMTRAP_PROJ_ROOT", unset = normalizePath(".."))
old_wd <- setwd(proj_root)
on.exit(setwd(old_wd), add = TRUE)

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

test_that("most recent run per stage has no error status", {
  log_path <- "08_results/pipeline/stage_execution_log.csv"
  skip_if_not(file.exists(log_path), "Pipeline has not been run yet (no execution log).")
  log <- read.csv(log_path, stringsAsFactors = FALSE)
  skip_if(nrow(log) == 0, "Execution log is empty.")
  # Parse timestamps; coerce to character first for robustness
  log$finished_at <- as.POSIXct(as.character(log$finished_at), tz = "UTC")
  # Keep only the most recent run per stage
  log <- log[order(log$finished_at, decreasing = TRUE), ]
  most_recent <- log[!duplicated(log$stage), ]
  error_rows  <- most_recent[!is.na(most_recent$status) & most_recent$status == "error", ]
  expect_equal(
    nrow(error_rows), 0,
    info = if (nrow(error_rows) > 0)
      paste("Stages with errors in most recent run:",
            paste(error_rows$stage, collapse = ", "))
    else ""
  )
})

test_that("GeoPackage contains all 8 expected spatial layers", {
  gpkg <- "02_data/01_external/spatial_data.gpkg"
  skip_if_not(file.exists(gpkg), "GeoPackage not yet built — run 07_migrate_to_geopackage.R")
  skip_if_not(requireNamespace("sf", quietly = TRUE), "sf not installed")
  layers <- sf::st_layers(gpkg)$name
  expected <- c("building_footprints", "cadastral_2022", "lulc_2020",
                "major_rivers", "streams", "road_network",
                "study_area", "water_sources")
  missing <- setdiff(expected, layers)
  expect_equal(length(missing), 0,
    info = paste("Missing layers:", paste(missing, collapse = ", ")))
})

test_that("species lookup covers all normalized directory names", {
  lookup_path <- "02_data/02_interim/species_lookup.csv"
  images_dir  <- "02_data/04_raw/images"
  skip_if_not(file.exists(lookup_path), "species_lookup.csv not found")
  skip_if_not(dir.exists(images_dir), "Raw images directory not found")
  lookup <- read.csv(lookup_path, stringsAsFactors = FALSE)
  sp_dirs <- unique(basename(
    list.dirs(images_dir, recursive = TRUE, full.names = FALSE)
  ))
  # Exclude station-level dirs: match the pattern BLOCK_[optional_tag_]NNN_Name
  # e.g. PWS_001_Foo, RMNP_033_Bar, SFD_002_Baz, PWS_TS_001_Gumty
  sp_dirs <- sp_dirs[nzchar(sp_dirs) &
                     !grepl("^[A-Z]+(_[A-Z]+)?_[0-9]+_", sp_dirs)]
  # Compare on normalized forms: lookup may have "Assamese macaque" while
  # renamed dirs have "assamese_macaque" — both normalize to the same string.
  norm_fn     <- function(x) tolower(gsub("[[:space:]._-]+", "_", gsub("_+", "_", x)))
  lookup_norm <- norm_fn(lookup$raw_name)
  sp_norm     <- norm_fn(sp_dirs)
  unmatched   <- sp_dirs[!sp_norm %in% lookup_norm]
  expect_equal(length(unmatched), 0,
    info = paste("Unmatched dirs:", paste(head(unmatched, 10), collapse = ", ")))
})

test_that("raw image manifest exists and is non-empty", {
  manifest_path <- "07_reports/raw_image_manifest.csv"
  skip_if_not(file.exists(manifest_path), "Manifest not built — run 05_tools/00_permanent/16_build_image_manifest.R")
  m <- read.csv(manifest_path, stringsAsFactors = FALSE)
  expect_gt(nrow(m), 0)
  expect_true(all(c("station", "species_subdir", "image_count") %in% names(m)))
})
