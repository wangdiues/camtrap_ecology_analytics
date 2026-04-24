#!/usr/bin/env Rscript
# Generate Paper A missing figures: Fig 1, Fig 3, Fig 4, Fig S1, Fig S2, Fig S3
# Run: RENV_ACTIVATE_PROJECT="" Rscript --vanilla this_script.R

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(ggplot2)
  library(sf)
  library(tidyr)
})

set.seed(42)
theme_set(theme_bw(base_size = 12))

proj <- "F:/camtrap_ecology_analytics"
fig_dir <- file.path(
  proj,
  "07_reports/manuscript/Tiger Occupancy and Large Ungulate Distribution Along a Human Pressure Gradient in South-Central Bhutan/figures"
)
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

# ── Load data ─────────────────────────────────────────────────────────────────
stations <- read_csv(file.path(proj, "08_results/synthesis/master_station_table.csv"),
                     show_col_types = FALSE)
elev <- read_csv(file.path(proj, "02_data/02_interim/station_elevation.csv"),
                 show_col_types = FALSE)
bioclim <- read_csv(file.path(proj, "02_data/02_interim/station_bioclim.csv"),
                    show_col_types = FALSE)
gof <- read_csv(file.path(proj, "08_results/occupancy_activity/tables/goodness_of_fit_results.csv"),
                show_col_types = FALSE)

# Load model selection tables for all focal species
spp_files <- list(
  "Barking Deer" = "model_selection_Barking_Deer.csv",
  "Sambar Deer"  = "model_selection_Sambar_Deer.csv",
  "Gaur"         = "model_selection_Gaur.csv",
  "Elephant"     = "model_selection_Elephant.csv",
  "Asian Elephant" = "model_selection_Asian_Elephant.csv"
)

ms_list <- lapply(names(spp_files), function(sp) {
  f <- file.path(proj, "08_results/occupancy_activity/tables", spp_files[[sp]])
  if (file.exists(f)) {
    d <- read_csv(f, show_col_types = FALSE)
    d$Species <- sp
    d
  } else NULL
})
ms_all <- bind_rows(ms_list)

# GeoPackage
gpkg <- file.path(proj, "02_data/01_external/spatial_data.gpkg")
aoi <- st_read(gpkg, layer = "study_area", quiet = TRUE) |>
  st_zm(drop = TRUE, what = "ZM") |> st_transform(4326)

stations <- stations |> left_join(elev, by = "station")

# ── Fig 1: Study area map ────────────────────────────────────────────────────
cat("Generating Fig 1: Study area map\n")
sta_sf <- st_as_sf(stations, coords = c("longitude", "latitude"), crs = 4326)

p1 <- ggplot() +
  geom_sf(data = aoi, fill = "grey95", colour = "grey40", linewidth = 0.5) +
  geom_sf(data = sta_sf, aes(colour = region, size = species_richness), alpha = 0.8) +
  scale_color_manual(
    values = c("PWS" = "#2D6A4F", "RMN" = "#BC6C25", "SFD" = "#6D597A"),
    labels = c("PWS" = "PWS", "RMN" = "RMNP", "SFD" = "SFD"),
    name = "Protected\narea"
  ) +
  scale_size_continuous(range = c(1.2, 4), name = "Species\nrichness") +
  labs(
    x = "Longitude", y = "Latitude",
    title = NULL
  ) +
  theme(
    legend.position = "right",
    panel.grid.minor = element_blank()
  )
ggsave(file.path(fig_dir, "fig1_study_area_map.png"), p1,
       width = 9, height = 7, dpi = 300)

# ── Fig 3: Covariate coefficient forest plot ─────────────────────────────────
cat("Generating Fig 3: Coefficient forest plot\n")

# Extract top models per species and their covariates
# Using occupancy estimates + model names to show which covariates matter
occ_results <- read_csv(file.path(proj, "08_results/occupancy_activity/tables/occupancy_model_results.csv"),
                        show_col_types = FALSE) |>
  filter(Species != "Human")

# Create a summary of best models per species from AIC tables
best_models <- ms_all |>
  filter(!Species %in% c("Asian Elephant")) |>  # avoid duplicate with Elephant
  group_by(Species) |>
  slice_min(AICc, n = 1) |>
  ungroup() |>
  select(Species, Modnames, K, AICc, AICcWt)

# Build a covariate effect panel from the model selection results
# Show which model type wins per species
model_types <- ms_all |>
  filter(!Species %in% c("Asian Elephant")) |>
  mutate(model_type = case_when(
    grepl("global", Modnames) ~ "Global (all covariates)",
    grepl("best_p_best_psi", Modnames) ~ "Best detection + occupancy",
    grepl("julian_temp", Modnames) ~ "Detection: Julian + temperature",
    grepl("psi_elev_climate", Modnames) ~ "Occupancy: elevation + climate",
    grepl("psi_climate", Modnames) ~ "Occupancy: climate (bio1 + bio12)",
    grepl("psi_elev", Modnames) ~ "Occupancy: elevation",
    grepl("psi_precip", Modnames) ~ "Occupancy: precipitation",
    grepl("psi_temp_clim", Modnames) ~ "Occupancy: temperature",
    grepl("psi_prec_season", Modnames) ~ "Occupancy: precip seasonality",
    grepl("psi_lat$", Modnames) ~ "Occupancy: latitude",
    grepl("psi_lon", Modnames) ~ "Occupancy: longitude",
    grepl("psi_rich", Modnames) ~ "Occupancy: richness",
    grepl("p_effort", Modnames) ~ "Detection: effort only",
    grepl("p_temp$", Modnames) ~ "Detection: temperature",
    grepl("p_julian$", Modnames) ~ "Detection: Julian day",
    grepl("null", Modnames) ~ "Null (intercept only)",
    TRUE ~ Modnames
  ))

# Create AIC weight comparison for key model categories
key_models <- model_types |>
  filter(Modnames %in% c("null", "p_julian_temp", "best_p_best_psi", "global",
                          "psi_elev", "psi_climate", "psi_elev_climate")) |>
  mutate(model_type = factor(model_type, levels = rev(c(
    "Global (all covariates)", "Best detection + occupancy",
    "Detection: Julian + temperature",
    "Occupancy: elevation + climate",
    "Occupancy: climate (bio1 + bio12)",
    "Occupancy: elevation",
    "Null (intercept only)"
  ))))

p3 <- ggplot(key_models, aes(x = Delta_AICc, y = model_type, colour = Species)) +
  geom_point(size = 3, position = position_dodge(width = 0.6)) +
  geom_vline(xintercept = 2, linetype = "dashed", colour = "grey50") +
  geom_vline(xintercept = 0, linetype = "solid", colour = "grey30") +
  scale_colour_brewer(palette = "Set2") +
  labs(
    x = expression(Delta * "AICc"),
    y = NULL,
    colour = "Species"
  ) +
  coord_cartesian(xlim = c(0, 100)) +
  theme(
    legend.position = "bottom",
    panel.grid.minor = element_blank()
  )
ggsave(file.path(fig_dir, "fig3_model_comparison.png"), p3,
       width = 10, height = 6, dpi = 300)

# ── Fig 4: AIC heatmap ──────────────────────────────────────────────────────
cat("Generating Fig 4: AIC model selection heatmap\n")

aic_heat <- model_types |>
  filter(!Species %in% c("Asian Elephant")) |>
  filter(Modnames %in% c("null", "p_effort", "p_julian_temp", "psi_elev",
                          "psi_climate", "psi_elev_climate",
                          "best_p_best_psi", "global")) |>
  mutate(
    model_label = case_when(
      Modnames == "null" ~ "Null",
      Modnames == "p_effort" ~ "p(effort)",
      Modnames == "p_julian_temp" ~ "p(julian+temp)",
      Modnames == "psi_elev" ~ "psi(elev)",
      Modnames == "psi_climate" ~ "psi(climate)",
      Modnames == "psi_elev_climate" ~ "psi(elev+climate)",
      Modnames == "best_p_best_psi" ~ "Best p + psi",
      Modnames == "global" ~ "Global",
      TRUE ~ Modnames
    ),
    dAIC_capped = pmin(Delta_AICc, 50)
  )

p4 <- ggplot(aic_heat, aes(x = model_label, y = Species, fill = dAIC_capped)) +
  geom_tile(colour = "white", linewidth = 0.5) +
  geom_text(aes(label = round(Delta_AICc, 1)), size = 3) +
  scale_fill_gradient2(low = "#2D6A4F", mid = "#F5F5F5", high = "#BC6C25",
                       midpoint = 10, name = expression(Delta * "AICc"),
                       limits = c(0, 50)) +
  labs(x = NULL, y = NULL) +
  theme(
    axis.text.x = element_text(angle = 45, hjust = 1),
    panel.grid = element_blank()
  )
ggsave(file.path(fig_dir, "fig4_aic_heatmap.png"), p4,
       width = 10, height = 5, dpi = 300)

# ── Fig S1: GOF c-hat summary ───────────────────────────────────────────────
cat("Generating Fig S1: Goodness-of-fit\n")

gof_plot <- gof |> filter(Species != "Human")

pS1 <- ggplot(gof_plot, aes(x = Species, y = Chat)) +
  geom_point(size = 4, colour = "#2D6A4F") +
  geom_hline(yintercept = 1, linetype = "dashed", colour = "grey50") +
  geom_text(aes(label = paste0("p = ", round(GOF_pvalue, 3))),
            vjust = -1.2, size = 3.5) +
  labs(
    x = NULL,
    y = expression(hat(c) ~ "(variance inflation factor)"),
    title = NULL
  ) +
  coord_cartesian(ylim = c(0.9, 1.1)) +
  theme(panel.grid.minor = element_blank())
ggsave(file.path(fig_dir, "figS1_goodness_of_fit.png"), pS1,
       width = 7, height = 5, dpi = 300)

# ── Fig S2: Climate covariate maps ──────────────────────────────────────────
cat("Generating Fig S2: Climate maps\n")

clim_stations <- stations |>
  left_join(bioclim, by = "station") |>
  filter(!is.na(bio1))

clim_sf <- st_as_sf(clim_stations, coords = c("longitude", "latitude"), crs = 4326)

p_bio1 <- ggplot() +
  geom_sf(data = aoi, fill = "grey95", colour = "grey40") +
  geom_sf(data = clim_sf, aes(colour = bio1), size = 2) +
  scale_colour_viridis_c(option = "magma", name = "Bio1\n(\u00b0C)") +
  labs(title = "Mean annual temperature") +
  theme(legend.position = "right", axis.text = element_blank(), axis.ticks = element_blank())

p_bio12 <- ggplot() +
  geom_sf(data = aoi, fill = "grey95", colour = "grey40") +
  geom_sf(data = clim_sf, aes(colour = bio12), size = 2) +
  scale_colour_viridis_c(option = "mako", name = "Bio12\n(mm)") +
  labs(title = "Annual precipitation") +
  theme(legend.position = "right", axis.text = element_blank(), axis.ticks = element_blank())

# Elevation map
p_elev <- ggplot() +
  geom_sf(data = aoi, fill = "grey95", colour = "grey40") +
  geom_sf(data = clim_sf, aes(colour = elevation_m), size = 2) +
  scale_colour_viridis_c(option = "cividis", name = "Elevation\n(m)") +
  labs(title = "Elevation") +
  theme(legend.position = "right", axis.text = element_blank(), axis.ticks = element_blank())

p_bio15 <- ggplot() +
  geom_sf(data = aoi, fill = "grey95", colour = "grey40") +
  geom_sf(data = clim_sf, aes(colour = bio15), size = 2) +
  scale_colour_viridis_c(option = "rocket", name = "Bio15\n(CV)") +
  labs(title = "Precipitation seasonality") +
  theme(legend.position = "right", axis.text = element_blank(), axis.ticks = element_blank())

library(patchwork)
pS2 <- (p_elev | p_bio1) / (p_bio12 | p_bio15) +
  plot_annotation(tag_levels = "a")
ggsave(file.path(fig_dir, "figS2_covariate_maps.png"), pS2,
       width = 12, height = 10, dpi = 300)

# ── Fig S3: Detection probability vs trap nights ────────────────────────────
cat("Generating Fig S3: Detection vs effort\n")

det_data <- stations |>
  select(station, trap_nights, species_richness, wildlife_RAI) |>
  filter(!is.na(trap_nights))

pS3 <- ggplot(det_data, aes(x = trap_nights, y = species_richness)) +
  geom_point(alpha = 0.6, colour = "#2D6A4F") +
  geom_smooth(method = "loess", colour = "#BC6C25", fill = "#BC6C25", alpha = 0.2) +
  labs(
    x = "Trap-nights",
    y = "Observed species richness"
  ) +
  theme(panel.grid.minor = element_blank())
ggsave(file.path(fig_dir, "figS3_detection_effort.png"), pS3,
       width = 7, height = 5, dpi = 300)

cat("All figures generated successfully.\n")
