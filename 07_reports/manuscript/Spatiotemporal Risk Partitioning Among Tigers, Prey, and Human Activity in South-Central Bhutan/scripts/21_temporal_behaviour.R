################################################################################
# TEMPORAL BEHAVIOUR — Five integrated analyses
#   1. Shared prep (data loading, time parsing, tiger station classification)
#   2. Conditional diel activity (tiger-present vs tiger-absent stations)
#   3. Moon phase effect on nocturnal species
#   4. Monsoon vs dry season community shift
#   5. Diel guild partitioning (carnivore/ungulate/primate/bird overlays)
################################################################################

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(lubridate)
  library(ggplot2)
  library(viridis)
  library(patchwork)
  library(scales)
  library(overlap)
  library(vegan)
})

# Reassert dplyr verbs — sf/terra mask select/filter
select    <- dplyr::select
filter    <- dplyr::filter
mutate    <- dplyr::mutate
arrange   <- dplyr::arrange
summarise <- dplyr::summarise
group_by  <- dplyr::group_by
ungroup   <- dplyr::ungroup
left_join <- dplyr::left_join
rename    <- dplyr::rename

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

out_dir <- file.path(cfg$paths$results_dir, "temporal_behaviour")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

cat("=== 21: TEMPORAL BEHAVIOUR ===\n")

# ==============================================================================
# SECTION 1 — DATA LOADING AND SHARED PREPARATION
# ==============================================================================

# Helper functions
to_date_flexible <- function(x) {
  x_chr <- as.character(x)
  out   <- rep(as.Date(NA), length(x_chr))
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

# Exclude humans, parse datetime, add canonical species + guild
dat <- dat_raw %>%
  filter(!Species %in% EXCL_HUMAN) %>%
  mutate(
    dt          = to_posix(DateTimeOriginal),
    hour_dec    = hour(dt) + minute(dt) / 60,
    time_rad    = (hour_dec / 24) * 2 * pi,
    month_num   = month(dt),
    month_lbl   = month(dt, label = TRUE, abbr = TRUE),
    Date_parsed = as.Date(dt),
    Species_can = coalesce(canon_map[Species], Species),
    guild       = coalesce(guild_map[Species], "Unknown")
  )

# Trap-nights per station
station_effort <- dat %>%
  distinct(station, setup_date, retrieval_date, latitude, longitude) %>%
  mutate(
    setup_dt        = to_date_flexible(setup_date),
    retrieval_dt    = to_date_flexible(retrieval_date),
    setup_final     = pmin(setup_dt, retrieval_dt, na.rm = TRUE),
    retrieval_final = pmax(setup_dt, retrieval_dt, na.rm = TRUE),
    trap_nights     = pmax(as.numeric(retrieval_final - setup_final), 1)
  ) %>%
  select(station, latitude, longitude, setup_final, retrieval_final, trap_nights)

# Independent detections (20-min threshold)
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

cat(sprintf("[21] Independent detections (20-min threshold): %d / %d raw\n",
  nrow(dat_indep), nrow(dat)))

# RAI per station per species
det_long <- dat_indep %>%
  count(station, Species_can, name = "detections") %>%
  left_join(station_effort %>% select(station, trap_nights), by = "station") %>%
  filter(!is.na(trap_nights)) %>%
  mutate(RAI = detections / trap_nights * 100)

# Classify stations: tiger_stations = stations with any Tiger detection
tiger_stations <- dat_indep %>%
  filter(Species_can == "Tiger") %>%
  distinct(station) %>%
  pull(station)

non_tiger_stations <- setdiff(unique(dat_indep$station), tiger_stations)

cat(sprintf("[21] Tiger stations: %d, Non-tiger stations: %d\n",
  length(tiger_stations), length(non_tiger_stations)))

cat(sprintf("[21] Shared prep complete: %d stations, %d canonical species\n",
  nrow(station_effort), n_distinct(dat_indep$Species_can)))

# ==============================================================================
# SECTION 2 — CONDITIONAL DIEL ACTIVITY (tiger-present vs absent)
# ==============================================================================
tryCatch({
  cat("\n[21] Section 2: Conditional diel activity...\n")

  focal_species <- c("Common Leopard", "Dhole", "Barking Deer", "Sambar", "Gaur")

  # For each focal species: compute Dhat4 overlap between tiger-present vs absent
  overlap_results <- list()

  for (sp in focal_species) {
    rad_present <- dat_indep %>%
      filter(Species_can == sp, station %in% tiger_stations) %>%
      pull(time_rad)
    rad_absent <- dat_indep %>%
      filter(Species_can == sp, station %in% non_tiger_stations) %>%
      pull(time_rad)

    n_present_stn <- n_distinct(dat_indep$station[dat_indep$Species_can == sp &
                                                    dat_indep$station %in% tiger_stations])
    n_absent_stn  <- n_distinct(dat_indep$station[dat_indep$Species_can == sp &
                                                    dat_indep$station %in% non_tiger_stations])

    if (length(rad_present) < 10 || length(rad_absent) < 10) {
      cat(sprintf("[21]   %s: skipped (present=%d, absent=%d detections)\n",
                  sp, length(rad_present), length(rad_absent)))
      overlap_results[[sp]] <- data.frame(
        species = sp,
        n_present_stations = n_present_stn,
        n_absent_stations  = n_absent_stn,
        n_det_present = length(rad_present),
        n_det_absent  = length(rad_absent),
        Dhat4 = NA_real_,
        interpretation = "insufficient data",
        stringsAsFactors = FALSE
      )
      next
    }

    dhat4_val <- tryCatch(
      overlapEst(rad_present, rad_absent, type = "Dhat4")["Dhat4"],
      error = function(e) NA_real_
    )

    interp <- if (is.na(dhat4_val)) {
      "computation failed"
    } else if (dhat4_val > 0.85) {
      "high overlap — similar activity"
    } else if (dhat4_val > 0.65) {
      "moderate overlap — some temporal shift"
    } else {
      "low overlap — substantial temporal shift"
    }

    overlap_results[[sp]] <- data.frame(
      species = sp,
      n_present_stations = n_present_stn,
      n_absent_stations  = n_absent_stn,
      n_det_present = length(rad_present),
      n_det_absent  = length(rad_absent),
      Dhat4 = as.numeric(dhat4_val),
      interpretation = interp,
      stringsAsFactors = FALSE
    )

    cat(sprintf("[21]   %s: Dhat4 = %.3f (%s)\n", sp,
                if (is.na(dhat4_val)) NA_real_ else dhat4_val, interp))
  }

  overlap_tbl <- bind_rows(overlap_results)
  write_csv(overlap_tbl, file.path(out_dir, "conditional_diel_overlap_table.csv"))

  # --- Build KDE curves for ggplot ---
  kde_plots <- list()
  valid_sp <- overlap_tbl %>% filter(!is.na(Dhat4)) %>% pull(species)

  if (length(valid_sp) > 0) {
    all_kde_df <- list()

    for (sp in valid_sp) {
      rad_present <- dat_indep %>%
        filter(Species_can == sp, station %in% tiger_stations) %>%
        pull(time_rad)
      rad_absent <- dat_indep %>%
        filter(Species_can == sp, station %in% non_tiger_stations) %>%
        pull(time_rad)

      # Circular KDE
      x_seq <- seq(0, 2 * pi, length.out = 512)

      kde_present <- density(rad_present, bw = 0.5, from = 0, to = 2 * pi, n = 512)
      kde_absent  <- density(rad_absent,  bw = 0.5, from = 0, to = 2 * pi, n = 512)

      dhat4_val <- overlap_tbl %>% filter(species == sp) %>% pull(Dhat4)

      sp_kde <- data.frame(
        time = kde_present$x,
        present = kde_present$y,
        absent  = kde_absent$y,
        species = sp,
        Dhat4_label = sprintf("\u0394hat4 = %.3f", dhat4_val),
        stringsAsFactors = FALSE
      ) %>%
        mutate(
          overlap_y = pmin(present, absent),
          time_hours = time / (2 * pi) * 24
        )

      all_kde_df[[sp]] <- sp_kde
    }

    kde_df <- bind_rows(all_kde_df)

    # Convert to long format for plotting
    kde_long <- kde_df %>%
      pivot_longer(cols = c(present, absent),
                   names_to = "condition", values_to = "density_val") %>%
      mutate(condition = case_when(
        condition == "present" ~ "Tiger present",
        condition == "absent"  ~ "Tiger absent"
      ))

    p_diel <- ggplot() +
      # Night shading
      annotate("rect", xmin = 0, xmax = 6, ymin = -Inf, ymax = Inf,
               fill = "grey85", alpha = 0.4) +
      annotate("rect", xmin = 18, xmax = 24, ymin = -Inf, ymax = Inf,
               fill = "grey85", alpha = 0.4) +
      # Overlap ribbon
      geom_ribbon(data = kde_df,
                  aes(x = time_hours, ymin = 0, ymax = overlap_y),
                  fill = "grey60", alpha = 0.4) +
      # KDE lines
      geom_line(data = kde_long,
                aes(x = time_hours, y = density_val, color = condition),
                linewidth = 0.9) +
      # Dhat4 label
      geom_text(data = kde_df %>% distinct(species, Dhat4_label),
                aes(label = Dhat4_label),
                x = 12, y = Inf, vjust = 1.5, hjust = 0.5, size = 3.2,
                color = "grey30") +
      scale_color_manual(
        name   = "Condition",
        values = c("Tiger present" = "firebrick", "Tiger absent" = "steelblue4")
      ) +
      scale_x_continuous(
        breaks = c(0, 6, 12, 18, 24),
        labels = c("0:00", "6:00", "12:00", "18:00", "24:00")
      ) +
      facet_wrap(~ species, ncol = 2, scales = "free_y") +
      labs(
        title    = "Conditional Diel Activity: Tiger-Present vs Tiger-Absent Stations",
        subtitle = "Circular KDE (bw=0.5); grey = overlap area; shading = night hours",
        x        = "Time of Day",
        y        = "Density"
      ) +
      theme(legend.position = "bottom")

    ggsave(file.path(out_dir, "conditional_diel_activity.png"),
           p_diel, width = 14, height = 10, dpi = 300)

    cat("[21]   Saved: conditional_diel_activity.png\n")
  } else {
    cat("[21]   No species with sufficient data for KDE plots\n")
  }

  cat("[21]   Saved: conditional_diel_overlap_table.csv\n")

}, error = function(e) {
  message(sprintf("[21] Section 2 ERROR: %s", conditionMessage(e)))
})

# ==============================================================================
# SECTION 3 — MOON PHASE EFFECT
# ==============================================================================
tryCatch({
  cat("\n[21] Section 3: Moon phase effect...\n")

  # Compute lunar illumination using synodic approximation
  # Reference new moon: 2022-01-03
  dat_indep_moon <- dat_indep %>%
    filter(!is.na(Date_parsed)) %>%
    mutate(
      moon_age_days    = as.numeric(Date_parsed - as.Date("2022-01-03")) %% 29.53,
      moon_illumination = (1 - cos(2 * pi * moon_age_days / 29.53)) / 2
    )

  # Nocturnal species
  nocturnal_sp <- c("Common Leopard", "Dhole", "Leopard Cat", "Marbled Cat",
                    "Himalayan Palm Civet", "Large Indian Civet",
                    "Civet sp.", "Crab-eating Mongoose")

  # Filter to nocturnal detections (18:00-06:00) only
  noct_det <- dat_indep_moon %>%
    filter(Species_can %in% nocturnal_sp) %>%
    filter(hour_dec >= 18 | hour_dec < 6)

  # Bin by moon illumination quartile
  noct_det <- noct_det %>%
    mutate(moon_bin = cut(moon_illumination,
                          breaks = c(0, 0.25, 0.5, 0.75, 1.0),
                          labels = c("0-0.25", "0.25-0.5", "0.5-0.75", "0.75-1.0"),
                          include.lowest = TRUE))

  # Aggregate: nightly detection rate per species per moon bin
  # First get unique survey nights by station
  survey_nights <- dat_indep_moon %>%
    filter(!is.na(moon_illumination)) %>%
    distinct(station, Date_parsed, moon_illumination) %>%
    mutate(moon_bin = cut(moon_illumination,
                          breaks = c(0, 0.25, 0.5, 0.75, 1.0),
                          labels = c("0-0.25", "0.25-0.5", "0.5-0.75", "0.75-1.0"),
                          include.lowest = TRUE))

  nights_per_bin <- survey_nights %>%
    group_by(moon_bin) %>%
    summarise(n_nights = n_distinct(Date_parsed), .groups = "drop")

  # Nightly detection count per species per moon bin
  noct_by_moon <- noct_det %>%
    filter(!is.na(moon_bin)) %>%
    count(Species_can, moon_bin, name = "detections") %>%
    left_join(nights_per_bin, by = "moon_bin") %>%
    mutate(detection_rate = detections / n_nights)

  # Spearman correlation per species
  moon_cors <- list()
  for (sp in nocturnal_sp) {
    sp_data <- noct_det %>%
      filter(Species_can == sp, !is.na(moon_illumination))
    if (nrow(sp_data) < 5) next

    # Aggregate nightly detections
    nightly <- sp_data %>%
      count(Date_parsed, moon_illumination, name = "n_det")

    ct <- tryCatch(
      cor.test(nightly$moon_illumination, nightly$n_det, method = "spearman",
               exact = FALSE),
      error = function(e) NULL
    )

    if (!is.null(ct)) {
      moon_cors[[sp]] <- data.frame(
        species = sp,
        rho     = as.numeric(ct$estimate),
        p_value = ct$p.value,
        n_nights = nrow(nightly),
        stringsAsFactors = FALSE
      )
    }
  }

  moon_cor_tbl <- bind_rows(moon_cors)
  write_csv(moon_cor_tbl, file.path(out_dir, "moon_phase_correlation.csv"))

  # --- Plot: scatter of moon_illumination vs detection_rate per species ---
  # Use nightly aggregated data for plotting
  nightly_all <- noct_det %>%
    filter(!is.na(moon_illumination), Species_can %in% moon_cor_tbl$species) %>%
    count(Species_can, Date_parsed, moon_illumination, name = "n_det")

  # Add correlation annotation
  nightly_all <- nightly_all %>%
    left_join(moon_cor_tbl %>% select(species, rho, p_value),
              by = c("Species_can" = "species"))

  cor_annotations <- moon_cor_tbl %>%
    mutate(label = sprintf("\u03C1 = %.2f, p = %.3f", rho, p_value))

  p_moon <- ggplot(nightly_all, aes(x = moon_illumination, y = n_det)) +
    geom_point(alpha = 0.4, size = 1.5, color = "steelblue4") +
    geom_smooth(method = "loess", se = TRUE, color = "firebrick",
                fill = "firebrick", alpha = 0.15, linewidth = 0.9,
                formula = y ~ x, span = 0.75) +
    geom_text(data = cor_annotations,
              aes(label = label),
              x = 0.5, y = Inf, vjust = 1.5, hjust = 0.5, size = 3,
              color = "grey30", inherit.aes = FALSE) +
    facet_wrap(~ Species_can, scales = "free_y") +
    labs(
      title    = "Moon Phase Effect on Nocturnal Species Detections",
      subtitle = "Nightly detection count vs lunar illumination; loess smooth; Spearman \u03C1",
      x        = "Moon Illumination (0 = new, 1 = full)",
      y        = "Nightly Detection Count"
    )

  ggsave(file.path(out_dir, "moon_phase_detections.png"),
         p_moon, width = 12, height = 8, dpi = 300)

  cat("[21]   Saved: moon_phase_correlation.csv + moon_phase_detections.png\n")

}, error = function(e) {
  message(sprintf("[21] Section 3 ERROR: %s", conditionMessage(e)))
})

# ==============================================================================
# SECTION 4 — MONSOON VS DRY SEASON COMMUNITY SHIFT
# ==============================================================================
tryCatch({
  cat("\n[21] Section 4: Seasonal community shift...\n")

  # Seasons: dry = months 1,2,3,4,5,11,12; monsoon_adj = months 6,10
  # Months 7-9 have no data — exclude
  dat_seasonal <- dat_indep %>%
    filter(!is.na(month_num)) %>%
    mutate(
      season = case_when(
        month_num %in% c(1, 2, 3, 4, 5, 11, 12) ~ "Dry",
        month_num %in% c(6, 10)                   ~ "Monsoon (adjacent)",
        TRUE                                       ~ NA_character_
      )
    ) %>%
    filter(!is.na(season))

  cat(sprintf("[21]   Dry season detections: %d, Monsoon-adjacent: %d\n",
    sum(dat_seasonal$season == "Dry"),
    sum(dat_seasonal$season == "Monsoon (adjacent)")))

  # Per season: n_species, Shannon H, total detections, top 5 species
  season_summary <- dat_seasonal %>%
    group_by(season) %>%
    summarise(
      n_species       = n_distinct(Species_can),
      total_detections = n(),
      .groups = "drop"
    )

  # Build station × species matrix per season for Shannon diversity
  season_summary$shannon_H <- NA_real_
  for (s in unique(dat_seasonal$season)) {
    s_data <- dat_seasonal %>%
      filter(season == s) %>%
      count(station, Species_can) %>%
      pivot_wider(names_from = Species_can, values_from = n, values_fill = 0)
    if (nrow(s_data) > 0 && ncol(s_data) > 1) {
      mat <- as.matrix(s_data %>% select(-station))
      # Pool across stations for community-level Shannon
      pooled <- colSums(mat)
      season_summary$shannon_H[season_summary$season == s] <- vegan::diversity(pooled, index = "shannon")
    }
  }

  # Top 5 per season
  top5_season <- dat_seasonal %>%
    count(season, Species_can, sort = TRUE) %>%
    group_by(season) %>%
    slice_head(n = 5) %>%
    ungroup() %>%
    mutate(rank = rep(1:5, length.out = n()))

  cat("[21]   Season summaries:\n")
  print(season_summary)

  # Species-level: RAI by season per species
  season_rai <- dat_seasonal %>%
    count(station, Species_can, season, name = "detections") %>%
    left_join(station_effort %>% select(station, trap_nights), by = "station") %>%
    filter(!is.na(trap_nights)) %>%
    mutate(RAI = detections / trap_nights * 100) %>%
    group_by(Species_can, season) %>%
    summarise(mean_RAI = mean(RAI, na.rm = TRUE), .groups = "drop")

  season_rai_wide <- season_rai %>%
    pivot_wider(names_from = season, values_from = mean_RAI, values_fill = 0)

  # Clean column names for access
  dry_col <- "Dry"
  monsoon_col <- "Monsoon (adjacent)"

  if (dry_col %in% names(season_rai_wide) && monsoon_col %in% names(season_rai_wide)) {
    season_rai_wide <- season_rai_wide %>%
      mutate(seasonal_diff = log1p(.data[[dry_col]]) - log1p(.data[[monsoon_col]]))
  }

  write_csv(season_rai_wide, file.path(out_dir, "seasonal_rai_comparison.csv"))

  # --- Heatmap: top 20 species by total RAI × season ---
  top20_sp <- det_long %>%
    group_by(Species_can) %>%
    summarise(total_RAI = sum(RAI, na.rm = TRUE), .groups = "drop") %>%
    arrange(desc(total_RAI)) %>%
    head(20) %>%
    pull(Species_can)

  heatmap_dat <- season_rai %>%
    filter(Species_can %in% top20_sp) %>%
    mutate(Species_can = factor(Species_can, levels = rev(top20_sp)))

  p_heatmap <- ggplot(heatmap_dat,
                      aes(x = season, y = Species_can, fill = log1p(mean_RAI))) +
    geom_tile(color = "white", linewidth = 0.3) +
    geom_text(aes(label = round(mean_RAI, 1)), size = 2.8, color = "black") +
    scale_fill_viridis_c(
      option = "magma",
      name   = "log1p\n(mean RAI)",
      na.value = "grey88"
    ) +
    labs(
      title    = "Seasonal Community Shift \u2014 Top 20 Species by RAI",
      subtitle = "Mean RAI (det/100 TN) per season; Dry = Jan-May,Nov-Dec; Monsoon = Jun,Oct",
      x        = "Season",
      y        = NULL
    ) +
    theme(
      axis.text.y = element_text(size = 9),
      axis.text.x = element_text(size = 10)
    )

  ggsave(file.path(out_dir, "seasonal_community_shift_heatmap.png"),
         p_heatmap, width = 10, height = 10, dpi = 300)

  cat("[21]   Saved: seasonal_rai_comparison.csv + seasonal_community_shift_heatmap.png\n")

}, error = function(e) {
  message(sprintf("[21] Section 4 ERROR: %s", conditionMessage(e)))
})

# ==============================================================================
# SECTION 5 — DIEL GUILD PARTITIONING
# ==============================================================================
tryCatch({
  cat("\n[21] Section 5: Diel guild partitioning...\n")

  # Guilds of interest
  target_guilds <- c("Carnivore", "Ungulate", "Primate", "Bird")

  guild_rad <- dat_indep %>%
    filter(guild %in% target_guilds, !is.na(time_rad)) %>%
    select(guild, time_rad)

  # Compute circular KDE for each guild
  guild_kde_list <- list()
  for (g in target_guilds) {
    rad_vec <- guild_rad %>% filter(guild == g) %>% pull(time_rad)
    if (length(rad_vec) < 10) {
      cat(sprintf("[21]   Guild %s: only %d detections, skipped\n", g, length(rad_vec)))
      next
    }
    kde_g <- density(rad_vec, bw = 0.5, from = 0, to = 2 * pi, n = 512)
    guild_kde_list[[g]] <- data.frame(
      time_rad = kde_g$x,
      density  = kde_g$y,
      guild    = g,
      time_hours = kde_g$x / (2 * pi) * 24,
      stringsAsFactors = FALSE
    )
  }

  guild_kde_df <- bind_rows(guild_kde_list)

  guild_colors <- c(
    "Carnivore" = "firebrick",
    "Ungulate"  = "forestgreen",
    "Primate"   = "darkorange",
    "Bird"      = "steelblue4"
  )

  p_guild <- ggplot(guild_kde_df, aes(x = time_hours, y = density, color = guild)) +
    # Night shading
    annotate("rect", xmin = 0, xmax = 6, ymin = -Inf, ymax = Inf,
             fill = "grey85", alpha = 0.3) +
    annotate("rect", xmin = 18, xmax = 24, ymin = -Inf, ymax = Inf,
             fill = "grey85", alpha = 0.3) +
    geom_line(linewidth = 1.1) +
    scale_color_manual(name = "Guild", values = guild_colors) +
    scale_x_continuous(
      breaks = c(0, 6, 12, 18, 24),
      labels = c("0:00", "6:00", "12:00", "18:00", "24:00")
    ) +
    labs(
      title    = "Diel Activity Partitioning by Species Guild",
      subtitle = "Circular KDE (bw=0.5); grey shading = night hours (18:00\u201306:00)",
      x        = "Time of Day",
      y        = "Density"
    ) +
    theme(legend.position = "bottom")

  ggsave(file.path(out_dir, "diel_guild_partitioning.png"),
         p_guild, width = 10, height = 6, dpi = 300)

  cat("[21]   Saved: diel_guild_partitioning.png\n")

}, error = function(e) {
  message(sprintf("[21] Section 5 ERROR: %s", conditionMessage(e)))
})

cat("\n=== 21: TEMPORAL BEHAVIOUR COMPLETE ===\n")
cat(sprintf("Outputs written to: %s\n", out_dir))
