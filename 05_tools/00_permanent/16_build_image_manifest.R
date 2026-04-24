#!/usr/bin/env Rscript
# build_image_manifest.R
# Generates 07_reports/raw_image_manifest.csv listing every station,
# species subdir, and image count in 02_data/04_raw/images/.
#
# USAGE (from repo root):
#   Rscript 05_tools/00_permanent/16_build_image_manifest.R

script_args <- commandArgs(trailingOnly = FALSE)
script_file <- sub("^--file=", "", script_args[grep("^--file=", script_args)])
script_dir  <- if (length(script_file) > 0) dirname(normalizePath(script_file, winslash = "/")) else getwd()
setwd(normalizePath(file.path(script_dir, "..", ".."), winslash = "/", mustWork = TRUE))

images_dir <- "02_data/04_raw/images"
stations   <- list.dirs(images_dir, full.names = TRUE, recursive = FALSE)

rows <- lapply(stations, function(st) {
  st_name  <- basename(st)
  sp_dirs  <- list.dirs(st, full.names = TRUE, recursive = FALSE)
  if (length(sp_dirs) == 0) return(NULL)
  sp_names <- basename(sp_dirs)
  img_counts <- sapply(sp_dirs, function(d) {
    length(list.files(d, pattern = "[.](jpg|jpeg|png)$",
                      recursive = FALSE, ignore.case = TRUE))
  })
  data.frame(
    station        = st_name,
    species_subdir = sp_names,
    image_count    = as.integer(img_counts),
    stringsAsFactors = FALSE
  )
})

manifest <- do.call(rbind, Filter(Negate(is.null), rows))
manifest <- manifest[order(manifest$station, manifest$species_subdir), ]
rownames(manifest) <- NULL

n_stations <- length(unique(manifest$station))
n_spdirs   <- length(unique(manifest$species_subdir))
n_images   <- sum(manifest$image_count)

out_dir <- "07_reports"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
out_path <- file.path(out_dir, "raw_image_manifest.csv")
write.csv(manifest, out_path, row.names = FALSE)

message(sprintf("[manifest] Stations: %d | Unique species dirs: %d | Total images: %d",
                n_stations, n_spdirs, n_images))
message(sprintf("[manifest] Written: %s", out_path))
