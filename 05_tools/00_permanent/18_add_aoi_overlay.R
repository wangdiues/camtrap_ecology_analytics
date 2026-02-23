# ==============================================================================
# 18_add_aoi_overlay.R
# ==============================================================================
# Purpose : Regenerate 7 existing figures with the South Central Bhutan AOI
#           boundary overlaid (black outline, fill = NA, linewidth = 1.2).
# Outputs : *_with_aoi.png alongside each original (originals NOT overwritten).
# Run     : & "C:\Program Files\R\R-4.4.0\bin\Rscript.exe" ^
#               05_tools/00_permanent/18_add_aoi_overlay.R
# ==============================================================================
# Source mapping
#   Figure 1  behaviormap_bews_map           <- 09_behaviormap_early_warning.R:552
#   Figure 2  behaviormap_bews_scores        <- 09_behaviormap_early_warning.R:562
#   Figure 3  spatial_distribution_stations  <- 01_exploratory_analysis.R:320
#   Figure 4  species_spatial_distributions  <- 01_exploratory_analysis.R:338
#   Figure 5  environmental_layers           <- 07_spatial_analysis.R:485
#   Figure 6  biodiversity_hotspots_map      <- 07_spatial_analysis.R:840
#   Figure 7  spatial_conservation_priorities<- 08_integrated_analysis.R:857
# ==============================================================================

suppressPackageStartupMessages({
  library(sf)
  library(terra)
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(readr)
  library(viridis)
})

# Guard against namespace masking from terra / sp
select    <- dplyr::select
filter    <- dplyr::filter
mutate    <- dplyr::mutate
arrange   <- dplyr::arrange
summarise <- dplyr::summarise
group_by  <- dplyr::group_by
ungroup   <- dplyr::ungroup

# ── Paths ─────────────────────────────────────────────────────────────────────
proj_root   <- normalizePath("F:/camtrap_ecology_analytics", mustWork = TRUE)

aoi_path    <- file.path(proj_root,
  "02_data/04_raw/South Central Bhutan/South_Central_Bhutan.shp")
canonical_f <- file.path(proj_root,
  "02_data/02_interim/camera_trap_data_canonical.csv")
bews_f      <- file.path(proj_root,
  "08_results/behaviormap/behaviormap_station_metrics.csv")
hotspot_f   <- file.path(proj_root,
  "08_results/phase5/tables/biodiversity_hotspots_analysis.csv")
priority_f  <- file.path(proj_root,
  "08_results/phase5/tables/spatial_conservation_priorities.csv")

out_bews    <- file.path(proj_root, "08_results/behaviormap")
out_phase2  <- file.path(proj_root, "08_results/phase2/figures")
out_phase5  <- file.path(proj_root, "08_results/phase5/figures")

# Verify all inputs exist before starting
inputs <- c(aoi_path, canonical_f, bews_f, hotspot_f, priority_f)
missing_inputs <- inputs[!file.exists(inputs)]
if (length(missing_inputs) > 0) {
  stop("Missing required input files:\n",
       paste(" -", missing_inputs, collapse = "\n"), call. = FALSE)
}

# ── Global publication theme ──────────────────────────────────────────────────
theme_set(
  theme_bw(base_size = 12) +
    theme(
      plot.title  = element_text(face = "bold"),
      plot.margin = ggplot2::margin(8, 8, 8, 8)
    )
)

# ── Load AOI ─────────────────────────────────────────────────────────────────
message("Loading AOI: ", aoi_path)
# AOI is in DRUKREF 03 / Bhutan National Grid (projected, metres)
# All figures use WGS84 lon/lat — transform once here
aoi_wgs84 <- sf::st_read(aoi_path, quiet = TRUE) |>
  sf::st_make_valid() |>
  sf::st_union() |>
  sf::st_as_sf() |>
  sf::st_transform(crs = 4326)

message("AOI CRS after transform: WGS84 (EPSG:4326)")
message("AOI bbox: ", paste(round(sf::st_bbox(aoi_wgs84), 4), collapse = " "))

# Convenience: reusable AOI geom layer for ggplot
aoi_geom <- geom_sf(
  data        = aoi_wgs84,
  fill        = NA,
  color       = "black",
  linewidth   = 1.2,
  inherit.aes = FALSE
)

# Map panel background (light blue sea/background)
map_bg <- theme(panel.background = element_rect(fill = "aliceblue"))

# ==============================================================================
# FIGURE 1: behaviormap_bews_map_with_aoi.png
# Source data: 08_results/behaviormap/behaviormap_station_metrics.csv
# Original   : width=8, height=6, dpi=300
# ==============================================================================
message("\n[1/7] behaviormap_bews_map_with_aoi.png")

bews <- read_csv(bews_f, show_col_types = FALSE) |>
  filter(!is.na(latitude), !is.na(longitude))

bews_sf <- sf::st_as_sf(bews, coords = c("longitude", "latitude"), crs = 4326)

p1 <- ggplot() +
  aoi_geom +
  geom_sf(data = bews_sf, aes(color = BEWS), size = 2) +
  scale_color_viridis_c(option = "plasma", na.value = "grey70") +
  labs(
    color    = "BEWS",
    title    = "BehaviorMap Early-Warning Score by Station",
    x        = "Longitude", y = "Latitude"
  ) +
  map_bg

ggsave(file.path(out_bews, "behaviormap_bews_map_with_aoi.png"),
       p1, width = 8, height = 6, dpi = 500)
message("  Saved: behaviormap_bews_map_with_aoi.png")

# ==============================================================================
# FIGURE 2: behaviormap_bews_scores_with_aoi.png
# NOTE: Non-spatial bar chart. AOI boundary cannot be overlaid on a bar chart.
#       File is saved with the required _with_aoi suffix; content is the same
#       as the original with a subtitle noting the non-spatial nature.
# ==============================================================================
message("\n[2/7] behaviormap_bews_scores_with_aoi.png  [non-spatial bar chart]")

p2 <- bews |>
  filter(!is.na(BEWS)) |>
  mutate(
    alert_level = case_when(
      BEWS >= 1 ~ "High",
      BEWS >= 0 ~ "Medium",
      TRUE      ~ "Low"
    ),
    alert_level = factor(alert_level, levels = c("Low", "Medium", "High"))
  ) |>
  ggplot(aes(x = reorder(station, BEWS), y = BEWS, fill = alert_level)) +
  geom_col() +
  coord_flip() +
  scale_fill_manual(
    values = c("Low" = "#2ecc71", "Medium" = "#f39c12", "High" = "#e74c3c")
  ) +
  labs(
    title    = "BehaviorMap Early-Warning Scores by Station",
    subtitle = "Non-spatial chart \u2014 AOI boundary overlay not applicable",
    x = "Station", y = "BEWS Score", fill = "Alert Level"
  ) +
  theme(axis.text.y = element_text(size = 7))

ggsave(file.path(out_bews, "behaviormap_bews_scores_with_aoi.png"),
       p2, width = 10, height = 14, dpi = 500)
message("  Saved: behaviormap_bews_scores_with_aoi.png")

# ==============================================================================
# FIGURES 3 & 4: phase2 spatial distribution maps
# Source data: 02_data/02_interim/camera_trap_data_canonical.csv
# Original 3 : width=12, height=8,  dpi=300
# Original 4 : width=14, height=10, dpi=300
# ==============================================================================
message("\nLoading canonical data...")
dat <- read_csv(canonical_f, show_col_types = FALSE) |>
  filter(!is.na(latitude), !is.na(longitude))
message("  Rows: ", nrow(dat), " | Stations: ", n_distinct(dat$station))

# ── Figure 3: Station spatial distribution ───────────────────────────────────
message("\n[3/7] spatial_distribution_stations_with_aoi.png")

station_spatial <- dat |>
  group_by(station, latitude, longitude) |>
  summarise(
    total_detections = n(),
    species_richness = n_distinct(Species),
    dominant_species = names(sort(table(Species), decreasing = TRUE))[1],
    .groups = "drop"
  )

station_sf <- sf::st_as_sf(
  station_spatial, coords = c("longitude", "latitude"), crs = 4326
)

p3 <- ggplot() +
  aoi_geom +
  geom_sf(data = station_sf,
          aes(size = total_detections, color = species_richness), alpha = 0.75) +
  scale_size_continuous(range = c(2, 8), name = "Total\nDetections") +
  scale_color_viridis_c(name = "Species\nRichness") +
  labs(
    title    = "Spatial Distribution of Camera Trap Stations",
    subtitle = "Bhutan Camera Trap Survey",
    x = "Longitude", y = "Latitude"
  ) +
  map_bg

ggsave(file.path(out_phase2, "spatial_distribution_stations_with_aoi.png"),
       p3, width = 12, height = 8, dpi = 500)
message("  Saved: spatial_distribution_stations_with_aoi.png")

# ── Figure 4: Species-specific spatial distributions (top 6) ─────────────────
message("\n[4/7] species_spatial_distributions_with_aoi.png")

top_species <- dat |>
  count(Species, sort = TRUE) |>
  slice_head(n = 6) |>
  pull(Species)
message("  Top 6 species: ", paste(top_species, collapse = ", "))

species_spatial <- dat |>
  filter(Species %in% top_species) |>
  group_by(Species, station, latitude, longitude) |>
  summarise(detections = n(), .groups = "drop")

species_sf <- sf::st_as_sf(
  species_spatial, coords = c("longitude", "latitude"), crs = 4326
)

p4 <- ggplot() +
  aoi_geom +
  geom_sf(data = species_sf, aes(size = detections), alpha = 0.65, color = "#c0392b") +
  facet_wrap(~ Species) +
  scale_size_continuous(range = c(1, 5), name = "Detections") +
  labs(
    title    = "Species-Specific Spatial Distributions",
    subtitle = "Top 6 Species Detection Locations",
    x = "Longitude", y = "Latitude"
  ) +
  map_bg

ggsave(file.path(out_phase2, "species_spatial_distributions_with_aoi.png"),
       p4, width = 14, height = 10, dpi = 500)
message("  Saved: species_spatial_distributions_with_aoi.png")

# ==============================================================================
# FIGURE 5: environmental_layers_with_aoi.png
# Source  : 07_spatial_analysis.R (lines 412-487) — synthetic rasters only
# Original: width=16, height=12, dpi=300 (base-R png/plot)
# Method  : Regenerate same 5 synthetic layers with terra; plot via ggplot2
#           geom_raster + facet_wrap + geom_sf AOI overlay.
#           set.seed(123) preserved to reproduce identical water-distance layer.
# ==============================================================================
message("\n[5/7] environmental_layers_with_aoi.png")

coords <- dat |> distinct(longitude, latitude)
ext_buf   <- 0.1
xmin_e <- min(coords$longitude) - ext_buf
xmax_e <- max(coords$longitude) + ext_buf
ymin_e <- min(coords$latitude)  - ext_buf
ymax_e <- max(coords$latitude)  + ext_buf
res_e  <- 0.01
ncols_e <- round((xmax_e - xmin_e) / res_e)
nrows_e <- round((ymax_e - ymin_e) / res_e)

make_rast_e <- function() terra::rast(
  xmin  = xmin_e, xmax = xmax_e,
  ymin  = ymin_e, ymax = ymax_e,
  ncols = ncols_e, nrows = nrows_e,
  crs   = "EPSG:4326"
)

# 1. Elevation (proxy from latitude — same formula as original)
elev_r <- make_rast_e()
lat_seq <- seq(ymin_e, ymax_e, length.out = nrows_e)
terra::values(elev_r) <- as.vector(
  matrix(rep(lat_seq, ncols_e) * 100, nrow = nrows_e, ncol = ncols_e)
)
names(elev_r) <- "Elevation"
ev <- terra::values(elev_r)

# 2. Temperature
temp_r <- make_rast_e()
terra::values(temp_r) <- 25 - (ev - min(ev, na.rm = TRUE)) / 100
names(temp_r) <- "Temperature"

# 3. Water distance (same seed as original: set.seed(123))
set.seed(123)
water_r <- make_rast_e()
wv_raw <- abs(rnorm(terra::ncell(water_r), mean = 5, sd = 2))
terra::values(water_r) <- wv_raw
water_r <- terra::focal(water_r, w = 3, fun = "mean", na.rm = TRUE)
wv <- terra::values(water_r)
names(water_r) <- "Water Distance"

# 4. Forest cover
forest_r <- make_rast_e()
terra::values(forest_r) <- pmax(0, pmin(100, 80 - (ev - 2000) / 50 - wv * 5))
names(forest_r) <- "Forest Cover"

# 5. Human disturbance
disturb_r <- make_rast_e()
terra::values(disturb_r) <- pmax(0, 50 - (ev - min(ev, na.rm = TRUE)) / 100)
names(disturb_r) <- "Human Disturbance"

env_stack <- c(elev_r, temp_r, water_r, forest_r, disturb_r)

# Convert to tidy long data.frame for ggplot2
layer_levels <- c("Elevation", "Temperature", "Water Distance",
                  "Forest Cover", "Human Disturbance")

env_df <- as.data.frame(env_stack, xy = TRUE) |>
  pivot_longer(cols = -c(x, y), names_to = "layer", values_to = "value") |>
  mutate(layer = factor(layer, levels = layer_levels))

p5 <- ggplot(env_df, aes(x = x, y = y, fill = value)) +
  geom_tile() +   # geom_tile (not geom_raster) works correctly with coord_sf
  geom_sf(data  = aoi_wgs84, fill = NA, color = "black",
          linewidth = 1.2, inherit.aes = FALSE) +
  facet_wrap(~ layer, ncol = 3) +
  scale_fill_viridis_c(option = "viridis") +
  coord_sf(
    xlim        = c(xmin_e, xmax_e),
    ylim        = c(ymin_e, ymax_e),
    default_crs = sf::st_crs(4326),
    expand      = FALSE
  ) +
  labs(
    title = "Environmental Layers (Synthetic Proxies)",
    x     = "Longitude", y = "Latitude", fill = "Value"
  ) +
  theme(strip.text = element_text(face = "bold"))

ggsave(file.path(out_phase5, "environmental_layers_with_aoi.png"),
       p5, width = 16, height = 12, dpi = 500)
message("  Saved: environmental_layers_with_aoi.png")

# ==============================================================================
# FIGURE 6: biodiversity_hotspots_map_with_aoi.png
# Source data: 08_results/phase5/tables/biodiversity_hotspots_analysis.csv
# Original   : width=12, height=10, dpi=300
# ==============================================================================
message("\n[6/7] biodiversity_hotspots_map_with_aoi.png")

hotspot <- read_csv(hotspot_f, show_col_types = FALSE) |>
  filter(!is.na(longitude), !is.na(latitude))

hotspot_sf <- sf::st_as_sf(hotspot, coords = c("longitude", "latitude"), crs = 4326)

p6 <- ggplot() +
  aoi_geom +
  geom_sf(data = hotspot_sf,
          aes(size = species_richness, color = hotspot_level), alpha = 0.8) +
  scale_size_continuous(name = "Species\nRichness", range = c(2, 10)) +
  scale_color_viridis_d(name = "Hotspot\nLevel") +
  labs(
    title    = "Biodiversity Hotspots",
    subtitle = "Species richness patterns across camera trap sites",
    x = "Longitude", y = "Latitude"
  ) +
  map_bg

ggsave(file.path(out_phase5, "biodiversity_hotspots_map_with_aoi.png"),
       p6, width = 12, height = 10, dpi = 500)
message("  Saved: biodiversity_hotspots_map_with_aoi.png")

# ==============================================================================
# FIGURE 7: spatial_conservation_priorities_with_aoi.png
# Source data: 08_results/phase5/tables/spatial_conservation_priorities.csv
# Original   : width=12, height=10, dpi=300
# Note       : site_conservation_priority is all-NA in this pipeline run;
#              falls back to avg_priority for the colour scale.
# ==============================================================================
message("\n[7/7] spatial_conservation_priorities_with_aoi.png")

priorities <- read_csv(priority_f, show_col_types = FALSE) |>
  filter(!is.na(longitude), !is.na(latitude))

color_col <- if (sum(!is.na(priorities$site_conservation_priority)) > 0) {
  "site_conservation_priority"
} else {
  message("  site_conservation_priority is all-NA; using avg_priority for colour.")
  "avg_priority"
}

prio_sf <- sf::st_as_sf(priorities, coords = c("longitude", "latitude"), crs = 4326)

p7 <- ggplot() +
  aoi_geom +
  geom_sf(data = prio_sf,
          aes(size = n_species, color = .data[[color_col]]), alpha = 0.8) +
  scale_size_continuous(name = "Species\nRichness", range = c(2, 10)) +
  scale_color_viridis_c(name = "Site Priority\nScore") +
  labs(
    title    = "Spatial Conservation Priorities",
    subtitle = "Site-level conservation priority based on species assemblages",
    x = "Longitude", y = "Latitude"
  ) +
  map_bg

ggsave(file.path(out_phase5, "spatial_conservation_priorities_with_aoi.png"),
       p7, width = 12, height = 10, dpi = 500)
message("  Saved: spatial_conservation_priorities_with_aoi.png")

# ==============================================================================
message("\n=== All 7 figures complete ===")
message("Output files (* = new):")
message("  * ", file.path(out_bews,   "behaviormap_bews_map_with_aoi.png"))
message("  * ", file.path(out_bews,   "behaviormap_bews_scores_with_aoi.png"))
message("  * ", file.path(out_phase2, "spatial_distribution_stations_with_aoi.png"))
message("  * ", file.path(out_phase2, "species_spatial_distributions_with_aoi.png"))
message("  * ", file.path(out_phase5, "environmental_layers_with_aoi.png"))
message("  * ", file.path(out_phase5, "biodiversity_hotspots_map_with_aoi.png"))
message("  * ", file.path(out_phase5, "spatial_conservation_priorities_with_aoi.png"))
