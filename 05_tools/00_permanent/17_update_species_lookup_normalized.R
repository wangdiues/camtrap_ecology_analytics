#!/usr/bin/env Rscript
# update_species_lookup_normalized.R
# After renaming raw image species subdirs to snake_case lowercase,
# the species_lookup.csv must include entries for the new directory names
# so that a future camtrapR stage-1 re-run still maps to canonical names.
#
# This script:
#   1. Reads the current species_lookup.csv
#   2. Reads all current species subdir names from 02_data/04_raw/images/
#   3. For each subdir name not in the lookup, matches it to the closest
#      existing canonical name via the existing lookup (via normalized join)
#   4. Appends the new rows and writes back
#
# USAGE (from repo root):
#   Rscript 05_tools/00_permanent/17_update_species_lookup_normalized.R

LOOKUP_PATH <- "02_data/02_interim/species_lookup.csv"
IMAGES_DIR  <- "02_data/04_raw/images"

lookup <- read.csv(LOOKUP_PATH, stringsAsFactors = FALSE)

# Collect all unique species subdir names currently on disk
sp_dirs <- unique(basename(
  list.dirs(IMAGES_DIR, recursive = TRUE, full.names = FALSE)
))
sp_dirs <- sp_dirs[nzchar(sp_dirs) & !grepl("^[A-Z]+_[0-9]+", sp_dirs)]

# Normalize helper: lowercase + underscores (matches rename convention)
norm <- function(x) {
  x <- tolower(x)
  x <- gsub("[[:space:]]+", "_", x)
  x <- gsub("[^a-z0-9_]", "_", x)
  x <- gsub("_+", "_", x)
  sub("_+$", "", x)
}

lookup$raw_norm <- norm(lookup$raw_name)

new_rows <- list()
for (sp in sp_dirs) {
  sp_norm <- norm(sp)
  # Check if this exact name already appears in raw_name OR raw_norm
  already_in <- sp %in% lookup$raw_name | sp_norm %in% lookup$raw_norm
  if (already_in) next

  # Find best match: lookup entry whose raw_norm matches this dir's norm
  match_idx <- which(lookup$raw_norm == sp_norm)
  if (length(match_idx) == 0) {
    # Try matching the canonical_name normalized
    canon_norm <- norm(lookup$canonical_name)
    match_idx  <- which(canon_norm == sp_norm)
  }
  if (length(match_idx) > 0) {
    canonical <- lookup$canonical_name[match_idx[1]]
    fg        <- lookup$functional_group[match_idx[1]]
    ord       <- lookup$order[match_idx[1]]
  } else {
    # No match found — flag with NA so user can fill in
    canonical <- NA_character_
    fg        <- NA_character_
    ord       <- NA_character_
    message(sprintf("  [no match] %s — needs manual entry", sp))
  }
  new_rows[[length(new_rows) + 1]] <- data.frame(
    raw_name       = sp,
    canonical_name = canonical,
    functional_group = fg,
    order          = ord,
    stringsAsFactors = FALSE
  )
}

if (length(new_rows) > 0) {
  new_df <- do.call(rbind, new_rows)
  lookup$raw_norm <- NULL
  out <- rbind(lookup, new_df)
  out <- out[order(out$raw_name), ]
  write.csv(out, LOOKUP_PATH, row.names = FALSE)
  message(sprintf("[lookup] Added %d new entries. Total: %d rows.", nrow(new_df), nrow(out)))
} else {
  message("[lookup] All directory names already covered — no changes needed.")
}
