################################################################################
# SPATIAL DISTURBANCE — Six integrated analyses
#   1. Shared prep (data loading, spatial layers, distances)
#   2. Human disturbance gradient (distance-to-road / distance-to-building)
#   3. Distance-to-water analysis (ungulate association)
#   4. Riparian corridor analysis (richness inside vs outside 500 m buffer)
#   5. Road crossing hotspots (near-road conflict species mapping)
#   6. Conflict risk map (megafauna × human pressure z-score composite)
################################################################################

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(lubridate)
  library(ggplot2)
  library(viridis)
  library(scales)
  library(sf)
})

# Reassert dplyr verbs — sf/terra mask select/filter
select <- dplyr::select
filter <- dplyr::filter
mutate <- dplyr::mutate
arrange <- dplyr::arrange
summarise <- dplyr::summarise
group_by <- dplyr::group_by
ungroup <- dplyr::ungroup
left_join <- dplyr::left_join
rename <- dplyr::rename

set.seed(42)

theme_set(
  theme_bw(base_size = 12) +
    theme(
      plot.title       = element_text(size = 14, face = "bold"),
      plot.subtitle    = element_text(size = 10, color = "grey40"),
      axis.title       = element_text(size = 11, face = "bold"),
      axis.text        = element_text(size = 9, color = "black"),
      legend.title     = element_text(size = 10, face = "bold"),
      legend.text      = element_text(size = 9),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(color = "grey88", linewidth = 0.35),
      strip.background = element_rect(fill = "grey95", color = "grey75"),
      strip.text       = element_text(size = 9, face = "bold"),
      plot.margin      = ggplot2::margin(8, 8, 8, 8)
    )
)

EXCL_HUMAN <- c("Human", "human", "HUMAN")

out_dir <- file.path(cfg$paths$results_dir, "spatial_disturbance")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

cat("=== 20: SPATIAL DISTURBANCE ===\n")

# ==============================================================================
# SECTION 1 — DATA LOADING AND SHARED PREPARATION
# ==============================================================================

# Helper functions (inline copies from 12_extended_analytics.R patterns)
to_date_flexible <- function(x) {
  x_chr <- as.character(x)
  out <- rep(as.Date(NA), length(x_chr))
  as_num <- suppressWarnings(as.numeric(x_chr))
  is_excel <- !is.na(as_num) & as_num > 1000 & as_num < 100000
  out[is_excel] <- as.Date(as_num[is_excel], origin = "1899-12-30")
  non_excel <- !is_excel
  if (any(non_excel)) {
    out[non_excel] <- as.Date(suppressWarnings(ymd(x_chr[non_excel], quiet = TRUE)))
  }
  out
}

to_posix <- function(x) {
  p <- suppressWarnings(ymd_hms(x, quiet = TRUE, tz = "UTC"))
  if (all(is.na(p))) p <- suppressWarnings(as.POSIXct(x, tz = "UTC"))
  p
}

# Load canonical data
dat_raw <- read_csv(cfg$paths$cleaned_data_file, show_col_types = FALSE)

# Load species lookup
lookup_path <- file.path(cfg$paths$interim_dir, "species_lookup.csv")
lookup <- read_csv(lookup_path, show_col_types = FALSE)
lookup_unique <- lookup %>% distinct(raw_name, .keep_all = TRUE)
canon_map <- setNames(lookup_unique$canonical_name, lookup_unique$raw_name)
guild_map <- setNames(lookup_unique$functional_group, lookup_unique$raw_name)

# Parse datetime + canonical species on ALL data (including humans for human_RAI)
dat_all <- dat_raw %>%
  mutate(
    dt          = to_posix(DateTimeOriginal),
    hour_dec    = hour(dt) + minute(dt) / 60,
    time_rad    = (hour_dec / 24) * 2 * pi,
    Species_can = coalesce(canon_map[Species], Species),
    guild       = coalesce(guild_map[Species], "Unknown")
  )

# Exclude humans for wildlife analyses
dat <- dat_all %>% filter(!Species %in% EXCL_HUMAN)

# Trap-nights per station (date-swap correction)
station_effort <- dat_all %>%
  distinct(station, setup_date, retrieval_date, latitude, longitude) %>%
  mutate(
    setup_dt        = to_date_flexible(setup_date),
    retrieval_dt    = to_date_flexible(retrieval_date),
    setup_final     = pmin(setup_dt, retrieval_dt, na.rm = TRUE),
    retrieval_final = pmax(setup_dt, retrieval_dt, na.rm = TRUE),
    trap_nights     = pmax(as.numeric(retrieval_final - setup_final), 1)
  ) %>%
  select(station, latitude, longitude, setup_final, retrieval_final, trap_nights)

# Independent detections (20-min threshold) — wildlife only
dat_indep <- dat %>%
  arrange(station, Species_can, dt) %>%
  group_by(station, Species_can) %>%
  mutate(
    dt_lag      = lag(dt),
    delta_mins  = as.numeric(difftime(dt, dt_lag, units = "mins")),
    independent = is.na(delta_mins) | delta_mins >= 20
  ) %>%
  ungroup() %>%
  filter(independent)

cat(sprintf(
  "[20] Independent detections (20-min threshold): %d / %d raw\n",
  nrow(dat_indep), nrow(dat)
))

# RAI per station per species
det_long <- dat_indep %>%
  count(station, Species_can, name = "detections") %>%
  left_join(station_effort %>% select(station, trap_nights), by = "station") %>%
  filter(!is.na(trap_nights)) %>%
  mutate(RAI = detections / trap_nights * 100)

# Human RAI per station (from ALL data including humans, separate 20-min filter)
human_rai_tbl <- dat_all %>%
  filter(Species %in% EXCL_HUMAN) %>%
  arrange(station, dt) %>%
  group_by(station) %>%
  mutate(
    dt_lag      = lag(dt),
    delta_mins  = as.numeric(difftime(dt, dt_lag, units = "mins")),
    independent = is.na(delta_mins) | delta_mins >= 20
  ) %>%
  ungroup() %>%
  filter(independent) %>%
  count(station, name = "human_detections") %>%
  left_join(station_effort %>% select(station, trap_nights), by = "station") %>%
  filter(!is.na(trap_nights)) %>%
  mutate(human_RAI = human_detections / trap_nights * 100) %>%
  select(station, human_RAI)

# Wildlife RAI per station (non-human total)
wildlife_rai_tbl <- det_long %>%
  group_by(station) %>%
  summarise(wildlife_RAI = sum(RAI, na.rm = TRUE), .groups = "drop")

# Tiger RAI per station
tiger_rai_tbl <- det_long %>%
  filter(Species_can == "Tiger") %>%
  select(station, tiger_RAI = RAI)

# Elephant RAI per station
elephant_rai_tbl <- det_long %>%
  filter(Species_can == "Asian Elephant") %>%
  group_by(station) %>%
  summarise(elephant_RAI = sum(RAI, na.rm = TRUE), .groups = "drop")

# Build station-level summary
station_rai <- station_effort %>%
  select(station, latitude, longitude, trap_nights) %>%
  left_join(human_rai_tbl, by = "station") %>%
  left_join(wildlife_rai_tbl, by = "station") %>%
  left_join(tiger_rai_tbl, by = "station") %>%
  left_join(elephant_rai_tbl, by = "station") %>%
  mutate(across(
    c(human_RAI, wildlife_RAI, tiger_RAI, elephant_RAI),
    ~ coalesce(.x, 0)
  ))

# Build station sf object
stations_sf <- station_rai %>%
  filter(!is.na(latitude), !is.na(longitude)) %>%
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326, remove = FALSE)

# Load GeoPackage layers
gpkg_path <- file.path(cfg$paths$data_dir, "01_external", "spatial_data.gpkg")
if (!file.exists(gpkg_path)) {
  stop(sprintf("GeoPackage not found: %s", gpkg_path))
}

road_net  <- st_read(gpkg_path, layer = "road_network",       quiet = TRUE) %>% st_zm()
buildings <- st_read(gpkg_path, layer = "building_footprints", quiet = TRUE) %>% st_zm()
water_src <- st_read(gpkg_path, layer = "water_sources",       quiet = TRUE) %>% st_zm()
streams   <- st_read(gpkg_path, layer = "streams",             quiet = TRUE) %>% st_zm()
rivers    <- st_read(gpkg_path, layer = "major_rivers",        quiet = TRUE) %>% st_zm()

# Transform all layers + stations to UTM 46N for distance in metres
stn_utm       <- st_transform(stations_sf, 32646)
road_utm      <- st_transform(road_net,    32646)
bldg_utm      <- st_transform(buildings,   32646)
water_src_utm <- st_transform(water_src,   32646)
streams_utm   <- st_transform(streams,     32646)
rivers_utm    <- st_transform(rivers,      32646)

# Helper: memory-efficient minimum distance using st_nearest_feature()
# Avoids materialising huge N×M distance matrices that cause segfaults
min_dist_to <- function(pts, target) {
  nearest_idx <- st_nearest_feature(pts, target)
  as.numeric(st_distance(pts, target[nearest_idx, ], by_element = TRUE))
}

# Canonical species → guild map (guild_map is keyed by raw names; this is keyed
# by canonical names so it works with Species_can throughout)
canon_guild_map <- dat_indep %>%
  distinct(Species_can, guild) %>%
  { setNames(.$guild, .$Species_can) }

cat(sprintf(
  "[20] Shared prep complete: %d stations, %d canonical species\n",
  nrow(station_rai), n_distinct(dat_indep$Species_can)
))

# ==============================================================================
# SECTION 2 — HUMAN DISTURBANCE GRADIENT
# ==============================================================================
tryCatch(
  {
    cat("\n[20] Section 2: Human disturbance gradient...\n")

    # Distance to nearest road (memory-efficient)
    dist_road_m <- min_dist_to(stn_utm, road_utm)

    # Distance to nearest building (143K features — must avoid full matrix)
    dist_building_m <- min_dist_to(stn_utm, bldg_utm)

    # Add distances to station RAI table
    stn_metrics <- station_rai %>%
      filter(station %in% stations_sf$station) %>%
      mutate(
        dist_road_m     = dist_road_m,
        dist_building_m = dist_building_m
      )

    write_csv(stn_metrics %>% select(
      station,
      lat = latitude, lon = longitude,
      dist_road_m, dist_building_m, human_RAI, wildlife_RAI,
      tiger_RAI, elephant_RAI, trap_nights
    ), file.path(out_dir, "station_disturbance_metrics.csv"))

    cat("[20]   Saved: station_disturbance_metrics.csv\n")

    # --- Plot 1: dist_road_m vs wildlife_RAI coloured by guild, facet_wrap ---
    guild_rai_long <- det_long %>%
      mutate(guild = coalesce(canon_guild_map[Species_can], "Unknown")) %>%
      filter(!guild %in% c("Human", "Domestic", "Unknown")) %>%
      group_by(station, guild) %>%
      summarise(guild_RAI = sum(RAI, na.rm = TRUE), .groups = "drop") %>%
      left_join(stn_metrics %>% select(station, dist_road_m), by = "station") %>%
      filter(!is.na(dist_road_m))

    p_road <- ggplot(
      guild_rai_long,
      aes(x = dist_road_m, y = log1p(guild_RAI), color = guild)
    ) +
      geom_point(alpha = 0.7, size = 2) +
      geom_smooth(
        method = "lm", se = TRUE, alpha = 0.15, linewidth = 0.9,
        formula = y ~ x
      ) +
      facet_wrap(~guild, scales = "free_y") +
      scale_color_viridis_d(option = "turbo", name = "Guild") +
      labs(
        title    = "Wildlife RAI vs Distance to Nearest Road",
        subtitle = "log1p(RAI) by guild; LM smooth with 95% CI",
        x        = "Distance to Nearest Road (m)",
        y        = "log1p(Guild RAI)"
      ) +
      theme(legend.position = "bottom")

    ggsave(file.path(out_dir, "disturbance_gradient_road.png"),
      p_road,
      width = 12, height = 8, dpi = 300
    )

    # --- Plot 2: dist_building_m vs tiger & elephant RAI ---
    mega_plot <- stn_metrics %>%
      filter(!is.na(dist_building_m)) %>%
      select(station, dist_building_m, tiger_RAI, elephant_RAI) %>%
      pivot_longer(
        cols = c(tiger_RAI, elephant_RAI),
        names_to = "species", values_to = "RAI"
      ) %>%
      mutate(species = case_when(
        species == "tiger_RAI" ~ "Tiger",
        species == "elephant_RAI" ~ "Asian Elephant",
        TRUE ~ species
      ))

    p_bldg <- ggplot(mega_plot, aes(
      x = dist_building_m, y = log1p(RAI),
      color = species
    )) +
      geom_point(alpha = 0.7, size = 2) +
      geom_smooth(
        method = "lm", se = TRUE, alpha = 0.15, linewidth = 0.9,
        formula = y ~ x
      ) +
      scale_color_manual(
        name   = "Species",
        values = c("Tiger" = "darkorange2", "Asian Elephant" = "steelblue4")
      ) +
      labs(
        title    = "Megafauna RAI vs Distance to Nearest Building",
        subtitle = "Tiger and Asian Elephant; LM smooth with 95% CI",
        x        = "Distance to Nearest Building (m)",
        y        = "log1p(RAI)"
      ) +
      theme(legend.position = "bottom")

    ggsave(file.path(out_dir, "disturbance_building_megafauna.png"),
      p_bldg,
      width = 8, height = 6, dpi = 300
    )

    cat("[20]   Saved: disturbance_gradient_road.png + disturbance_building_megafauna.png\n")
  },
  error = function(e) {
    message(sprintf("[20] Section 2 ERROR: %s", conditionMessage(e)))
  }
)

# ==============================================================================
# SECTION 3 — DISTANCE-TO-WATER ANALYSIS
# ==============================================================================
tryCatch(
  {
    cat("\n[20] Section 3: Distance-to-water analysis...\n")

    # Merge streams + rivers in UTM
    water_lines <- bind_rows(streams_utm, rivers_utm)

    # Distance to nearest waterline (memory-efficient)
    dist_water_m <- min_dist_to(stn_utm, water_lines)

    # Distance to nearest water source point
    dist_source_m <- min_dist_to(stn_utm, water_src_utm)

    # Ungulate species (canonical names)
    ungulate_sp <- c("Sambar", "Barking Deer", "Gaur", "Wild Boar", "Himalayan Serow")

    ungulate_rai <- det_long %>%
      filter(Species_can %in% ungulate_sp) %>%
      group_by(station) %>%
      summarise(ungulate_RAI = sum(RAI, na.rm = TRUE), .groups = "drop")

    # Build water distance table
    stn_water <- station_rai %>%
      filter(station %in% stations_sf$station) %>%
      mutate(
        dist_water_m  = dist_water_m,
        dist_source_m = dist_source_m
      ) %>%
      left_join(ungulate_rai, by = "station") %>%
      mutate(ungulate_RAI = coalesce(ungulate_RAI, 0))

    write_csv(stn_water %>% select(
      station, latitude, longitude, dist_water_m, dist_source_m,
      ungulate_RAI, wildlife_RAI, trap_nights
    ), file.path(out_dir, "station_water_distance.csv"))

    cat("[20]   Saved: station_water_distance.csv\n")

    # --- Scatter: dist_water_m vs ungulate_RAI ---
    ct_water <- tryCatch(
      cor.test(stn_water$dist_water_m, log1p(stn_water$ungulate_RAI),
        method = "pearson"
      ),
      error = function(e) NULL
    )
    cor_label <- if (!is.null(ct_water)) {
      sprintf(
        "r = %.2f, p = %.3f (n = %d)", ct_water$estimate, ct_water$p.value,
        nrow(stn_water)
      )
    } else {
      sprintf("n = %d stations", nrow(stn_water))
    }

    p_water_scatter <- ggplot(
      stn_water,
      aes(x = dist_water_m, y = log1p(ungulate_RAI))
    ) +
      geom_point(alpha = 0.7, size = 2.5, color = "steelblue4") +
      geom_smooth(
        method = "lm", se = TRUE, color = "firebrick",
        fill = "firebrick", alpha = 0.15, linewidth = 0.9,
        formula = y ~ x
      ) +
      annotate("text",
        x = Inf, y = -Inf, hjust = 1.05, vjust = -0.5,
        label = cor_label, size = 3.4, color = "grey30"
      ) +
      labs(
        title    = "Ungulate RAI vs Distance to Nearest Water",
        subtitle = "Sambar, Barking Deer, Gaur, Wild Boar, Serow; log1p-transformed RAI",
        x        = "Distance to Nearest Water (m)",
        y        = "log1p(Ungulate RAI)"
      )

    ggsave(file.path(out_dir, "water_distance_ungulate_scatter.png"),
      p_water_scatter,
      width = 8, height = 6, dpi = 300
    )

    # --- Boxplot: ungulate_RAI by distance bin ---
    stn_water <- stn_water %>%
      mutate(dist_bin = cut(dist_water_m,
        breaks = c(0, 500, 1000, 2000, Inf),
        labels = c("0-500m", "500-1km", "1-2km", ">2km"),
        include.lowest = TRUE
      ))

    p_water_box <- ggplot(stn_water, aes(
      x = dist_bin, y = ungulate_RAI,
      fill = dist_bin
    )) +
      geom_boxplot(alpha = 0.7, show.legend = FALSE, outlier.alpha = 0.5) +
      scale_fill_viridis_d(option = "mako", begin = 0.2, end = 0.8) +
      labs(
        title    = "Ungulate RAI by Distance-to-Water Bin",
        subtitle = "Sambar + Barking Deer + Gaur + Wild Boar + Serow",
        x        = "Distance to Nearest Water",
        y        = "Ungulate RAI (det / 100 TN)"
      )

    ggsave(file.path(out_dir, "water_distance_boxplot.png"),
      p_water_box,
      width = 8, height = 6, dpi = 300
    )

    cat("[20]   Saved: water_distance_ungulate_scatter.png + water_distance_boxplot.png\n")
  },
  error = function(e) {
    message(sprintf("[20] Section 3 ERROR: %s", conditionMessage(e)))
  }
)

# ==============================================================================
# SECTION 4 — RIPARIAN CORRIDOR ANALYSIS
# ==============================================================================
tryCatch(
  {
    cat("\n[20] Section 4: Riparian corridor analysis...\n")

    # Classify stations by nearest-distance to water lines (avoids OOM st_union + st_buffer)
    water_lines_utm <- bind_rows(streams_utm, rivers_utm)
    dist_to_waterline_m <- min_dist_to(stn_utm, water_lines_utm)
    in_riparian <- dist_to_waterline_m < 500

    # Species richness per station
    stn_richness <- dat_indep %>%
      group_by(station) %>%
      summarise(species_richness = n_distinct(Species_can), .groups = "drop")

    stations_rip <- station_rai %>%
      filter(station %in% stations_sf$station) %>%
      mutate(in_riparian = in_riparian) %>%
      left_join(stn_richness, by = "station") %>%
      mutate(species_richness = coalesce(species_richness, 0L))

    # Wilcoxon test on wildlife_RAI
    rip_in <- stations_rip %>%
      filter(in_riparian) %>%
      pull(wildlife_RAI)
    rip_out <- stations_rip %>%
      filter(!in_riparian) %>%
      pull(wildlife_RAI)

    wt <- tryCatch(
      wilcox.test(rip_in, rip_out),
      error = function(e) list(statistic = NA, p.value = NA)
    )

    rip_label <- sprintf(
      "Wilcoxon W = %.0f, p = %.4f (In: n=%d, Out: n=%d)",
      wt$statistic, wt$p.value,
      sum(stations_rip$in_riparian),
      sum(!stations_rip$in_riparian)
    )

    p_rip <- ggplot(
      stations_rip,
      aes(
        x = factor(in_riparian, labels = c("Outside", "Inside")),
        y = wildlife_RAI,
        fill = factor(in_riparian, labels = c("Outside", "Inside"))
      )
    ) +
      geom_boxplot(alpha = 0.7, show.legend = FALSE, outlier.alpha = 0.5) +
      scale_fill_manual(values = c("Outside" = "sandybrown", "Inside" = "dodgerblue3")) +
      labs(
        title    = "Wildlife RAI: Inside vs Outside Riparian Buffer (500 m)",
        subtitle = rip_label,
        x        = "Riparian Zone",
        y        = "Wildlife RAI (det / 100 TN)"
      )

    ggsave(file.path(out_dir, "riparian_corridor_richness.png"),
      p_rip,
      width = 8, height = 6, dpi = 300
    )

    cat(sprintf(
      "[20]   Riparian: %d inside, %d outside\n",
      sum(stations_rip$in_riparian), sum(!stations_rip$in_riparian)
    ))
    cat("[20]   Saved: riparian_corridor_richness.png\n")
  },
  error = function(e) {
    message(sprintf("[20] Section 4 ERROR: %s", conditionMessage(e)))
  }
)

# ==============================================================================
# SECTION 5 — ROAD CROSSING HOTSPOTS
# ==============================================================================
tryCatch(
  {
    cat("\n[20] Section 5: Road crossing hotspots...\n")

    # Recompute distance to road (in case Section 2 failed)
    if (!exists("stn_metrics") || !"dist_road_m" %in% names(stn_metrics)) {
      dist_road_m_vec <- min_dist_to(stn_utm, road_utm)
      stn_metrics <- station_rai %>%
        filter(station %in% stations_sf$station) %>%
        mutate(dist_road_m = dist_road_m_vec)
    }

    # Flag near-road stations
    stn_metrics <- stn_metrics %>%
      mutate(near_road = dist_road_m < 500)

    # Near-road stations with conflict species RAI
    near_road_stns <- stn_metrics %>%
      filter(near_road) %>%
      mutate(conflict_species_RAI = tiger_RAI + elephant_RAI) %>%
      left_join(
        dat_indep %>% count(station, name = "total_detections"),
        by = "station"
      ) %>%
      mutate(total_detections = coalesce(total_detections, 0L)) %>%
      arrange(desc(conflict_species_RAI))

    write_csv(near_road_stns %>% select(
      station, latitude, longitude, dist_road_m, tiger_RAI, elephant_RAI,
      conflict_species_RAI, total_detections, trap_nights
    ), file.path(out_dir, "road_crossing_stations.csv"))

    # Build sf for plotting
    near_road_sf <- near_road_stns %>%
      filter(!is.na(latitude), !is.na(longitude)) %>%
      st_as_sf(coords = c("longitude", "latitude"), crs = 4326)

    # Load AOI
    aoi <- st_read(gpkg_path, layer = "study_area", quiet = TRUE) %>%
      st_union() %>%
      st_transform(4326)

    p_hotspot <- ggplot() +
      geom_sf(data = aoi, fill = NA, color = "black", linewidth = 1.0) +
      geom_sf(
        data = near_road_sf,
        aes(color = conflict_species_RAI, size = total_detections),
        alpha = 0.8
      ) +
      scale_color_viridis_c(option = "inferno", name = "Conflict\nSpecies RAI") +
      scale_size_continuous(name = "Total\nDetections", range = c(1.5, 6)) +
      labs(
        title = "Road Crossing Hotspots \u2014 Near-Road Stations (<500 m)",
        subtitle = sprintf(
          "Conflict species RAI = Tiger + Elephant; %d stations within 500 m of road",
          nrow(near_road_stns)
        )
      ) +
      theme(legend.position = "right")

    ggsave(file.path(out_dir, "road_crossing_hotspots.png"),
      p_hotspot,
      width = 10, height = 8, dpi = 300
    )

    cat(sprintf(
      "[20]   Near-road stations (<500 m): %d of %d\n",
      nrow(near_road_stns), nrow(stn_metrics)
    ))
    cat("[20]   Saved: road_crossing_stations.csv + road_crossing_hotspots.png\n")
  },
  error = function(e) {
    message(sprintf("[20] Section 5 ERROR: %s", conditionMessage(e)))
  }
)

# ==============================================================================
# SECTION 6 — CONFLICT RISK MAP
# ==============================================================================
tryCatch(
  {
    cat("\n[20] Section 6: Conflict risk map...\n")

    # Recompute distances if needed
    if (!exists("stn_metrics") || !"dist_building_m" %in% names(stn_metrics)) {
      dist_road_m_vec <- min_dist_to(stn_utm, road_utm)
      dist_building_m_vec <- min_dist_to(stn_utm, bldg_utm)
      stn_metrics <- station_rai %>%
        filter(station %in% stations_sf$station) %>%
        mutate(
          dist_road_m     = dist_road_m_vec,
          dist_building_m = dist_building_m_vec
        )
    }

    # Conflict and human pressure scores
    conflict_tbl <- stn_metrics %>%
      mutate(
        conflict_score       = tiger_RAI + elephant_RAI,
        human_pressure_score = human_RAI + (1000 / (dist_building_m + 1)),
        conflict_z           = as.numeric(scale(conflict_score)),
        human_z              = as.numeric(scale(human_pressure_score)),
        conflict_risk        = conflict_z + human_z
      )

    write_csv(conflict_tbl %>% select(
      station, latitude, longitude, tiger_RAI, elephant_RAI,
      conflict_score, human_RAI, dist_building_m, human_pressure_score,
      conflict_risk, trap_nights
    ), file.path(out_dir, "conflict_risk_scores.csv"))

    # Build sf for plotting
    conflict_sf <- conflict_tbl %>%
      filter(!is.na(latitude), !is.na(longitude)) %>%
      st_as_sf(coords = c("longitude", "latitude"), crs = 4326)

    # Load AOI
    aoi <- st_read(gpkg_path, layer = "study_area", quiet = TRUE) %>%
      st_union() %>%
      st_transform(4326)

    p_conflict <- ggplot() +
      geom_sf(data = aoi, fill = NA, color = "black", linewidth = 1.2) +
      geom_sf(
        data = conflict_sf,
        aes(color = conflict_risk), size = 3, alpha = 0.85
      ) +
      scale_color_viridis_c(option = "inferno", name = "Conflict\nRisk Score") +
      labs(
        title    = "Human\u2013Wildlife Conflict Risk Map",
        subtitle = "Risk = z(Tiger + Elephant RAI) + z(Human RAI + Building Proximity)\nHigher values = greater overlap of megafauna activity and human presence"
      ) +
      theme(legend.position = "right")

    ggsave(file.path(out_dir, "conflict_risk_map.png"),
      p_conflict,
      width = 10, height = 8, dpi = 300
    )

    cat("[20]   Saved: conflict_risk_scores.csv + conflict_risk_map.png\n")
  },
  error = function(e) {
    message(sprintf("[20] Section 6 ERROR: %s", conditionMessage(e)))
  }
)

cat("\n=== 20: SPATIAL DISTURBANCE COMPLETE ===\n")
cat(sprintf("Outputs written to: %s\n", out_dir))
