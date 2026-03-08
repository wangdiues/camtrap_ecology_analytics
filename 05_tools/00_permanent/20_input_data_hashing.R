#!/usr/bin/env Rscript
# Input data hashing: generate MD5 checksums for all pipeline input files
# Usage: Rscript 05_tools/00_permanent/20_input_data_hashing.R
# Writes: 08_results/pipeline/input_data_hashes.csv

cat("=== Input Data Hashing ===\n")

input_files <- c(
  "02_data/04_raw/station_metadata/combined_station_records.csv",
  "02_data/02_interim/camera_trap_data_canonical.csv",
  "02_data/02_interim/species_lookup.csv",
  "02_data/01_external/spatial_data.gpkg",
  "01_config/config.yml",
  "01_config/logging.yml"
)

existing <- input_files[file.exists(input_files)]

if (length(existing) == 0) {
  cat("[WARN] No input files found to hash\n")
  quit(status = 0)
}

hashes <- tools::md5sum(existing)

out_dir <- "08_results/pipeline"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

result <- data.frame(
  file = names(hashes),
  md5 = as.character(hashes),
  timestamp = format(Sys.time(), tz = "UTC", usetz = TRUE),
  stringsAsFactors = FALSE
)

out_path <- file.path(out_dir, "input_data_hashes.csv")
write.csv(result, out_path, row.names = FALSE)
cat(sprintf("[OK] %d files hashed -> %s\n", nrow(result), out_path))
