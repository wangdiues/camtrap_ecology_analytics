#!/usr/bin/env Rscript
# Generate Paper D Figure 1: Study Area Map
# Output: title-named paper folder /figures/fig1_study_area_map.png

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(ggplot2)
  library(sf)
})

set.seed(42)

# Root detection (same pattern as generate_paper_b_figures.R)
script_args <- commandArgs(trailingOnly = FALSE)
script_file <- sub("^--file=", "", script_args[grep("^--file=", script_args)])
script_dir  <- if (length(script_file) > 0) {
  dirname(normalizePath(script_file, winslash = "/"))
} else {
  getwd()
}
root_dir <- normalizePath(
  file.path(script_dir, "..", "..", "..", ".."),
  winslash = "/", mustWork = TRUE
)

# Paths
figure_dir     <- file.path(
  root_dir,
  "07_reports",
  "manuscript",
  "Spatial Conservation Prioritisation Under Uncertainty - A Multi-Criteria Framework for Camera-Trap Monitoring Networks in a Himalayan Tiger Landscape",
  "figures"
)
gpkg_path      <- file.path(root_dir, "02_data", "01_external", "spatial_data.gpkg")
station_path   <- file.path(root_dir, "08_results", "synthesis", "master_station_table.csv")
elevation_path <- file.path(root_dir, "02_data", "02_interim", "station_elevation.csv")

dir.create(figure_dir, recursive = TRUE, showWarnings = FALSE)

# Theme (matches Paper B)
theme_set(
  theme_bw(base_size = 12) +
    theme(
      panel.grid.minor = element_blank(),
      strip.background = element_blank(),
      legend.position  = "right"
    )
)

# Load AOI (st_zm critical for XYM geometry)
aoi <- st_read(gpkg_path, layer = "study_area", quiet = TRUE) %>%
  st_zm(drop = TRUE, what = "ZM") %>%
  st_transform(4326)

# Load stations with elevation
stations <- read_csv(station_path, show_col_types = FALSE) %>%
  select(station, latitude, longitude, region, species_richness) %>%
  left_join(
    read_csv(elevation_path, show_col_types = FALSE),
    by = "station"
  ) %>%
  filter(!is.na(latitude), !is.na(longitude)) %>%
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326)

cat("Stations loaded:", nrow(stations), "\n")
cat("Elevation range:", range(stations$elevation_m, na.rm = TRUE), "\n")
cat("Regions:", paste(unique(stations$region), collapse = ", "), "\n")

# Plot
p_map <- ggplot() +
  geom_sf(data = aoi, fill = "grey96", color = "grey45", linewidth = 0.8) +
  geom_sf(
    data = stations,
    aes(color = region, size = species_richness),
    alpha = 0.85
  ) +
  scale_color_manual(
    values = c("PWS" = "#2D6A4F", "RMN" = "#BC6C25", "SFD" = "#6D597A"),
    labels = c("PWS" = "PWS", "RMN" = "RMNP", "SFD" = "SFD")
  ) +
  scale_size_continuous(range = c(1.2, 4), name = "Species\nrichness") +
  labs(
    title    = "Study Area and Camera-Trap Stations",
    subtitle = "South-central Bhutan: RMNP, PWS, and SFD (149 stations, 64\u20132552 m elevation)",
    color    = "Region"
  ) +
  theme(axis.text = element_blank(), axis.ticks = element_blank())

out_path <- file.path(figure_dir, "fig1_study_area_map.png")
ggsave(out_path, p_map, width = 9, height = 7, dpi = 300)
cat("Saved:", out_path, "\n")
