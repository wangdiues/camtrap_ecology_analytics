################################################################################
# build_canonical_detections.R
# Merges per-raw-species detection history matrices into canonical species
# matrices (element-wise OR across all variant names).
# Writes: canonical_detection_history/<canonical>.csv  for each canonical species
#         canonical_detection_history/_all_canonical.rds
################################################################################

library(dplyr)

set.seed(42)

script_args <- commandArgs(trailingOnly = FALSE)
script_file <- sub("^--file=", "", script_args[grep("^--file=", script_args)])
script_dir  <- if (length(script_file) > 0) dirname(normalizePath(script_file, winslash = "/")) else getwd()
project_dir <- normalizePath(file.path(script_dir, "..", ".."), winslash = "/", mustWork = TRUE)
proc_dir        <- file.path(project_dir, "02_data/03_processed/camtrap_records")
dh_dir          <- file.path(proc_dir, "detection_history")
lookup_file     <- file.path(project_dir, "02_data/02_interim/species_lookup.csv")
out_dir         <- file.path(proc_dir, "canonical_detection_history")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# Load lookup and detection histories
lut    <- read.csv(lookup_file, stringsAsFactors = FALSE)
all_dh <- readRDS(file.path(dh_dir, "detectionHistory_all_species.rds"))
cat("Loaded", length(all_dh), "raw detection histories\n")

# Map each raw name to canonical
raw_to_canon <- setNames(
  lut$canonical_name[match(names(all_dh), lut$raw_name)],
  names(all_dh)
)
# For names not in lookup, keep as-is
raw_to_canon[is.na(raw_to_canon)] <- names(all_dh)[is.na(raw_to_canon)]
cat("Unique canonical species:", length(unique(raw_to_canon)), "\n\n")

# Get camera operation effort for denominator
cam_op <- as.matrix(
  read.csv(file.path(dh_dir, "camera_operation.csv"),
           row.names = 1, check.names = FALSE)
)

# ── Merge by canonical name ───────────────────────────────────────────────────
all_canonical_dh <- list()

for (canon in sort(unique(raw_to_canon))) {
  # Skip data errors
  if (canon == "DATA_ERROR") next

  # Find all raw names mapping to this canonical
  raw_names <- names(raw_to_canon)[raw_to_canon == canon]

  # Get all detection matrices that exist for these raw names
  dh_list <- lapply(raw_names, function(rn) all_dh[[rn]]$detection_history)
  dh_list <- Filter(Negate(is.null), dh_list)

  if (length(dh_list) == 0) next

  # Use the first matrix as template (same rows/cols structure for a given camOp)
  base_mat <- dh_list[[1]]

  # Merge: element-wise OR — detected by ANY variant counts as detected
  merged <- Reduce(function(a, b) {
    # Align rows (some matrices may have different station subsets)
    all_rows <- union(rownames(a), rownames(b))
    a2 <- matrix(NA, nrow = length(all_rows), ncol = max(ncol(a), ncol(b)),
                 dimnames = list(all_rows, NULL))
    b2 <- a2
    a2[rownames(a), seq_len(ncol(a))] <- a
    b2[rownames(b), seq_len(ncol(b))] <- b
    # OR merge: 1 if either matrix has 1, NA if both NA
    result <- ifelse(!is.na(a2) & a2 == 1, 1,
               ifelse(!is.na(b2) & b2 == 1, 1,
                ifelse(!is.na(a2) | !is.na(b2), 0, NA)))
    result
  }, dh_list)

  # Ensure merged has all cam_op stations
  all_stations <- rownames(cam_op)
  if (!all(all_stations %in% rownames(merged))) {
    missing_st <- setdiff(all_stations, rownames(merged))
    extra_rows  <- matrix(NA, nrow = length(missing_st), ncol = ncol(merged),
                          dimnames = list(missing_st, NULL))
    merged <- rbind(merged, extra_rows)
  }
  merged <- merged[all_stations, , drop = FALSE]

  stations_w_det <- sum(apply(merged, 1, function(r) any(r == 1, na.rm = TRUE)), na.rm = TRUE)
  total_det      <- sum(merged, na.rm = TRUE)
  naive_psi      <- round(stations_w_det / nrow(merged), 3)

  all_canonical_dh[[canon]] <- list(
    detection_history = merged,
    raw_names_merged  = raw_names,
    stations_w_det    = stations_w_det,
    total_detections  = total_det,
    naive_psi         = naive_psi
  )

  canon_safe <- gsub("[^A-Za-z0-9_]", "_", canon)
  write.csv(merged, file.path(out_dir, paste0("dh_", canon_safe, ".csv")))

  cat(sprintf("  %-40s  %3d stations  %4d det  psi=%.3f  [%d variants]\n",
              canon, stations_w_det, total_det, naive_psi, length(raw_names)))
}

saveRDS(all_canonical_dh, file.path(out_dir, "_all_canonical.rds"))

# ── Summary table ─────────────────────────────────────────────────────────────
summary_df <- data.frame(
  canonical_name   = names(all_canonical_dh),
  n_raw_variants   = vapply(all_canonical_dh, function(x) length(x$raw_names_merged), integer(1)),
  stations_w_det   = vapply(all_canonical_dh, `[[`, "stations_w_det", FUN.VALUE = numeric(1)),
  total_detections = vapply(all_canonical_dh, `[[`, "total_detections", FUN.VALUE = numeric(1)),
  naive_psi        = vapply(all_canonical_dh, `[[`, "naive_psi",        FUN.VALUE = numeric(1)),
  stringsAsFactors = FALSE
) |>
  arrange(desc(stations_w_det))

# Model-ready (≥10 station-detections, 0.05 ≤ psi ≤ 0.95)
summary_df$model_ready <- summary_df$stations_w_det >= 10 &
                          summary_df$naive_psi >= 0.05 &
                          summary_df$naive_psi <= 0.95

cat("\n=== CANONICAL OCCUPANCY MODEL SUMMARY ===\n")
cat("Total canonical species:", nrow(summary_df), "\n")
cat("Model-ready            :", sum(summary_df$model_ready), "\n\n")

cat("Model-ready species:\n")
print(summary_df[summary_df$model_ready, ], row.names = FALSE)

write.csv(summary_df,
  file.path(project_dir, "08_results/eda/13_canonical_occupancy_summary.csv"),
  row.names = FALSE)
cat("\nWrote: 08_results/eda/13_canonical_occupancy_summary.csv\n")
cat("Wrote:", nrow(summary_df), "canonical detection history CSVs to", out_dir, "\n")
