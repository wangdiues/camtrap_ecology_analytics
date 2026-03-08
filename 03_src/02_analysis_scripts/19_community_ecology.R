################################################################################
# COMMUNITY ECOLOGY — Six integrated analyses
#   1. RAI correction (trap-night standardised detection rates)
#   2. Species accumulation curves (rarefaction)
#   3. Full pairwise diel-activity overlap matrix (Dhat4)
#   4. Mesopredator release — tiger vs leopard/dhole
#   5. LULC habitat analysis — detection rates by land-cover type
#   6. Phenological heatmap — monthly detection patterns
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
  library(vegan)
  library(overlap)
  library(sf)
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

out_dir <- file.path(cfg$paths$results_dir, "community_ecology")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

cat("=== 19: COMMUNITY ECOLOGY ===\n")

# ==============================================================================
# SECTION 1 — DATA LOADING AND SHARED PREPARATION
# ==============================================================================

# Helper functions (inline copies from 12_extended_analytics.R patterns)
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
# Build canonical-name and guild maps (one entry per raw_name — keep first)
lookup_unique <- lookup %>% distinct(raw_name, .keep_all = TRUE)
canon_map <- setNames(lookup_unique$canonical_name, lookup_unique$raw_name)
guild_map  <- setNames(lookup_unique$functional_group,  lookup_unique$raw_name)

# Exclude humans, parse datetime, add canonical species + guild
dat <- dat_raw %>%
  filter(!Species %in% EXCL_HUMAN) %>%
  mutate(
    dt          = to_posix(DateTimeOriginal),
    hour_dec    = hour(dt) + minute(dt) / 60,
    time_rad    = (hour_dec / 24) * 2 * pi,
    month_num   = month(dt),
    month_lbl   = month(dt, label = TRUE, abbr = TRUE),
    Species_can = coalesce(canon_map[Species], Species),
    guild       = coalesce(guild_map[Species], "Unknown")
  )

unmapped <- setdiff(unique(dat$Species), names(canon_map))
if (length(unmapped) > 0) message(sprintf("[19] %d species not in lookup: %s",
  length(unmapped), paste(head(unmapped, 5), collapse = ", ")))

# Trap-nights per station (date-swap correction for inverted dates)
# PRIMARY metric: setup → retrieval span (assumes continuous operation).
# ALTERNATIVE: operational_days = first → last detection date (more conservative;
#   avoids crediting effort during camera failures, SD swaps, battery deaths).
#   Both are reported; trap_nights is used for RAI to be consistent with prior stages.
#   See 06_docs/known_limitations.md (Trap night calculation).
station_effort <- dat %>%
  distinct(station, setup_date, retrieval_date, latitude, longitude) %>%
  mutate(
    setup_dt      = to_date_flexible(setup_date),
    retrieval_dt  = to_date_flexible(retrieval_date),
    setup_final   = pmin(setup_dt, retrieval_dt, na.rm = TRUE),
    retrieval_final = pmax(setup_dt, retrieval_dt, na.rm = TRUE),
    trap_nights   = pmax(as.numeric(retrieval_final - setup_final), 1)
  ) %>%
  select(station, latitude, longitude, setup_final, retrieval_final, trap_nights)

# Compute operational_days (first→last detection) as cross-check
operational_days_df <- dat %>%
  group_by(station) %>%
  summarise(
    first_detection   = as.Date(min(dt, na.rm = TRUE)),
    last_detection    = as.Date(max(dt, na.rm = TRUE)),
    operational_days  = as.numeric(last_detection - first_detection) + 1,
    .groups = "drop"
  )
station_effort <- station_effort %>%
  left_join(operational_days_df, by = "station") %>%
  mutate(
    operational_days = pmax(operational_days, 1, na.rm = TRUE),
    # Flag stations where detection span < 50% of setup→retrieval span (possible long gaps)
    effort_flag = operational_days < 0.5 * trap_nights
  )
n_flagged <- sum(station_effort$effort_flag, na.rm = TRUE)
if (n_flagged > 0)
  message(sprintf("[19] %d stations: detection span < 50%% of setup-retrieval span (possible camera gaps)", n_flagged))

n_swapped <- dat %>%
  distinct(station, setup_date, retrieval_date) %>%
  mutate(s = to_date_flexible(setup_date), r = to_date_flexible(retrieval_date)) %>%
  filter(!is.na(s) & !is.na(r) & s > r) %>%
  nrow()
if (n_swapped > 0) message(sprintf("[19] %d stations had inverted setup/retrieval dates — corrected", n_swapped))

# Independent detections (20-min threshold, matching pipeline convention)
dat_indep <- dat %>%
  arrange(station, Species_can, dt) %>%
  group_by(station, Species_can) %>%
  mutate(
    dt_lag       = lag(dt),
    delta_mins   = as.numeric(difftime(dt, dt_lag, units = "mins")),
    independent  = is.na(delta_mins) | delta_mins >= 20
  ) %>%
  ungroup() %>%
  filter(independent)

cat(sprintf("[19] Independent detections (20-min threshold): %d / %d raw\n",
  nrow(dat_indep), nrow(dat)))

# Station × species detection count matrix (for vegan)
det_matrix_df <- dat_indep %>%
  count(station, Species_can) %>%
  pivot_wider(names_from = Species_can, values_from = n, values_fill = 0)
det_matrix <- as.data.frame(det_matrix_df %>% select(-station))
rownames(det_matrix) <- det_matrix_df$station

# Station × species RAI long table
det_long <- dat_indep %>%
  count(station, Species_can, name = "detections") %>%
  left_join(station_effort %>% select(station, trap_nights), by = "station") %>%
  filter(!is.na(trap_nights)) %>%
  # RAI = detections per 100 trap-nights (scaling convention, NOT a percentage).
  # Values can exceed 100 (e.g., RAI=150 means 1.5 detections per trap-night).
  mutate(RAI = detections / trap_nights * 100)

cat(sprintf("[19] Shared prep complete: %d stations, %d canonical species\n",
  nrow(station_effort), n_distinct(dat_indep$Species_can)))

# ==============================================================================
# SECTION 2 — RAI CORRECTION
# ==============================================================================
tryCatch({
  cat("\n[19] Section 2: RAI correction...\n")

  # Wide RAI matrix
  rai_wide <- det_long %>%
    select(station, Species_can, RAI) %>%
    pivot_wider(names_from = Species_can, values_from = RAI, values_fill = 0)

  write_csv(rai_wide, file.path(out_dir, "rai_matrix.csv"))

  # Order species by total RAI (highest to right)
  sp_order <- det_long %>%
    group_by(Species_can) %>%
    summarise(total_RAI = sum(RAI), .groups = "drop") %>%
    arrange(desc(total_RAI)) %>%
    pull(Species_can)

  # Order stations by hierarchical clustering on RAI matrix
  rai_mat <- as.matrix(rai_wide %>% select(-station))
  rownames(rai_mat) <- rai_wide$station
  if (nrow(rai_mat) > 1) {
    # Ward.D2 with Euclidean distance: minimizes within-cluster variance.
    # Appropriate for ecological community data (Legendre & Legendre 2012).
    hc <- hclust(dist(rai_mat), method = "ward.D2")
    stn_order <- rownames(rai_mat)[hc$order]
  } else {
    stn_order <- rownames(rai_mat)
  }

  rai_long_plot <- det_long %>%
    mutate(
      Species_can = factor(Species_can, levels = sp_order),
      station     = factor(station, levels = stn_order)
    )

  p_rai <- ggplot(rai_long_plot, aes(x = Species_can, y = station, fill = log1p(RAI))) +
    geom_tile() +
    scale_fill_viridis_c(
      option = "magma",
      name   = "log1p(RAI)",
      labels = function(x) round(expm1(x), 1)
    ) +
    labs(
      title    = "Relative Abundance Index (RAI) by Station and Species",
      subtitle = "RAI = detections / 100 trap-nights; log1p-scaled; stations ordered by Ward clustering",
      x        = "Species",
      y        = "Station"
    ) +
    theme(
      axis.text.x = element_text(angle = 55, hjust = 1, size = 7),
      axis.text.y = element_text(size = 5.5),
      legend.key.height = unit(1.2, "cm")
    )

  ggsave(file.path(out_dir, "rai_heatmap.png"),
         p_rai, width = 20, height = 12, dpi = 300)

  # --- Top-20 species version (readable labels) ---
  top20_sp <- sp_order[1:min(20, length(sp_order))]

  # Re-cluster stations on top-20 only
  rai_mat20 <- rai_mat[, colnames(rai_mat) %in% top20_sp, drop = FALSE]
  if (nrow(rai_mat20) > 1 && ncol(rai_mat20) > 1) {
    hc20 <- hclust(dist(rai_mat20), method = "ward.D2")
    stn_order20 <- rownames(rai_mat20)[hc20$order]
  } else {
    stn_order20 <- rownames(rai_mat20)
  }

  rai_top20 <- det_long %>%
    filter(Species_can %in% top20_sp) %>%
    mutate(
      Species_can = factor(Species_can, levels = top20_sp),
      station     = factor(station, levels = stn_order20)
    )

  p_rai20 <- ggplot(rai_top20, aes(x = Species_can, y = station, fill = log1p(RAI))) +
    geom_tile(color = "white", linewidth = 0.15) +
    scale_fill_viridis_c(
      option = "magma",
      name   = "RAI\n(det/100 TN)",
      labels = function(x) round(expm1(x), 1)
    ) +
    labs(
      title    = "Relative Abundance Index — Top 20 Species",
      subtitle = "RAI = detections / 100 trap-nights; log1p-scaled; stations ordered by Ward clustering",
      x        = NULL,
      y        = "Station"
    ) +
    theme(
      axis.text.x       = element_text(angle = 45, hjust = 1, size = 10, face = "italic"),
      axis.text.y       = element_text(size = 5),
      legend.key.height = unit(1.4, "cm"),
      legend.key.width  = unit(0.5, "cm")
    )

  ggsave(file.path(out_dir, "rai_heatmap_top20.png"),
         p_rai20, width = 14, height = 14, dpi = 300)

  # --- Split into two panels: top-half and bottom-half of clustered stations ---
  make_panel <- function(stations_subset, panel_label) {
    ggplot(
      rai_top20 %>% filter(station %in% stations_subset) %>%
        mutate(station = factor(station, levels = rev(stations_subset))),
      aes(x = Species_can, y = station, fill = log1p(RAI))
    ) +
      geom_tile(color = "white", linewidth = 0.2) +
      scale_fill_viridis_c(
        option = "magma",
        name   = "RAI\n(det/100 TN)",
        labels = function(x) round(expm1(x), 1),
        limits = c(0, max(log1p(rai_top20$RAI), na.rm = TRUE))
      ) +
      labs(
        title    = sprintf("RAI — Top 20 Species  |  %s", panel_label),
        subtitle = "RAI = detections / 100 trap-nights; log1p-scaled; Ward clustering order preserved",
        x        = NULL,
        y        = "Station"
      ) +
      theme(
        axis.text.x       = element_text(angle = 45, hjust = 1, size = 10, face = "italic"),
        axis.text.y       = element_text(size = 7.5),
        legend.key.height = unit(1.4, "cm"),
        legend.key.width  = unit(0.5, "cm")
      )
  }

  n_stn20   <- length(stn_order20)
  mid       <- ceiling(n_stn20 / 2)
  top_stns  <- stn_order20[1:mid]           # highest-RAI cluster end
  bot_stns  <- stn_order20[(mid + 1):n_stn20]

  p_top <- make_panel(top_stns, sprintf("Stations 1\u2013%d of %d", mid, n_stn20))
  p_bot <- make_panel(bot_stns, sprintf("Stations %d\u2013%d of %d", mid + 1, n_stn20, n_stn20))

  ggsave(file.path(out_dir, "rai_heatmap_top20_panel_A.png"),
         p_top, width = 14, height = 12, dpi = 300)
  ggsave(file.path(out_dir, "rai_heatmap_top20_panel_B.png"),
         p_bot, width = 14, height = 12, dpi = 300)

  cat("[19]   Saved: rai_matrix.csv + rai_heatmap.png + rai_heatmap_top20.png + panels A/B\n")

}, error = function(e) {
  message(sprintf("[19] Section 2 ERROR: %s", conditionMessage(e)))
})

# ==============================================================================
# SECTION 3 — SPECIES ACCUMULATION CURVES
# ==============================================================================
tryCatch({
  cat("\n[19] Section 3: Species accumulation curves...\n")

  set.seed(42)
  sp_accum <- specaccum(det_matrix, method = "random", permutations = 999)

  accum_df <- data.frame(
    stations = sp_accum$sites,
    richness = sp_accum$richness,
    sd       = sp_accum$sd
  ) %>%
    mutate(
      ci_lo = richness - 1.96 * sd,
      ci_hi = richness + 1.96 * sd
    )

  write_csv(accum_df, file.path(out_dir, "species_accumulation.csv"))

  # Assess asymptote: richness gained in last 10% of stations
  n_stn      <- nrow(accum_df)
  last10_idx <- max(1, round(n_stn * 0.9)):n_stn
  gain_last10 <- diff(range(accum_df$richness[last10_idx]))
  plateau_note <- if (gain_last10 < 2) "approaching asymptote" else "still accumulating"

  p_accum <- ggplot(accum_df, aes(x = stations, y = richness)) +
    geom_ribbon(aes(ymin = ci_lo, ymax = ci_hi), fill = "steelblue", alpha = 0.20) +
    geom_line(color = "steelblue", linewidth = 1.1) +
    geom_point(data = accum_df[nrow(accum_df), ],
               aes(x = stations, y = richness), size = 3, color = "steelblue4") +
    labs(
      title    = "Species Accumulation Curve — South Central Bhutan",
      subtitle = sprintf("999 random permutations; 95%% CI ribbon; curve %s at %d stations",
                         plateau_note, n_stn),
      x        = "Number of Camera Stations Sampled",
      y        = "Cumulative Species Richness (canonical)"
    )

  ggsave(file.path(out_dir, "species_accumulation_curve.png"),
         p_accum, width = 8, height = 6, dpi = 300)

  cat(sprintf("[19]   Final richness: %d species at %d stations (%s)\n",
    round(accum_df$richness[nrow(accum_df)]), n_stn, plateau_note))
  cat("[19]   Saved: species_accumulation.csv + species_accumulation_curve.png\n")

}, error = function(e) {
  message(sprintf("[19] Section 3 ERROR: %s", conditionMessage(e)))
})

# ==============================================================================
# SECTION 4 — FULL PAIRWISE ACTIVITY OVERLAP (Dhat4)
# ==============================================================================
tryCatch({
  cat("\n[19] Section 4: Pairwise activity overlap matrix...\n")

  # Species with >= 20 independent detections for activity overlap estimation.
  # Ridout & Linkie (2009) recommend >= 75 for Dhat4; >= 20 used here as minimum
  # for the LULC guild heatmap (Dhat1 estimator applied when n < 75).
  sp_counts <- dat_indep %>%
    count(Species_can, sort = TRUE) %>%
    filter(n >= 20)

  cat(sprintf("[19]   Species qualifying (>= 20 detections): %d\n", nrow(sp_counts)))

  qual_species <- sp_counts$Species_can
  sp_radians   <- split(dat_indep$time_rad[dat_indep$Species_can %in% qual_species],
                        dat_indep$Species_can[dat_indep$Species_can %in% qual_species])
  sp_radians   <- sp_radians[qual_species]  # ensure same order

  n_sp   <- length(qual_species)
  ov_mat <- matrix(NA_real_, n_sp, n_sp,
                   dimnames = list(qual_species, qual_species))
  diag(ov_mat) <- 1

  set.seed(42)
  for (i in seq_len(n_sp - 1)) {
    for (j in (i + 1):n_sp) {
      tryCatch({
        ov <- overlapEst(sp_radians[[i]], sp_radians[[j]], type = "Dhat4")
        ov_mat[i, j] <- ov_mat[j, i] <- ov["Dhat4"]
      }, error = function(e) {
        # sparse data — leave as NA; not an error condition
      })
    }
  }

  # Save matrix (with species as first column)
  ov_df_out <- as.data.frame(ov_mat) %>%
    tibble::rownames_to_column("Species")
  write_csv(ov_df_out, file.path(out_dir, "activity_overlap_matrix.csv"))

  # Order species by guild for readable heatmap
  guild_order_levels <- c("Carnivore", "Ungulate", "Primate", "Bird",
                           "Rodent", "Reptile", "Amphibian", "Domestic", "Unknown")
  sp_guild <- data.frame(
    Species_can = qual_species,
    guild       = coalesce(guild_map[qual_species], "Unknown"),
    stringsAsFactors = FALSE
  ) %>%
    mutate(guild_f = factor(guild, levels = guild_order_levels)) %>%
    arrange(guild_f, Species_can)

  sp_ordered <- sp_guild$Species_can

  ov_long <- as.data.frame(as.table(ov_mat), stringsAsFactors = FALSE) %>%
    rename(sp1 = Var1, sp2 = Var2, overlap = Freq) %>%
    mutate(
      sp1 = factor(sp1, levels = sp_ordered),
      sp2 = factor(sp2, levels = sp_ordered)
    )

  p_ov <- ggplot(ov_long, aes(x = sp1, y = sp2, fill = overlap)) +
    geom_tile(color = "white", linewidth = 0.2) +
    scale_fill_viridis_c(
      option  = "plasma",
      limits  = c(0, 1),
      name    = "Dhat4",
      na.value = "grey85"
    ) +
    labs(
      title    = "Pairwise Diel Activity Overlap (Dhat4)",
      subtitle = sprintf("%d species with \u226520 independent detections; 20-min independence", n_sp),
      x        = NULL,
      y        = NULL
    ) +
    theme(
      axis.text.x = element_text(angle = 55, hjust = 1, size = 7),
      axis.text.y = element_text(size = 7)
    )

  ggsave(file.path(out_dir, "activity_overlap_heatmap.png"),
         p_ov, width = 14, height = 12, dpi = 300)

  cat(sprintf("[19]   Overlap matrix: %d x %d species pairs computed\n",
    n_sp, n_sp))
  cat("[19]   Saved: activity_overlap_matrix.csv + activity_overlap_heatmap.png\n")

}, error = function(e) {
  message(sprintf("[19] Section 4 ERROR: %s", conditionMessage(e)))
})

# ==============================================================================
# SECTION 5 — MESOPREDATOR RELEASE
# ==============================================================================
tryCatch({
  cat("\n[19] Section 5: Mesopredator release analysis...\n")

  # Focal species (Wild Dog canonicalises to Dhole via species lookup)
  focal_raw <- c("Tiger", "Common Leopard", "Dhole", "Wild Dog")

  # RAI per station for focal species, summing Wild Dog + Dhole
  focal_det <- dat_indep %>%
    filter(Species_can %in% c("Tiger", "Common Leopard", "Dhole")) %>%
    count(station, Species_can, name = "detections") %>%
    left_join(station_effort %>% select(station, trap_nights), by = "station") %>%
    mutate(RAI = detections / trap_nights * 100) %>%
    select(station, Species_can, RAI) %>%
    pivot_wider(names_from = Species_can, values_from = RAI, values_fill = 0) %>%
    rename_with(~ paste0(.x, "_RAI"), -station)

  # Ensure all three columns exist even if a species has no detections
  for (col in c("Tiger_RAI", "Common Leopard_RAI", "Dhole_RAI")) {
    if (!col %in% names(focal_det)) focal_det[[col]] <- 0
  }
  # Rename for cleaner code
  if ("Common Leopard_RAI" %in% names(focal_det)) {
    focal_det <- focal_det %>% rename(Leopard_RAI = `Common Leopard_RAI`)
  }

  # Flag stations with very short effort (<=7 trap-nights — inflated RAI)
  SHORT_EFFORT_THRESH <- 7
  focal_det <- focal_det %>%
    left_join(station_effort %>% select(station, trap_nights), by = "station") %>%
    mutate(short_effort = trap_nights <= SHORT_EFFORT_THRESH)

  n_short <- sum(focal_det$short_effort, na.rm = TRUE)
  cat(sprintf("[19]   Short-effort stations flagged (<= %d TN): %d\n",
              SHORT_EFFORT_THRESH, n_short))

  # Log1p-transformed scatter with effort flagging
  scatter_log <- function(df, x_col, y_col, x_lab, y_lab, title) {
    df_plot <- df %>%
      mutate(
        x_log = log1p(.data[[x_col]]),
        y_log = log1p(.data[[y_col]]),
        effort_flag = if_else(short_effort, "Short effort (\u22647 TN)", "Normal effort")
      )

    both_ok <- !is.na(df_plot$x_log) & !is.na(df_plot$y_log) & !df_plot$short_effort
    ct <- tryCatch(
      cor.test(df_plot$x_log[both_ok], df_plot$y_log[both_ok], method = "pearson"),
      error = function(e) NULL
    )
    n_normal <- sum(both_ok)
    cor_label <- if (!is.null(ct) && n_normal >= 3) {
      sprintf("r = %.2f, p = %.3f\n(n = %d; short-effort excluded)", ct$estimate, ct$p.value, n_normal)
    } else {
      sprintf("n = %d normal-effort stations", n_normal)
    }

    # Break values for back-transformed axis labels
    raw_breaks <- c(0, 1, 5, 10, 50, 100, 500, 1000)
    log_breaks <- log1p(raw_breaks)

    ggplot(df_plot, aes(x = x_log, y = y_log)) +
      geom_smooth(data = df_plot %>% filter(!short_effort),
                  method = "lm", se = TRUE, color = "firebrick",
                  fill = "firebrick", alpha = 0.15, linewidth = 0.9,
                  formula = y ~ x) +
      geom_point(aes(color = effort_flag, shape = effort_flag),
                 alpha = 0.8, size = 2.8) +
      scale_color_manual(
        name   = "Station effort",
        values = c("Normal effort" = "steelblue4", "Short effort (\u22647 TN)" = "orange2")
      ) +
      scale_shape_manual(
        name   = "Station effort",
        values = c("Normal effort" = 16, "Short effort (\u22647 TN)" = 17)
      ) +
      scale_x_continuous(
        name   = paste0("log1p(", x_lab, ")"),
        breaks = log_breaks,
        labels = raw_breaks
      ) +
      scale_y_continuous(
        name   = paste0("log1p(", y_lab, ")"),
        breaks = log_breaks,
        labels = raw_breaks
      ) +
      annotate("text", x = Inf, y = -Inf, hjust = 1.05, vjust = -0.5,
               label = cor_label, size = 3.4, color = "grey30") +
      labs(
        title    = title,
        subtitle = sprintf("log1p-transformed axes; orange triangles = stations with \u22647 trap-nights (RAI inflated)")
      ) +
      theme(legend.position = "bottom")
  }

  p_tl <- scatter_log(
    focal_det, "Tiger_RAI", "Leopard_RAI",
    "Tiger RAI (per 100 TN)",
    "Common Leopard RAI (per 100 TN)",
    "Mesopredator Release: Tiger vs Common Leopard"
  )
  ggsave(file.path(out_dir, "mesopredator_tiger_leopard_scatter.png"),
         p_tl, width = 8, height = 7, dpi = 300)

  p_td <- scatter_log(
    focal_det, "Tiger_RAI", "Dhole_RAI",
    "Tiger RAI (per 100 TN)",
    "Dhole RAI (per 100 TN)",
    "Mesopredator Release: Tiger vs Dhole"
  )
  ggsave(file.path(out_dir, "mesopredator_tiger_dhole_scatter.png"),
         p_td, width = 8, height = 7, dpi = 300)

  # Activity overlap comparison — tiger vs each mesopredator
  focal_sp  <- c("Tiger", "Common Leopard", "Dhole")
  rad_focal <- lapply(focal_sp, function(sp) {
    dat_indep$time_rad[dat_indep$Species_can == sp]
  })
  names(rad_focal) <- focal_sp

  compute_dhat4 <- function(a, b) {
    if (length(a) < 10 || length(b) < 10) return(NA_real_)
    tryCatch(overlapEst(a, b, type = "Dhat4")["Dhat4"], error = function(e) NA_real_)
  }

  ov_pairs <- data.frame(
    pair    = c("Tiger\u2013Leopard", "Tiger\u2013Dhole"),
    overlap = c(
      compute_dhat4(rad_focal[["Tiger"]], rad_focal[["Common Leopard"]]),
      compute_dhat4(rad_focal[["Tiger"]], rad_focal[["Dhole"]])
    )
  )

  p_ov_bar <- ggplot(ov_pairs %>% filter(!is.na(overlap)),
                     aes(x = pair, y = overlap, fill = pair)) +
    geom_col(width = 0.5, show.legend = FALSE) +
    scale_fill_manual(values = c("firebrick", "steelblue")) +
    scale_y_continuous(limits = c(0, 1), expand = expansion(mult = c(0, 0.05))) +
    labs(
      title    = "Temporal Activity Overlap: Tiger vs Mesopredators",
      subtitle = "Dhat4 estimator (overlap package, 20-min independence threshold)",
      x        = NULL,
      y        = "Dhat4 Overlap Coefficient"
    )

  ggsave(file.path(out_dir, "mesopredator_activity_overlap_comparison.png"),
         p_ov_bar, width = 6, height = 5, dpi = 300)

  cat("[19]   Saved: 3 mesopredator figures\n")
  print(ov_pairs)

}, error = function(e) {
  message(sprintf("[19] Section 5 ERROR: %s", conditionMessage(e)))
})

# ==============================================================================
# SECTION 6 — LULC HABITAT ANALYSIS
# ==============================================================================
tryCatch({
  cat("\n[19] Section 6: LULC habitat analysis...\n")

  gpkg_path <- file.path(cfg$paths$data_dir, "01_external", "spatial_data.gpkg")

  if (!file.exists(gpkg_path)) {
    stop(sprintf("GeoPackage not found: %s", gpkg_path))
  }

  lulc <- st_read(gpkg_path, layer = "lulc_2020", quiet = TRUE)
  lulc_field <- if ("class_name" %in% names(lulc)) "class_name" else names(lulc)[2]
  cat(sprintf("[19]   LULC layer CRS: %s\n", st_crs(lulc)$input))

  # Station points (WGS84) → transform to match LULC CRS
  stations_sf <- station_effort %>%
    filter(!is.na(latitude), !is.na(longitude)) %>%
    st_as_sf(coords = c("longitude", "latitude"), crs = 4326) %>%
    st_transform(st_crs(lulc))

  # Nearest-feature spatial join (robust to boundary/floating-point issues)
  stations_lulc <- st_join(stations_sf, lulc[, lulc_field], join = st_nearest_feature) %>%
    st_drop_geometry() %>%
    rename(lulc_class = all_of(lulc_field)) %>%
    select(station, lulc_class)

  # Join RAI + guild to LULC
  rai_lulc <- det_long %>%
    left_join(stations_lulc, by = "station") %>%
    mutate(guild = coalesce(guild_map[Species_can], "Unknown")) %>%
    filter(!is.na(lulc_class), !is.na(guild),
           !guild %in% c("Human", "Domestic", "Unknown"))

  # Summarise mean RAI per guild per LULC class
  rai_by_lulc <- rai_lulc %>%
    group_by(lulc_class, guild) %>%
    summarise(
      mean_RAI   = mean(RAI, na.rm = TRUE),
      n_records  = n(),
      n_stations = n_distinct(station),
      .groups    = "drop"
    )

  write_csv(rai_by_lulc, file.path(out_dir, "lulc_guild_rai_table.csv"))

  # Only plot LULC classes with >= 3 stations for robustness
  lulc_keep <- rai_lulc %>%
    distinct(lulc_class, station) %>%
    count(lulc_class) %>%
    filter(n >= 3) %>%
    pull(lulc_class)

  rai_plot_dat <- rai_by_lulc %>%
    filter(lulc_class %in% lulc_keep)

  p_lulc <- ggplot(rai_plot_dat,
                   aes(x = reorder(lulc_class, -mean_RAI), y = mean_RAI, fill = guild)) +
    geom_col(position = "dodge", width = 0.7) +
    scale_fill_viridis_d(option = "turbo", name = "Guild") +
    scale_y_continuous(expand = expansion(mult = c(0, 0.05))) +
    labs(
      title    = "Mean RAI by Land-Cover Type and Species Guild",
      subtitle = sprintf("LULC 2020; classes with \u22653 stations shown (n classes = %d)", length(lulc_keep)),
      x        = "LULC Class",
      y        = "Mean RAI (detections / 100 trap-nights)"
    ) +
    theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 9))

  ggsave(file.path(out_dir, "lulc_guild_rai_barplot.png"),
         p_lulc, width = 14, height = 7, dpi = 300)

  cat(sprintf("[19]   LULC classes with >=3 stations: %d of %d\n",
    length(lulc_keep), n_distinct(rai_by_lulc$lulc_class)))
  cat("[19]   Saved: lulc_guild_rai_table.csv + lulc_guild_rai_barplot.png\n")

}, error = function(e) {
  message(sprintf("[19] Section 6 ERROR: %s", conditionMessage(e)))
})

# ==============================================================================
# SECTION 7 — PHENOLOGICAL HEATMAP
# ==============================================================================
tryCatch({
  cat("\n[19] Section 7: Phenological heatmap...\n")

  # Top 20 species by total independent detections
  top20 <- dat_indep %>%
    count(Species_can, sort = TRUE) %>%
    head(20) %>%
    pull(Species_can)

  # Total trap-nights (sum across all stations)
  total_tn <- sum(station_effort$trap_nights, na.rm = TRUE)

  # Monthly detections per species
  phenol_base <- dat_indep %>%
    filter(Species_can %in% top20) %>%
    count(Species_can, month_num, name = "monthly_dets")

  # Determine which months are within the survey window
  # Survey months = any month where at least 1 station was active
  surveyed_months <- dat_indep %>%
    distinct(month_num) %>%
    pull(month_num)

  # Complete grid: all 12 months × all 20 species
  # Surveyed months → 0 if no detections; unsurveyed → NA
  phenol_full <- expand.grid(
    Species_can = top20,
    month_num   = 1:12,
    stringsAsFactors = FALSE
  ) %>%
    left_join(phenol_base, by = c("Species_can", "month_num")) %>%
    mutate(
      in_survey  = month_num %in% surveyed_months,
      monthly_dets = if_else(in_survey, coalesce(monthly_dets, 0L), NA_integer_),
      det_rate   = if_else(in_survey, monthly_dets / total_tn * 100, NA_real_)
    )

  # Order species by total detections (top-to-bottom = most detected)
  sp_totals <- phenol_full %>%
    group_by(Species_can) %>%
    summarise(tot = sum(monthly_dets, na.rm = TRUE), .groups = "drop") %>%
    arrange(desc(tot))
  sp_level_order <- sp_totals$Species_can

  month_labs <- c("Jan","Feb","Mar","Apr","May","Jun",
                  "Jul","Aug","Sep","Oct","Nov","Dec")

  phenol_plot <- phenol_full %>%
    mutate(
      Species_can = factor(Species_can, levels = rev(sp_level_order)),
      month_f     = factor(month_num, levels = 1:12, labels = month_labs)
    )

  p_phenol <- ggplot(phenol_plot,
                     aes(x = month_f, y = Species_can, fill = det_rate)) +
    geom_tile(color = "white", linewidth = 0.3) +
    scale_fill_viridis_c(
      option   = "viridis",
      name     = "Det./100 TN",
      na.value = "grey88"
    ) +
    labs(
      title    = "Phenological Detection Heatmap — Top 20 Species",
      subtitle = sprintf(
        "2022 survey; %d months with detections; grey = outside survey window",
        length(surveyed_months)
      ),
      x = "Month",
      y = NULL
    ) +
    theme(
      axis.text.x = element_text(size = 10),
      axis.text.y = element_text(size = 9)
    )

  ggsave(file.path(out_dir, "phenological_heatmap.png"),
         p_phenol, width = 11, height = 8, dpi = 300)

  cat(sprintf("[19]   Survey months with detections: %d/12\n", length(surveyed_months)))
  cat("[19]   Saved: phenological_heatmap.png\n")

}, error = function(e) {
  message(sprintf("[19] Section 7 ERROR: %s", conditionMessage(e)))
})

# ==============================================================================
# SECTION 8 — CLIMATE GRADIENT ANALYSIS (WorldClim bioclim)
# Shows how species diversity and guild composition vary along
# temperature (bio1) and precipitation (bio12) gradients.
# ==============================================================================
tryCatch({
  cat("\n[19] Section 8: Climate gradient analysis (bioclim)...\n")

  bio_path_19 <- file.path(cfg$paths$interim_dir, "station_bioclim.csv")
  if (!file.exists(bio_path_19)) {
    cat("[19]   station_bioclim.csv not found — run 24_extract_bioclim_covariates.R; skipping.\n")
    stop("bioclim file missing")
  }

  station_bio <- read_csv(bio_path_19, show_col_types = FALSE) %>%
    select(station, bio1, bio12, bio15)

  # Per-station diversity + RAI summary joined to bioclim
  station_div <- det_long %>%
    group_by(station) %>%
    summarise(
      species_richness = n_distinct(Species_can),
      total_RAI        = sum(RAI, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    left_join(station_bio, by = "station") %>%
    filter(!is.na(bio1), !is.na(bio12))

  cat(sprintf("[19]   Stations with bioclim + RAI: %d\n", nrow(station_div)))

  # ── Plot 1: Species richness vs temperature ───────────────────────────────
  p8a <- ggplot(station_div, aes(x = bio1, y = species_richness)) +
    geom_point(alpha = 0.6, size = 1.8, colour = "#2166ac") +
    geom_smooth(method = "loess", se = TRUE, colour = "#d6604d", linewidth = 0.8) +
    labs(
      title    = "Species richness along temperature gradient",
      subtitle = "Annual mean temperature (WorldClim bio1, 1986–2015)",
      x        = "Annual Mean Temperature (°C)",
      y        = "Species Richness (station)"
    )

  # ── Plot 2: Total wildlife RAI vs precipitation ───────────────────────────
  p8b <- ggplot(station_div, aes(x = bio12, y = log1p(total_RAI))) +
    geom_point(alpha = 0.6, size = 1.8, colour = "#4dac26") +
    geom_smooth(method = "loess", se = TRUE, colour = "#b8e186", linewidth = 0.8) +
    labs(
      title    = "Wildlife activity along precipitation gradient",
      subtitle = "Annual precipitation (WorldClim bio12, 1986–2015)",
      x        = "Annual Precipitation (mm)",
      y        = "log1p(Total Wildlife RAI)"
    )

  # ── Plot 3: Guild RAI heatmap across temperature quartiles ────────────────
  guild_bio <- det_long %>%
    left_join(
      lookup %>% distinct(raw_name, .keep_all = TRUE) %>%
        select(raw_name, functional_group),
      by = c("Species_can" = "raw_name")
    ) %>%
    mutate(guild = coalesce(functional_group, "Unknown")) %>%
    filter(!guild %in% c("Human", "Domestic", "Unknown")) %>%
    left_join(station_bio, by = "station") %>%
    filter(!is.na(bio1)) %>%
    mutate(temp_quartile = ntile(bio1, 4),
           temp_label    = paste0("Q", temp_quartile,
                                  " (", round(bio1, 1), "°C)")) %>%
    group_by(temp_quartile, guild) %>%
    summarise(mean_RAI = mean(RAI, na.rm = TRUE), .groups = "drop")

  p8c <- ggplot(guild_bio,
                aes(x = factor(temp_quartile,
                               labels = c("Coolest\nQ1","Q2","Q3","Warmest\nQ4")),
                    y = guild, fill = mean_RAI)) +
    geom_tile(colour = "white", linewidth = 0.3) +
    scale_fill_viridis_c(option = "plasma", name = "Mean RAI") +
    labs(
      title    = "Guild activity across temperature quartiles",
      subtitle = "WorldClim bio1 temperature quartiles (149 stations)",
      x        = "Temperature Quartile",
      y        = NULL
    )

  # ── Plot 4: Precipitation seasonality vs detection variability ────────────
  # Use inter-station CV of total_RAI within bio15 quartiles
  season_div <- station_div %>%
    filter(!is.na(bio15)) %>%
    mutate(prec_season_q = ntile(bio15, 4))

  p8d <- ggplot(season_div, aes(x = bio15, y = species_richness)) +
    geom_point(alpha = 0.55, size = 1.8, colour = "#762a83") +
    geom_smooth(method = "lm", se = TRUE, colour = "#af8dc3", linewidth = 0.8) +
    labs(
      title    = "Species richness vs precipitation seasonality",
      subtitle = "WorldClim bio15 (CV of monthly precipitation)",
      x        = "Precipitation Seasonality (CV)",
      y        = "Species Richness (station)"
    )

  p8_combined <- (p8a | p8b) / (p8c | p8d) +
    plot_annotation(
      title   = "Community composition along WorldClim climate gradients",
      caption = "Source: WorldClim bioclim 1986–2015, 250 m (DRUKREF 03)"
    )

  ggsave(file.path(out_dir, "climate_gradient_community.png"),
         p8_combined, width = 14, height = 10, dpi = 300)

  # ── Output table: station climate + diversity ─────────────────────────────
  write_csv(station_div,
            file.path(out_dir, "station_climate_diversity.csv"))

  cat(sprintf("[19]   Saved: climate_gradient_community.png\n"))
  cat(sprintf("[19]   Saved: station_climate_diversity.csv (%d rows)\n", nrow(station_div)))

}, error = function(e) {
  message(sprintf("[19] Section 8 ERROR: %s", conditionMessage(e)))
})

cat("\n=== 19: COMMUNITY ECOLOGY COMPLETE ===\n")
cat(sprintf("Outputs written to: %s\n", out_dir))
