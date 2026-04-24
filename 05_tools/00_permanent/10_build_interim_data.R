################################################################################
# build_interim_data.R
# Apply species_lookup.csv to camera_trap_data_cleaned.csv and produce a
# canonical interim dataset for use by the analysis pipeline.
#
# Output: 02_data/02_interim/camera_trap_data_canonical.csv
################################################################################

library(dplyr)
library(readr)

script_args <- commandArgs(trailingOnly = FALSE)
script_file <- sub("^--file=", "", script_args[grep("^--file=", script_args)])
script_dir  <- if (length(script_file) > 0) dirname(normalizePath(script_file, winslash = "/")) else getwd()
project_dir <- normalizePath(file.path(script_dir, "..", ".."), winslash = "/", mustWork = TRUE)

raw_file    <- file.path(project_dir, "02_data/04_raw/station_metadata/camera_trap_data_cleaned.csv")
lookup_file <- file.path(project_dir, "02_data/02_interim/species_lookup.csv")
out_file    <- file.path(project_dir, "02_data/02_interim/camera_trap_data_canonical.csv")

# ── Load data ─────────────────────────────────────────────────────────────────
cat("Loading raw cleaned data ...\n")
d <- read_csv(raw_file, show_col_types = FALSE)
cat("  Rows:", nrow(d), " | Species:", length(unique(d$Species)), "\n")

lut <- read_csv(lookup_file, show_col_types = FALSE)
cat("  Lookup entries:", nrow(lut), "\n")

# ── Apply lookup ──────────────────────────────────────────────────────────────
d2 <- d |>
  left_join(lut |> select(raw_name, canonical_name, functional_group, order),
            by = c("Species" = "raw_name")) |>
  mutate(
    Species_Raw = Species,
    Species = coalesce(canonical_name, Species)  # keep original if not in lookup
  ) |>
  select(-canonical_name)

# Report unmapped
unmapped <- d2 |> filter(is.na(functional_group)) |> distinct(Species_Raw) |> pull()
if (length(unmapped) > 0) {
  cat("WARNING: unmapped species (kept as-is):", paste(unmapped, collapse = ", "), "\n")
} else {
  cat("All species successfully mapped.\n")
}

# Remove DATA_ERROR rows
n_before <- nrow(d2)
d2 <- d2 |> filter(Species != "DATA_ERROR")
n_removed <- n_before - nrow(d2)
if (n_removed > 0) cat("Removed", n_removed, "DATA_ERROR records.\n")

# ── Summary ───────────────────────────────────────────────────────────────────
cat("\n=== CANONICAL SPECIES SUMMARY ===\n")
sp_tab <- d2 |> count(Species, functional_group, sort = TRUE)
print(sp_tab, n = Inf)

cat("\nCanonical species count:", length(unique(d2$Species)), "\n")
cat("Records after cleaning :", nrow(d2), "\n")

# ── Save ──────────────────────────────────────────────────────────────────────
write_csv(d2, out_file)
cat("\nWrote:", out_file, "\n")
