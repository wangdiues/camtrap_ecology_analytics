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
  library(patchwork)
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
script_args <- commandArgs(trailingOnly = FALSE)
script_file <- sub("^--file=", "", script_args[grep("^--file=", script_args)])
script_dir  <- if (length(script_file) > 0) dirname(normalizePath(script_file, winslash = "/")) else getwd()
proj_root   <- normalizePath(file.path(script_dir, "..", ".."), winslash = "/", mustWork = TRUE)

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

# Wildlife-only view: exclude Human detections from all wildlife figures.
# Human is retained only in dedicated disturbance analyses (tiger-human scripts).
HUMAN_SPECIES <- c("Human", "human", "HUMAN")
dat_wildlife <- dat |> filter(!Species %in% HUMAN_SPECIES)
n_human <- nrow(dat) - nrow(dat_wildlife)
message("  Excluded ", n_human, " Human detections from wildlife figures (",
        n_distinct(dat_wildlife$Species), " wildlife species remain)")

# ── Figure 3: Station spatial distribution ───────────────────────────────────
message("\n[3/7] spatial_distribution_stations_with_aoi.png")

# Use wildlife-only data so detection counts & richness exclude Human
station_spatial <- dat_wildlife |>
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

top_species <- dat_wildlife |>
  count(Species, sort = TRUE) |>
  slice_head(n = 6) |>
  pull(Species)
message("  Top 6 wildlife species: ", paste(top_species, collapse = ", "))

species_spatial <- dat_wildlife |>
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

# Vectorise AOI for terra masking (reproject to match raster CRS = WGS84)
aoi_vect <- terra::vect(aoi_wgs84)

coords <- dat_wildlife |> distinct(longitude, latitude)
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

# ── Mask rasters to AOI polygon (pixels outside AOI become NA = grey) ─────────
elev_r    <- terra::mask(elev_r,    aoi_vect)
temp_r    <- terra::mask(temp_r,    aoi_vect)
water_r   <- terra::mask(water_r,   aoi_vect)
forest_r  <- terra::mask(forest_r,  aoi_vect)
disturb_r <- terra::mask(disturb_r, aoi_vect)
message("  Rasters masked to AOI boundary.")

# Station points — wildlife stations only (coordinates come from dat_wildlife)
station_pts <- dat_wildlife |>
  distinct(longitude, latitude) |>
  sf::st_as_sf(coords = c("longitude", "latitude"), crs = 4326)

# Per-layer metadata: raster object, display name, unit label, viridis palette
env_layers_meta <- list(
  list(r = elev_r,    title = "Elevation",
       fill_lab = "Elevation\n(proxy, \u00d7100 m)", pal = "viridis"),
  list(r = temp_r,    title = "Temperature",
       fill_lab = "Temp\n(proxy, \u00b0C)",           pal = "inferno"),
  list(r = water_r,   title = "Distance to Water",
       fill_lab = "Water dist.\n(proxy, km)",          pal = "plasma"),
  list(r = forest_r,  title = "Forest Cover",
       fill_lab = "Forest cover\n(proxy, %)",          pal = "mako"),
  list(r = disturb_r, title = "Human Disturbance",
       fill_lab = "Disturbance\n(proxy index)",        pal = "rocket")
)

# Build one ggplot per layer; each gets its own independent colour scale
# Outside-AOI cells are NA (masked) — rendered as grey88
env_panel <- function(meta) {
  df <- as.data.frame(meta$r, xy = TRUE)
  colnames(df)[3] <- "value"
  ggplot(df, aes(x = x, y = y, fill = value)) +
    geom_tile() +
    geom_sf(data = aoi_wgs84, fill = NA, color = "black",
            linewidth = 0.9, inherit.aes = FALSE) +
    geom_sf(data = station_pts, color = "white", size = 0.8,
            shape = 21, stroke = 0.3, fill = "white",
            alpha = 0.9, inherit.aes = FALSE) +
    scale_fill_viridis_c(option = meta$pal, name = meta$fill_lab,
                         na.value = "grey88") +
    coord_sf(
      xlim        = c(xmin_e, xmax_e),
      ylim        = c(ymin_e, ymax_e),
      default_crs = sf::st_crs(4326),
      expand      = FALSE
    ) +
    labs(title = meta$title, x = NULL, y = NULL) +
    theme_bw(base_size = 10) +
    theme(
      plot.title        = element_text(face = "bold", size = 10),
      legend.position   = "right",
      legend.key.height = unit(1.2, "cm"),
      legend.key.width  = unit(0.35, "cm"),
      legend.title      = element_text(size = 8),
      panel.background  = element_rect(fill = "grey88"),  # outside-AOI colour
      axis.text         = element_text(size = 7)
    )
}

panels <- lapply(env_layers_meta, env_panel)

# Assemble 3 + 2 layout; fix row heights to remove excess gap
p5 <- (panels[[1]] | panels[[2]] | panels[[3]]) /
      (panels[[4]] | panels[[5]] | patchwork::plot_spacer()) +
  patchwork::plot_layout(heights = c(1, 1)) +
  patchwork::plot_annotation(
    title    = "Environmental Layers — South Central Bhutan (clipped to AOI)",
    subtitle = paste0("Synthetic proxy variables | White dots = ",
                      nrow(station_pts), " wildlife camera trap stations | ",
                      "Grey = outside study boundary | Human detections excluded"),
    theme = theme(
      plot.title    = element_text(face = "bold", size = 13),
      plot.subtitle = element_text(size = 9, color = "grey40")
    )
  )

ggsave(file.path(out_phase5, "environmental_layers_with_aoi.png"),
       p5, width = 16, height = 11, dpi = 500)
message("  Saved: environmental_layers_with_aoi.png")

# ==============================================================================
# FIGURE 6: biodiversity_hotspots_map_with_aoi.png
# Source data: 08_results/phase5/tables/biodiversity_hotspots_analysis.csv
# Human excluded: species_richness recomputed from dat_wildlife; hotspot_level
#                 from pre-computed CSV (original classification retained).
# ==============================================================================
message("\n[6/7] biodiversity_hotspots_map_with_aoi.png")

# Recompute wildlife-only species richness per station
richness_wildlife <- dat_wildlife |>
  group_by(station) |>
  summarise(
    wildlife_richness   = n_distinct(Species),
    wildlife_detections = n(),
    .groups = "drop"
  )

hotspot <- read_csv(hotspot_f, show_col_types = FALSE) |>
  filter(!is.na(longitude), !is.na(latitude)) |>
  left_join(richness_wildlife, by = "station") |>
  # Use wildlife richness for size/colour; fall back to original if join fails
  mutate(
    plot_richness = coalesce(wildlife_richness, as.integer(species_richness))
  )

hotspot_sf <- sf::st_as_sf(hotspot, coords = c("longitude", "latitude"), crs = 4326)

p6 <- ggplot() +
  aoi_geom +
  geom_sf(data = hotspot_sf,
          aes(size = plot_richness, color = hotspot_level), alpha = 0.8) +
  scale_size_continuous(name = "Wildlife\nRichness\n(excl. Human)", range = c(2, 10)) +
  scale_color_viridis_d(name = "Hotspot\nLevel") +
  labs(
    title    = "Biodiversity Hotspots",
    subtitle = "Wildlife species richness across camera trap sites (Human excluded)",
    x = "Longitude", y = "Latitude"
  ) +
  map_bg

ggsave(file.path(out_phase5, "biodiversity_hotspots_map_with_aoi.png"),
       p6, width = 12, height = 10, dpi = 500)
message("  Saved: biodiversity_hotspots_map_with_aoi.png")

# ==============================================================================
# FIGURE 7: spatial_conservation_priorities_with_aoi.png
# Source data: 08_results/phase5/tables/spatial_conservation_priorities.csv
# Note       : site_conservation_priority is all-NA in this pipeline run;
#              uses avg_priority. n_species recomputed excluding Human.
# ==============================================================================
message("\n[7/7] spatial_conservation_priorities_with_aoi.png")

priorities <- read_csv(priority_f, show_col_types = FALSE) |>
  filter(!is.na(longitude), !is.na(latitude)) |>
  left_join(richness_wildlife, by = "station") |>
  mutate(n_wildlife_species = coalesce(wildlife_richness, as.integer(n_species)))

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
          aes(size = n_wildlife_species, color = .data[[color_col]]), alpha = 0.8) +
  scale_size_continuous(name = "Wildlife\nRichness\n(excl. Human)", range = c(2, 10)) +
  scale_color_viridis_c(name = "Site Priority\nScore") +
  labs(
    title    = "Spatial Conservation Priorities",
    subtitle = "Site-level conservation priority (Human excluded from richness)",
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
