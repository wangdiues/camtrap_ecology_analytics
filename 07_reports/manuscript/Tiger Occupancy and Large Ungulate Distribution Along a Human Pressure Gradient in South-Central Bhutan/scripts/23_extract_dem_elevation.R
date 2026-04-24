#!/usr/bin/env Rscript
# Extract DEM elevation for all camera trap stations.
# DEM: 02_data/01_external/dem/dem_bhutan.tif (DRUKREF 03 / Bhutan National Grid, 12.5 m)
# Output: 02_data/02_interim/station_elevation.csv (station, elevation_m)
#
# Usage: Rscript 05_tools/00_permanent/23_extract_dem_elevation.R

suppressPackageStartupMessages({
  library(terra)
  library(dplyr)
  library(readr)
})

script_args <- commandArgs(trailingOnly = FALSE)
script_file <- sub("^--file=", "", script_args[grep("^--file=", script_args)])
script_dir  <- if (length(script_file) > 0) dirname(normalizePath(script_file, winslash = "/")) else getwd()
setwd(normalizePath(file.path(script_dir, "..", ".."), winslash = "/", mustWork = TRUE))
cat("=== DEM Elevation Extraction ===\n")

# ── Paths ──────────────────────────────────────────────────────────────────────
dem_path  <- "02_data/01_external/dem/dem_bhutan.tif"
data_path <- "02_data/02_interim/camera_trap_data_canonical.csv"
out_path  <- "02_data/02_interim/station_elevation.csv"

stopifnot(file.exists(dem_path),  file.exists(data_path))

# ── Load DEM ───────────────────────────────────────────────────────────────────
cat("Loading DEM...\n")
dem <- rast(dem_path)
cat(sprintf("  Resolution: %.1f m | CRS: %s\n",
            res(dem)[1], crs(dem, describe = TRUE)$name))
cat(sprintf("  Elevation range: %.0f – %.0f m\n", minmax(dem)[1], minmax(dem)[2]))

# ── Load station coordinates ───────────────────────────────────────────────────
cat("Loading station coordinates...\n")
dat <- read_csv(data_path, show_col_types = FALSE)

stations <- dat %>%
  distinct(station, latitude, longitude) %>%
  filter(!is.na(latitude), !is.na(longitude))

cat(sprintf("  %d unique stations with coordinates\n", nrow(stations)))

# ── Build SpatVector in WGS84, reproject to DEM CRS ───────────────────────────
pts_wgs84 <- vect(stations,
                  geom   = c("longitude", "latitude"),
                  crs    = "EPSG:4326")

pts_dem <- project(pts_wgs84, crs(dem))

# ── Extract elevation ──────────────────────────────────────────────────────────
cat("Extracting elevation values...\n")
elev_vals <- extract(dem, pts_dem)[, 2]  # column 1 = ID, column 2 = value

result <- stations %>%
  mutate(elevation_m = round(elev_vals, 1)) %>%
  select(station, elevation_m)

# Summary
n_valid  <- sum(!is.na(result$elevation_m))
n_na     <- sum(is.na(result$elevation_m))
cat(sprintf("  Valid: %d / %d stations\n", n_valid, nrow(result)))
cat(sprintf("  Elevation range: %.0f – %.0f m\n",
            min(result$elevation_m, na.rm = TRUE),
            max(result$elevation_m, na.rm = TRUE)))
cat(sprintf("  Mean elevation: %.0f m\n", mean(result$elevation_m, na.rm = TRUE)))

if (n_na > 0) {
  cat(sprintf("  [WARN] %d stations fell outside DEM extent — elevation_m = NA\n", n_na))
  print(filter(result, is.na(elevation_m)))
}

# ── Write output ───────────────────────────────────────────────────────────────
write_csv(result, out_path)
cat(sprintf("\n[OK] Saved: %s (%d rows)\n", out_path, nrow(result)))
