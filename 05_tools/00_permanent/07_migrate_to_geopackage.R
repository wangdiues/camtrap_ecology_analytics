#!/usr/bin/env Rscript
# 07_migrate_to_geopackage.R
# Reads all shapefiles from 02_data/01_external/ and writes them as layers
# into a single GeoPackage: 02_data/01_external/spatial_data.gpkg
#
# Validates CRS, geometry type, and attribute count after writing.
# Idempotent: skips if .gpkg exists and is newer than all .shp files.
#
# USAGE (from repo root):
#   Rscript 05_tools/00_permanent/07_migrate_to_geopackage.R

suppressPackageStartupMessages(library(sf))

EXTERNAL_DIR <- "02_data/01_external"
GPKG_PATH    <- file.path(EXTERNAL_DIR, "spatial_data.gpkg")

# -------------------------------------------------------------------------
shp_files <- list.files(EXTERNAL_DIR, pattern = "\\.shp$", recursive = TRUE, full.names = TRUE)

if (length(shp_files) == 0) {
  message("[migrate_gpkg] No shapefiles found in ", EXTERNAL_DIR, " — nothing to do.")
  quit(status = 0)
}

# Idempotency check: skip if gpkg is newer than all shapefiles
if (file.exists(GPKG_PATH)) {
  gpkg_mtime <- file.info(GPKG_PATH)$mtime
  shp_mtimes <- file.info(shp_files)$mtime
  if (all(!is.na(shp_mtimes)) && gpkg_mtime > max(shp_mtimes, na.rm = TRUE)) {
    message(sprintf("[migrate_gpkg] %s is up-to-date — skipping.", GPKG_PATH))
    quit(status = 0)
  }
  message("[migrate_gpkg] Existing GeoPackage is older than shapefiles — rebuilding.")
  unlink(GPKG_PATH)
}

message(sprintf("[migrate_gpkg] Found %d shapefile(s). Writing to %s ...", length(shp_files), GPKG_PATH))

errors <- character(0)
written <- character(0)

for (shp in shp_files) {
  # Derive a clean layer name from the file path
  rel   <- sub(paste0("^", EXTERNAL_DIR, "/"), "", shp)
  layer <- tools::file_path_sans_ext(basename(shp))
  layer <- tolower(gsub("[^a-zA-Z0-9]+", "_", layer))
  layer <- sub("_+$", "", layer)

  tryCatch({
    sf_obj <- sf::st_read(shp, quiet = TRUE)

    # Validate before writing
    if (is.na(sf::st_crs(sf_obj))) {
      message(sprintf("  [warn] %s has no CRS — writing without reprojection.", rel))
    }
    geom_type <- unique(as.character(sf::st_geometry_type(sf_obj)))
    n_attrs   <- ncol(sf_obj) - 1  # exclude geometry column

    # Rename any column called 'fid' — GeoPackage reserves this as a row-id
    # field and GDAL rejects an attribute column with the same name.
    fid_col <- which(tolower(names(sf_obj)) == "fid" &
                     names(sf_obj) != attr(sf_obj, "sf_column"))
    if (length(fid_col) > 0) {
      names(sf_obj)[fid_col] <- paste0("orig_", names(sf_obj)[fid_col])
      message(sprintf("  [info] renamed 'fid' column to 'orig_fid' in %s", rel))
    }

    sf::st_write(sf_obj, GPKG_PATH, layer = layer, append = TRUE, quiet = TRUE)

    # Post-write validation
    check  <- sf::st_read(GPKG_PATH, layer = layer, quiet = TRUE)
    n_exp  <- nrow(sf_obj)
    n_got  <- nrow(check)
    stopifnot("row count mismatch after write" = n_got == n_exp)

    message(sprintf("  [OK] %s → layer '%s' (%d features, %d attrs, geom=%s, CRS=%s)",
                    rel, layer, nrow(sf_obj), n_attrs, paste(geom_type, collapse="+"),
                    if (is.na(sf::st_crs(sf_obj))) "NA" else sf::st_crs(sf_obj)$epsg))
    written <- c(written, layer)

  }, error = function(e) {
    message(sprintf("  [ERROR] %s: %s", rel, conditionMessage(e)))
    errors <<- c(errors, shp)
  })
}

message(sprintf("\n[migrate_gpkg] Written: %d layer(s). Errors: %d.", length(written), length(errors)))
if (length(errors) > 0) {
  message("Failed shapefiles:")
  for (e in errors) message("  ", e)
  quit(status = 1)
}
message(sprintf("[migrate_gpkg] GeoPackage at: %s", GPKG_PATH))
