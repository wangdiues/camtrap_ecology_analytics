#!/usr/bin/env Rscript
# Extract WorldClim bioclimatic variables (1986-2015) for all camera stations.
# Source: 02_data/01_external/bioclim_1986_2015/ (DRUKREF 03 / Bhutan National Grid, 250 m)
# Output: 02_data/02_interim/station_bioclim.csv (station + 19 bio* columns)
#
# Bio variable key (WorldClim convention):
#   bio1  = Annual Mean Temperature (×10 °C)
#   bio2  = Mean Diurnal Range (×10 °C)
#   bio3  = Isothermality (bio2/bio7 × 100)
#   bio4  = Temperature Seasonality (std-dev × 100)
#   bio5  = Max Temperature Warmest Month (×10 °C)
#   bio6  = Min Temperature Coldest Month (×10 °C)
#   bio7  = Temperature Annual Range (×10 °C)
#   bio8  = Mean Temperature Wettest Quarter (×10 °C)
#   bio9  = Mean Temperature Driest Quarter (×10 °C)
#   bio10 = Mean Temperature Warmest Quarter (×10 °C)
#   bio11 = Mean Temperature Coldest Quarter (×10 °C)
#   bio12 = Annual Precipitation (mm)
#   bio13 = Precipitation Wettest Month (mm)
#   bio14 = Precipitation Driest Month (mm)
#   bio15 = Precipitation Seasonality (CV)
#   bio16 = Precipitation Wettest Quarter (mm)
#   bio17 = Precipitation Driest Quarter (mm)
#   bio18 = Precipitation Warmest Quarter (mm)
#   bio19 = Precipitation Coldest Quarter (mm)
#
# Usage: Rscript 05_tools/00_permanent/24_extract_bioclim_covariates.R

suppressPackageStartupMessages({
  library(terra)
  library(dplyr)
  library(readr)
})

script_args <- commandArgs(trailingOnly = FALSE)
script_file <- sub("^--file=", "", script_args[grep("^--file=", script_args)])
script_dir  <- if (length(script_file) > 0) dirname(normalizePath(script_file, winslash = "/")) else getwd()
setwd(normalizePath(file.path(script_dir, "..", ".."), winslash = "/", mustWork = TRUE))
cat("=== Bioclim Covariate Extraction ===\n")

# ── Paths ──────────────────────────────────────────────────────────────────────
bio_dir   <- "02_data/01_external/bioclim_1986_2015"
data_path <- "02_data/02_interim/camera_trap_data_canonical.csv"
out_path  <- "02_data/02_interim/station_bioclim.csv"

stopifnot(dir.exists(bio_dir), file.exists(data_path))

# ── Load bioclim stack ─────────────────────────────────────────────────────────
bio_files <- sort(list.files(bio_dir, pattern = "\\.tif$", full.names = TRUE))
cat(sprintf("Loading %d bioclim rasters...\n", length(bio_files)))
bio_stack <- rast(bio_files)

# Layer names: strip path → "bio1", "bio2", ...
names(bio_stack) <- tools::file_path_sans_ext(basename(bio_files))
cat(sprintf("  CRS: %s\n", crs(bio_stack, describe = TRUE)$name))
cat(sprintf("  Resolution: %.0f m\n", res(bio_stack)[1]))
cat(sprintf("  Layers: %s\n", paste(names(bio_stack), collapse = ", ")))

# ── Load station coordinates ───────────────────────────────────────────────────
cat("Loading station coordinates...\n")
dat <- read_csv(data_path, show_col_types = FALSE)

stations <- dat %>%
  distinct(station, latitude, longitude) %>%
  filter(!is.na(latitude), !is.na(longitude))

cat(sprintf("  %d unique stations with coordinates\n", nrow(stations)))

# ── Project stations from WGS84 to DRUKREF 03 ─────────────────────────────────
pts_wgs84 <- vect(stations,
                  geom = c("longitude", "latitude"),
                  crs  = "EPSG:4326")
pts_dem <- project(pts_wgs84, crs(bio_stack))

# ── Extract all 19 bioclim values ─────────────────────────────────────────────
cat("Extracting bioclim values...\n")
extracted <- extract(bio_stack, pts_dem)   # col 1 = ID; cols 2..20 = bio values

result <- stations %>%
  bind_cols(extracted[, -1])   # drop the ID column

# Temperature variables are already stored in °C (not ×10) in this dataset;
# precipitation variables are in mm. No unit conversion needed.

# ── Summary ───────────────────────────────────────────────────────────────────
n_valid <- sum(!is.na(result$bio1))
n_na    <- sum( is.na(result$bio1))
cat(sprintf("  Valid: %d / %d stations\n", n_valid, nrow(result)))
cat(sprintf("  bio1  (ann. mean temp)   : %.1f – %.1f °C\n",
            min(result$bio1,  na.rm = TRUE), max(result$bio1,  na.rm = TRUE)))
cat(sprintf("  bio12 (ann. precip)      : %.0f – %.0f mm\n",
            min(result$bio12, na.rm = TRUE), max(result$bio12, na.rm = TRUE)))
cat(sprintf("  bio15 (precip seasonality): %.0f – %.0f (CV)\n",
            min(result$bio15, na.rm = TRUE), max(result$bio15, na.rm = TRUE)))

if (n_na > 0) {
  cat(sprintf("  [WARN] %d stations outside bioclim extent — values = NA\n", n_na))
  print(filter(result, is.na(bio1)) %>% select(station))
}

# ── Write output ───────────────────────────────────────────────────────────────
result_out <- result %>% select(-latitude, -longitude)
write_csv(result_out, out_path)
cat(sprintf("\n[OK] Saved: %s (%d rows × %d cols)\n",
            out_path, nrow(result_out), ncol(result_out)))
