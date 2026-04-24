################################################################################
# occupancy_readiness.R
# Assess which species have sufficient data for single-species occupancy models.
# Uses the camtrapR detection history RDS + canonical species lookup.
################################################################################

library(dplyr)

script_args <- commandArgs(trailingOnly = FALSE)
script_file <- sub("^--file=", "", script_args[grep("^--file=", script_args)])
script_dir  <- if (length(script_file) > 0) dirname(normalizePath(script_file, winslash = "/")) else getwd()
project_dir <- normalizePath(file.path(script_dir, "..", ".."), winslash = "/", mustWork = TRUE)
rds_file    <- file.path(project_dir, "02_data/03_processed/camtrap_records/detection_history/detectionHistory_all_species.rds")
lookup_file <- file.path(project_dir, "02_data/02_interim/species_lookup.csv")
out_dir     <- file.path(project_dir, "08_results/eda")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

cat("Loading detection histories ...\n")
all_dh <- readRDS(rds_file)
lut     <- read.csv(lookup_file, stringsAsFactors = FALSE)

# Also load canonical data for station counts
d <- read.csv(
  file.path(project_dir, "02_data/02_interim/camera_trap_data_canonical.csv"),
  stringsAsFactors = FALSE
)

cat("Detection histories for:", length(all_dh), "raw species\n\n")

# ── Summarise each species' detection matrix ──────────────────────────────────
occ_stats <- lapply(names(all_dh), function(sp) {
  dh <- all_dh[[sp]]$detection_history
  if (is.null(dh)) return(NULL)

  n_stations <- nrow(dh)
  n_occasions <- ncol(dh)

  # Stations with ≥1 detection
  stations_detected <- sum(apply(dh, 1, function(r) any(r == 1, na.rm = TRUE)))
  total_detections  <- sum(dh, na.rm = TRUE)
  mean_effort_days  <- mean(all_dh[[sp]]$effort, na.rm = TRUE)

  # Naive occupancy (proportion of stations with ≥1 detection)
  naive_psi <- round(stations_detected / n_stations, 3)

  data.frame(
    raw_species      = sp,
    n_stations       = n_stations,
    n_occasions      = n_occasions,
    stations_w_det   = stations_detected,
    total_detections = total_detections,
    naive_psi        = naive_psi,
    mean_effort_days = round(mean_effort_days, 1),
    stringsAsFactors = FALSE
  )
}) |> bind_rows()

# Map raw species to canonical names
occ_stats <- occ_stats |>
  left_join(
    lut |> distinct(raw_name, canonical_name, functional_group),
    by = c("raw_species" = "raw_name")
  ) |>
  mutate(canonical_name = coalesce(canonical_name, raw_species))

# For modelling: require ≥10 station-detections AND naive_psi between 0.05–0.95
occ_stats <- occ_stats |>
  mutate(
    model_ready = stations_w_det >= 10 &
                  naive_psi >= 0.05 & naive_psi <= 0.95 &
                  functional_group != "DATA_ERROR"
  ) |>
  arrange(desc(stations_w_det))

cat("=== OCCUPANCY MODEL READINESS ===\n")
cat(sprintf("Species with ≥10 station-detections (model-ready): %d\n",
            sum(occ_stats$model_ready, na.rm = TRUE)))
cat(sprintf("Total raw species in detection history: %d\n", nrow(occ_stats)))

# Show model-ready species
ready <- occ_stats |> filter(model_ready) |>
  select(canonical_name, functional_group, stations_w_det, total_detections,
         naive_psi, n_occasions)

cat("\nModel-ready species (sorted by stations detected):\n")
print(ready, row.names = FALSE)

write.csv(occ_stats, file.path(out_dir, "11_occupancy_readiness.csv"), row.names = FALSE)
write.csv(ready,     file.path(out_dir, "12_model_ready_species.csv"),     row.names = FALSE)

# ── Camera operation matrix stats ────────────────────────────────────────────
cam_op <- read.csv(
  file.path(project_dir, "02_data/03_processed/camtrap_records/detection_history/camera_operation.csv"),
  row.names = 1, check.names = FALSE
)
cat(sprintf("\n=== CAMERA OPERATION MATRIX ===\n"))
cat(sprintf("Stations   : %d\n", nrow(cam_op)))
cat(sprintf("Days       : %d\n", ncol(cam_op)))

effort_days <- rowSums(cam_op, na.rm = TRUE)
cat(sprintf("Effort (days) — min: %.0f, median: %.0f, max: %.0f\n",
            min(effort_days), median(effort_days), max(effort_days)))

low_effort <- names(effort_days)[effort_days < 14]
cat(sprintf("Stations with <14 camera-days: %d\n", length(low_effort)))
if (length(low_effort) > 0) cat("  ", paste(low_effort, collapse = "\n  "), "\n")

cat("\nWrote:\n")
for (f in c("11_occupancy_readiness.csv","12_model_ready_species.csv"))
  cat("  08_results/eda/", f, "\n", sep="")
