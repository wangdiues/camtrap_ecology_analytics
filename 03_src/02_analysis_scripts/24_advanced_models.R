################################################################################
# ADVANCED MODELS — Six integrated analyses
#   1. Shared prep (data loading, detection-history builder, site covariates)
#   2. Two-species occupancy (tiger effect on prey/competitor occupancy)
#   3. N-mixture abundance estimation (common ungulates)
#   4. Spatial autocorrelation — Moran's I on RAI, richness, BEWS
#   5. Detection-corrected species richness per station
#   6. Camera-station design optimisation (greedy SAC)
#   7. Temporal co-occurrence network (activity overlap graph)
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
  library(unmarked)
  library(spdep)
  library(igraph)
  library(sf)
})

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
out_dir    <- file.path(cfg$paths$results_dir, "advanced_models")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

cat("=== 24: ADVANCED MODELS ===\n")

# ==============================================================================
# SECTION 1 — SHARED PREP
# ==============================================================================

to_date_flexible <- function(x) {
  x_chr  <- as.character(x)
  out    <- rep(as.Date(NA), length(x_chr))
  as_num <- suppressWarnings(as.numeric(x_chr))
  is_xl  <- !is.na(as_num) & as_num > 1000 & as_num < 100000
  out[is_xl]  <- as.Date(as_num[is_xl], origin = "1899-12-30")
  if (any(!is_xl))
    out[!is_xl] <- as.Date(suppressWarnings(ymd(x_chr[!is_xl], quiet = TRUE)))
  out
}
to_posix <- function(x) {
  p <- suppressWarnings(ymd_hms(x, quiet = TRUE, tz = "UTC"))
  if (all(is.na(p))) p <- suppressWarnings(as.POSIXct(x, tz = "UTC"))
  p
}

dat_raw <- read_csv(cfg$paths$cleaned_data_file, show_col_types = FALSE)
lookup  <- read_csv(file.path(cfg$paths$interim_dir, "species_lookup.csv"),
                    show_col_types = FALSE) %>%
  distinct(raw_name, .keep_all = TRUE)
canon_map <- setNames(lookup$canonical_name, lookup$raw_name)
guild_map  <- setNames(lookup$functional_group, lookup$raw_name)

dat <- dat_raw %>%
  filter(!Species %in% EXCL_HUMAN) %>%
  mutate(
    dt          = to_posix(DateTimeOriginal),
    Species_can = coalesce(canon_map[Species], Species),
    guild       = coalesce(guild_map[Species], "Unknown")
  )

station_effort <- dat_raw %>%
  distinct(station, setup_date, retrieval_date, latitude, longitude) %>%
  mutate(
    setup_dt        = to_date_flexible(setup_date),
    retrieval_dt    = to_date_flexible(retrieval_date),
    setup_final     = pmin(setup_dt, retrieval_dt, na.rm = TRUE),
    retrieval_final = pmax(setup_dt, retrieval_dt, na.rm = TRUE),
    # Trap nights: setup→retrieval span; camera failures unquantified.
    # See 06_docs/known_limitations.md (Trap night calculation).
    trap_nights     = pmax(as.numeric(retrieval_final - setup_final), 1)
  ) %>%
  select(station, latitude, longitude, setup_final, retrieval_final, trap_nights) %>%
  filter(!is.na(latitude), !is.na(longitude))

dat_indep <- dat %>%
  arrange(station, Species_can, dt) %>%
  group_by(station, Species_can) %>%
  mutate(
    gap_min     = as.numeric(difftime(dt, lag(dt), units = "mins")),
    independent = is.na(gap_min) | gap_min >= 20
  ) %>%
  ungroup() %>%
  filter(independent)

cat(sprintf(
  "[24] Prep: %d stations, %d independent detections, %d species\n",
  nrow(station_effort), nrow(dat_indep), n_distinct(dat_indep$Species_can)
))

# Weekly occasion boundaries (same 7-day approach as phase3)
all_dates  <- as.Date(dat_indep$dt)
min_date   <- min(all_dates, na.rm = TRUE)
max_date   <- max(all_dates, na.rm = TRUE)
occ_breaks <- seq(min_date, max_date + 7, by = 7)
n_occ      <- length(occ_breaks) - 1
station_order <- station_effort$station

# Helper: build binary (occu) or count (pcount) detection-history matrix
build_dh <- function(dat_indep, species_name, binary = TRUE) {
  mat <- matrix(0L, nrow = length(station_order), ncol = n_occ,
                dimnames = list(station_order, paste0("occ", seq_len(n_occ))))
  sp_dat <- dat_indep %>% filter(Species_can == species_name)
  if (nrow(sp_dat) == 0) return(mat)
  sp_dates <- as.Date(sp_dat$dt)
  for (j in seq_len(n_occ)) {
    in_occ <- sp_dat$station[sp_dates >= occ_breaks[j] & sp_dates < occ_breaks[j + 1]]
    if (binary) {
      mat[station_order %in% unique(in_occ), j] <- 1L
    } else {
      tab <- table(factor(in_occ, levels = station_order))
      mat[, j] <- as.integer(tab)
    }
  }
  mat
}

# Site covariates for unmarked (all numeric, scaled)
tiger_rai_stn <- dat_indep %>%
  filter(Species_can == "Tiger") %>%
  count(station, name = "tiger_det") %>%
  left_join(station_effort %>% select(station, trap_nights), by = "station") %>%
  mutate(tiger_RAI = tiger_det / trap_nights * 100)

site_covs_base <- station_effort %>%
  left_join(tiger_rai_stn %>% select(station, tiger_RAI), by = "station") %>%
  mutate(
    tiger_RAI     = coalesce(tiger_RAI, 0),
    tiger_present = as.integer(tiger_RAI > 0),
    lat_std       = as.numeric(scale(latitude)),
    lon_std       = as.numeric(scale(longitude)),
    tiger_std     = as.numeric(scale(log1p(tiger_RAI))),
    tn_std        = as.numeric(scale(log(trap_nights)))
  ) %>%
  arrange(match(station, station_order))

# ==============================================================================
# SECTION 2 — TWO-SPECIES OCCUPANCY (tiger effect on prey / competitors)
# ==============================================================================
tryCatch(
  {
    cat("\n[24] Section 2: Two-species occupancy models...\n")

    focal_species <- c("Sambar", "Barking Deer", "Gaur",
                       "Common Leopard", "Dhole")
    focal_species <- intersect(focal_species, unique(dat_indep$Species_can))

    results_2sp <- lapply(focal_species, function(sp) {
      dh <- build_dh(dat_indep, sp, binary = TRUE)

      # Align site covariates to detection history row order
      sc <- site_covs_base %>%
        arrange(match(station, rownames(dh))) %>%
        as.data.frame()

      umf <- tryCatch(
        unmarkedFrameOccu(
          y        = dh,
          siteCovs = sc %>% select(lat_std, lon_std, tiger_std, tiger_present, tn_std)
        ),
        error = function(e) { message(sprintf("[24] unmarkedFrameOccu failed for species: %s", e$message)); NULL }
      )
      if (is.null(umf)) return(NULL)

      # Null model
      m_null  <- tryCatch(occu(~ tn_std ~ 1,                            data = umf),
                          error = function(e) { message(sprintf("[24] m_null failed: %s",  e$message)); NULL })
      # Tiger covariate model
      m_tiger <- tryCatch(occu(~ tn_std ~ tiger_std,                    data = umf),
                          error = function(e) { message(sprintf("[24] m_tiger failed: %s", e$message)); NULL })
      # Full spatial model
      m_full  <- tryCatch(occu(~ tn_std ~ tiger_std + lat_std + lon_std, data = umf),
                          error = function(e) { message(sprintf("[24] m_full failed: %s",  e$message)); NULL })

      if (is.null(m_null) || is.null(m_tiger)) return(NULL)

      # Extract tiger coefficient from tiger model
      coef_tbl <- tryCatch({
        cf <- coef(m_tiger)
        se <- SE(m_tiger)
        z  <- cf / se
        p  <- 2 * pnorm(-abs(z))
        data.frame(
          species   = sp,
          parameter = names(cf),
          estimate  = cf,
          SE        = se,
          z_value   = z,
          p_value   = p,
          stringsAsFactors = FALSE
        )
      }, error = function(e) NULL)

      # AIC comparison
      aic_tbl <- tryCatch({
        mods <- list(null = m_null, tiger = m_tiger)
        if (!is.null(m_full)) mods$full <- m_full
        aics <- sapply(mods, AIC)
        data.frame(
          species = sp,
          model   = names(aics),
          AIC     = aics,
          dAIC    = aics - min(aics),
          stringsAsFactors = FALSE
        )
      }, error = function(e) NULL)

      list(coef = coef_tbl, aic = aic_tbl, species = sp)
    })

    results_2sp <- Filter(Negate(is.null), results_2sp)

    if (length(results_2sp) > 0) {
      coef_df <- bind_rows(lapply(results_2sp, `[[`, "coef")) %>%
        filter(grepl("tiger", parameter, ignore.case = TRUE)) %>%
        mutate(
          p_adj = p.adjust(p_value, method = "holm"),
          sig_adj = ifelse(p_adj < 0.05, "p < 0.05 (adj)", "ns")
        )
      aic_df  <- bind_rows(lapply(results_2sp, `[[`, "aic"))

      write_csv(coef_df, file.path(out_dir, "two_species_occ_tiger_coefs.csv"))
      write_csv(aic_df,  file.path(out_dir, "two_species_occ_aic_table.csv"))

      # Plot: tiger coefficient ± 95% CI per species
      coef_plot_df <- coef_df %>%
        mutate(
          ci_lo = estimate - 1.96 * SE,
          ci_hi = estimate + 1.96 * SE,
          sig   = ifelse(p_value < 0.05, "p < 0.05", "ns"),
          species = factor(species, levels = species[order(estimate)])
        )

      p_2sp <- ggplot(coef_plot_df, aes(x = estimate, y = species, color = sig)) +
        geom_vline(xintercept = 0, linetype = "dashed", color = "grey50") +
        geom_errorbarh(aes(xmin = ci_lo, xmax = ci_hi), height = 0.2, linewidth = 0.8) +
        geom_point(size = 3) +
        scale_color_manual(values = c("p < 0.05" = "firebrick", "ns" = "steelblue4"),
                           name = "Significance") +
        labs(
          title    = "Tiger Effect on Prey/Competitor Occupancy",
          subtitle = "Coefficient of log1p(Tiger RAI) in single-season occupancy model (occu)\nNegative = lower occupancy where tigers are more active",
          x = "Occupancy coefficient (\u03b2-tiger)",
          y = NULL
        ) +
        theme(legend.position = "bottom")

      ggsave(file.path(out_dir, "two_species_occ_tiger_effect.png"),
             p_2sp, width = 8, height = 5, dpi = 300)

      sig_sp <- coef_plot_df$species[coef_plot_df$sig == "p < 0.05" &
                                       !is.na(coef_plot_df$species)]
      cat(sprintf(
        "[24]   %d species fitted; tiger coef significant (p<0.05) in: %s\n",
        length(results_2sp),
        if (length(sig_sp) == 0) "none" else paste(sig_sp, collapse = ", ")
      ))
      cat("[24]   Saved: two_species_occ_tiger_effect.png + CSVs\n")
    }
  },
  error = function(e) message(sprintf("[24] Section 2 ERROR: %s", conditionMessage(e)))
)

# ==============================================================================
# SECTION 3 — N-MIXTURE ABUNDANCE ESTIMATION
# ==============================================================================
tryCatch(
  {
    cat("\n[24] Section 3: N-mixture abundance estimation...\n")

    # Common ungulates with enough detections for pcount
    nmix_spp <- c("Barking Deer", "Sambar", "Gaur")
    nmix_spp <- nmix_spp[nmix_spp %in% unique(dat_indep$Species_can)]

    nmix_results <- lapply(nmix_spp, function(sp) {
      cnt_dh <- build_dh(dat_indep, sp, binary = FALSE)

      sc <- site_covs_base %>%
        arrange(match(station, rownames(cnt_dh))) %>%
        as.data.frame()

      umf_p <- tryCatch(
        unmarkedFramePCount(
          y        = cnt_dh,
          siteCovs = sc %>% select(lat_std, lon_std, tiger_std, tn_std)
        ),
        error = function(e) NULL
      )
      if (is.null(umf_p)) return(NULL)

      # Fit Poisson N-mixture null model
      m_null <- tryCatch(
        pcount(~ tn_std ~ 1, data = umf_p, K = 50),
        error = function(e) NULL
      )
      # With tiger covariate on abundance
      m_tiger <- tryCatch(
        pcount(~ tn_std ~ tiger_std, data = umf_p, K = 50),
        error = function(e) NULL
      )

      if (is.null(m_null)) return(NULL)

      # Per-station abundance estimates (E[N])
      # Use @AIC slot directly — AIC() generic may not dispatch for unmarkedFitPCount
      best_m <- if (!is.null(m_tiger) && m_tiger@AIC < m_null@AIC) m_tiger else m_null
      abund <- tryCatch(predict(best_m, type = "state"), error = function(e) NULL)

      if (!is.null(abund)) {
        abund_df <- data.frame(
          station    = station_order,
          species    = sp,
          est_abund  = abund$Predicted,
          abund_SE   = abund$SE,
          abund_lo   = abund$lower,
          abund_hi   = abund$upper,
          stringsAsFactors = FALSE
        )
        return(list(abund = abund_df, m_null = m_null, m_tiger = m_tiger, species = sp))
      }
      NULL
    })

    nmix_results <- Filter(Negate(is.null), nmix_results)

    if (length(nmix_results) > 0) {
      abund_all <- bind_rows(lapply(nmix_results, `[[`, "abund")) %>%
        left_join(station_effort %>% select(station, latitude, longitude), by = "station")

      write_csv(abund_all, file.path(out_dir, "nmixture_abundance_estimates.csv"))

      # Summary plot: per-species estimated abundance distribution
      p_nmix <- ggplot(abund_all, aes(x = reorder(station, est_abund), y = est_abund,
                                       color = species)) +
        geom_point(size = 1.2, alpha = 0.7) +
        geom_errorbar(aes(ymin = abund_lo, ymax = abund_hi), width = 0, alpha = 0.3,
                      linewidth = 0.5) +
        facet_wrap(~species, scales = "free_y", ncol = 1) +
        scale_color_viridis_d(option = "turbo", guide = "none") +
        labs(
          title    = "N-Mixture Abundance Estimates per Station",
          subtitle = "Poisson pcount model; bars = 95% CI; stations ranked by estimated abundance",
          x = "Station (ranked)", y = "Estimated Abundance E[N]"
        ) +
        theme(axis.text.x = element_blank(), axis.ticks.x = element_blank())

      ggsave(file.path(out_dir, "nmixture_abundance_per_station.png"),
             p_nmix, width = 11, height = 9, dpi = 300)

      # Map top-abundance stations
      top_abund <- abund_all %>%
        filter(!is.na(latitude), !is.na(longitude)) %>%
        group_by(species) %>%
        mutate(rank_abund = rank(-est_abund)) %>%
        ungroup()

      top_sf <- top_abund %>% st_as_sf(coords = c("longitude", "latitude"), crs = 4326)

      gpkg_path <- file.path(cfg$paths$data_dir, "01_external", "spatial_data.gpkg")
      aoi <- tryCatch(
        st_read(gpkg_path, layer = "study_area", quiet = TRUE) %>%
          st_union() %>% st_transform(4326),
        error = function(e) NULL
      )

      p_abund_map <- ggplot() +
        { if (!is.null(aoi)) geom_sf(data = aoi, fill = "grey96", color = "grey60",
                                     linewidth = 0.7) } +
        geom_sf(data = top_sf, aes(color = est_abund, size = est_abund), alpha = 0.8) +
        scale_color_viridis_c(option = "plasma", name = "Est.\nAbundance") +
        scale_size_continuous(range = c(0.8, 5), guide = "none") +
        facet_wrap(~species) +
        labs(
          title    = "N-Mixture Abundance Estimates — Spatial Distribution",
          subtitle = "Poisson pcount; colour/size = E[N]"
        ) +
        theme(legend.position = "right")

      ggsave(file.path(out_dir, "nmixture_abundance_map.png"),
             p_abund_map, width = 12, height = 5, dpi = 300)

      cat(sprintf("[24]   N-mixture fitted for: %s\n",
                  paste(sapply(nmix_results, `[[`, "species"), collapse = ", ")))
      cat("[24]   Saved: nmixture_abundance_estimates.csv + 2 PNGs\n")
    }
  },
  error = function(e) message(sprintf("[24] Section 3 ERROR: %s", conditionMessage(e)))
)

# ==============================================================================
# SECTION 4 — SPATIAL AUTOCORRELATION (MORAN'S I)
# ==============================================================================
tryCatch(
  {
    cat("\n[24] Section 4: Spatial autocorrelation (Moran's I)...\n")

    # Load master station table from synthesis
    master_path <- file.path(cfg$paths$results_dir, "synthesis", "master_station_table.csv")
    master_stn  <- if (file.exists(master_path))
      read_csv(master_path, show_col_types = FALSE)
    else
      station_effort

    # Build station metric frame (only stations with valid coords)
    stn_metrics <- master_stn %>%
      filter(!is.na(latitude), !is.na(longitude)) %>%
      arrange(station)

    coords_mat <- as.matrix(stn_metrics[, c("longitude", "latitude")])

    # Tiny jitter to break identical coordinates (spdep knearneigh fails on exact duplicates)
    # Explicit character row names required by spdep >= 1.3 for nb2listw
    set.seed(42)
    coords_jitter <- coords_mat +
      matrix(runif(nrow(coords_mat) * 2, -1e-5, 1e-5), ncol = 2)
    rownames(coords_jitter) <- as.character(seq_len(nrow(coords_jitter)))

    # k-nearest neighbour spatial weights (k = 5)
    knn_nb <- knn2nb(knearneigh(coords_jitter, k = 5))
    lw     <- nb2listw(knn_nb, style = "W", zero.policy = TRUE)

    test_vars <- c("species_richness", "wildlife_RAI", "tiger_RAI",
                   "human_RAI", "BEWS", "conflict_risk")
    test_vars <- intersect(test_vars, names(stn_metrics))

    moran_results <- lapply(test_vars, function(v) {
      x <- as.numeric(stn_metrics[[v]])
      x[is.na(x)] <- median(x, na.rm = TRUE)
      mt <- tryCatch(moran.test(x, lw, alternative = "two.sided", zero.policy = TRUE),
                     error = function(e) NULL)
      if (is.null(mt)) return(NULL)
      exp_i <- as.numeric(mt$estimate["Expected"])
      var_i <- as.numeric(mt$estimate["Variance"])
      data.frame(
        variable    = v,
        moran_I     = as.numeric(mt$statistic),
        expected_I  = exp_i,
        variance    = var_i,
        z_score     = (as.numeric(mt$statistic) - exp_i) / sqrt(var_i),
        p_value     = mt$p.value,
        interpretation = case_when(
          mt$p.value < 0.05 & as.numeric(mt$statistic) > mt$estimate["Expected"] ~
            "Positive autocorrelation (clustered)",
          mt$p.value < 0.05 & as.numeric(mt$statistic) < mt$estimate["Expected"] ~
            "Negative autocorrelation (dispersed)",
          TRUE ~ "Random (no autocorrelation)"
        ),
        stringsAsFactors = FALSE
      )
    })

    moran_df <- bind_rows(Filter(Negate(is.null), moran_results))
    write_csv(moran_df, file.path(out_dir, "moran_spatial_autocorrelation.csv"))

    # Visualise Moran's I with significance
    p_moran <- ggplot(moran_df, aes(
      x = reorder(variable, moran_I),
      y = moran_I,
      fill = p_value < 0.05
    )) +
      geom_col(alpha = 0.8) +
      geom_errorbar(
        aes(ymin = moran_I - sqrt(variance) * 1.96,
            ymax = moran_I + sqrt(variance) * 1.96),
        width = 0.25, linewidth = 0.7
      ) +
      geom_hline(yintercept = unique(moran_df$expected_I),
                 linetype = "dashed", color = "grey50") +
      scale_fill_manual(
        values = c("TRUE" = "firebrick", "FALSE" = "steelblue4"),
        labels = c("TRUE" = "p < 0.05 (significant)", "FALSE" = "ns"),
        name = NULL
      ) +
      coord_flip() +
      labs(
        title    = "Spatial Autocorrelation — Moran's I",
        subtitle = "k=5 nearest-neighbour spatial weights; dashed line = expected I under H\u2080",
        x = NULL,
        y = "Moran's I"
      ) +
      theme(legend.position = "bottom")

    ggsave(file.path(out_dir, "moran_autocorrelation.png"),
           p_moran, width = 8, height = 5, dpi = 300)

    sig_vars <- moran_df$variable[moran_df$p_value < 0.05]
    cat(sprintf(
      "[24]   Moran's I significant (p<0.05): %s\n",
      if (length(sig_vars) == 0) "none" else paste(sig_vars, collapse = ", ")
    ))
    cat("[24]   Saved: moran_spatial_autocorrelation.csv + moran_autocorrelation.png\n")
  },
  error = function(e) message(sprintf("[24] Section 4 ERROR: %s", conditionMessage(e)))
)

# ==============================================================================
# SECTION 5 — DETECTION-CORRECTED SPECIES RICHNESS
# ==============================================================================
tryCatch(
  {
    cat("\n[24] Section 5: Detection-corrected species richness...\n")

    occ_path <- file.path(cfg$paths$results_dir, "occupancy_activity", "tables",
                          "occupancy_model_results.csv")
    if (!file.exists(occ_path)) {
      cat("[24]   occupancy_model_results.csv not found. Skipping.\n")
    } else {
      sp_occ <- read_csv(occ_path, show_col_types = FALSE)

      # Name normalisation
      name_fix <- c("Sambar Deer" = "Sambar", "Elephant" = "Asian Elephant")
      sp_occ   <- sp_occ %>%
        filter(!Species %in% c("Human")) %>%
        mutate(Species = coalesce(name_fix[Species], Species))

      # Per-station observed richness
      obs_rich <- dat_indep %>%
        group_by(station) %>%
        summarise(observed_richness = n_distinct(Species_can), .groups = "drop")

      # For each station + each modelled species:
      # P(false absence) = (1 - p_hat)^K where K = number of occasions station was active
      # Expected true richness = observed + Σ [ψ_hat × (1-p)^K] for undetected modelled species

      # Station active occasions: count 7-day windows where station was deployed
      stn_occ_counts <- station_effort %>%
        mutate(
          occ_count = as.integer(ceiling(trap_nights / 7))
        ) %>%
        select(station, occ_count, trap_nights)

      # Per station: which modelled species were detected?
      sp_detected_by_stn <- dat_indep %>%
        filter(Species_can %in% sp_occ$Species) %>%
        distinct(station, Species_can)

      corrected_rich <- stn_occ_counts %>%
        left_join(obs_rich, by = "station") %>%
        mutate(observed_richness = coalesce(observed_richness, 0L)) %>%
        rowwise() %>%
        mutate(
          false_absence_sum = {
            k <- occ_count
            sum(sapply(seq_len(nrow(sp_occ)), function(i) {
              sp_i <- sp_occ$Species[i]
              p_i  <- sp_occ$Detection_Probability[i]
              psi_i <- sp_occ$Occupancy_Probability[i]
              # Only count undetected species
              already_det <- sp_i %in% sp_detected_by_stn$Species_can[
                sp_detected_by_stn$station == station
              ]
              if (already_det) 0
              else psi_i * (1 - p_i)^k  # Expected false absences
            }))
          },
          corrected_richness = observed_richness + false_absence_sum
        ) %>%
        ungroup()

      write_csv(corrected_rich %>% select(
        station, trap_nights, occ_count, observed_richness,
        false_absence_sum, corrected_richness
      ), file.path(out_dir, "detection_corrected_richness.csv"))

      # Plot observed vs corrected
      p_corr <- ggplot(corrected_rich, aes(x = observed_richness, y = corrected_richness)) +
        geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "grey60") +
        geom_point(aes(color = false_absence_sum), size = 2.5, alpha = 0.75) +
        scale_color_viridis_c(option = "magma", name = "Expected\nFalse Absences", begin = 0.1) +
        labs(
          title    = "Detection-Corrected vs Observed Species Richness",
          subtitle = paste0(
            "Correction = \u03a3 [\u03c8\u1d62 \u00d7 (1\u2212p\u1d62)^K] for modelled species not detected\n",
            sprintf("%d species with occupancy estimates used (from phase3)", nrow(sp_occ))
          ),
          x = "Observed Richness",
          y = "Detection-Corrected Richness"
        ) +
        theme(legend.position = "right")

      ggsave(file.path(out_dir, "detection_corrected_richness.png"),
             p_corr, width = 8, height = 6, dpi = 300)

      mean_correction <- mean(corrected_rich$false_absence_sum, na.rm = TRUE)
      cat(sprintf(
        "[24]   Mean correction per station: +%.2f expected false absences\n",
        mean_correction
      ))
      cat("[24]   Saved: detection_corrected_richness.csv + detection_corrected_richness.png\n")
    }
  },
  error = function(e) message(sprintf("[24] Section 5 ERROR: %s", conditionMessage(e)))
)

# ==============================================================================
# SECTION 6 — CAMERA STATION DESIGN OPTIMISATION (greedy SAC)
# ==============================================================================
tryCatch(
  {
    cat("\n[24] Section 6: Camera-station design optimisation...\n")

    # Binary presence/absence per station per species
    pa_wide <- dat_indep %>%
      distinct(station, Species_can) %>%
      mutate(present = 1L) %>%
      pivot_wider(names_from = Species_can, values_from = present, values_fill = 0L)

    pa_mat <- as.matrix(pa_wide %>% select(-station))
    rownames(pa_mat) <- pa_wide$station

    total_sp <- ncol(pa_mat)

    # Greedy forward selection
    selected   <- character(0)
    remaining  <- rownames(pa_mat)
    covered    <- character(0)
    order_df   <- data.frame(
      step                = integer(0),
      station             = character(0),
      new_species         = integer(0),
      cumulative_species  = integer(0),
      cumulative_pct      = numeric(0),
      stringsAsFactors    = FALSE
    )

    while (length(remaining) > 0 && length(covered) < total_sp) {
      gains <- vapply(remaining, function(s) {
        new_sp <- setdiff(names(which(pa_mat[s, ] > 0)), covered)
        length(new_sp)
      }, integer(1))

      best   <- names(which.max(gains))
      new_sp <- setdiff(names(which(pa_mat[best, ] > 0)), covered)
      covered  <- union(covered, new_sp)
      selected <- c(selected, best)
      remaining <- setdiff(remaining, best)

      order_df <- rbind(order_df, data.frame(
        step               = length(selected),
        station            = best,
        new_species        = length(new_sp),
        cumulative_species = length(covered),
        cumulative_pct     = length(covered) / total_sp * 100,
        stringsAsFactors   = FALSE
      ))

      # Stop at full coverage (avoid infinite loop)
      if (length(new_sp) == 0 && length(covered) == total_sp) break
    }

    # Find minimum set for 90% and 95% coverage
    n_90 <- min(order_df$step[order_df$cumulative_pct >= 90], na.rm = TRUE)
    n_95 <- min(order_df$step[order_df$cumulative_pct >= 95], na.rm = TRUE)

    write_csv(order_df, file.path(out_dir, "station_optimisation_order.csv"))

    # Plot accumulation curve with thresholds
    p_opt <- ggplot(order_df, aes(x = step, y = cumulative_pct)) +
      geom_line(color = "steelblue4", linewidth = 1.0) +
      geom_point(size = 1.2, color = "steelblue4", alpha = 0.6) +
      geom_hline(yintercept = 90, linetype = "dashed", color = "firebrick", linewidth = 0.7) +
      geom_hline(yintercept = 95, linetype = "dotted", color = "darkorange", linewidth = 0.7) +
      geom_vline(xintercept = n_90, linetype = "dashed", color = "firebrick", linewidth = 0.7) +
      geom_vline(xintercept = n_95, linetype = "dotted", color = "darkorange", linewidth = 0.7) +
      annotate("text", x = n_90 + 1, y = 10, label = sprintf("90%%: %d stns", n_90),
               color = "firebrick", size = 3.2, hjust = 0) +
      annotate("text", x = n_95 + 1, y = 3, label = sprintf("95%%: %d stns", n_95),
               color = "darkorange", size = 3.2, hjust = 0) +
      labs(
        title    = "Camera Station Design Optimisation — Greedy Species Accumulation",
        subtitle = sprintf(
          "Greedy forward selection: station added = most new species at each step\n%d total species across %d stations",
          total_sp, nrow(pa_mat)
        ),
        x = "Number of Stations (in selection order)",
        y = "Cumulative Species Coverage (%)"
      )

    ggsave(file.path(out_dir, "station_optimisation_curve.png"),
           p_opt, width = 9, height = 6, dpi = 300)

    cat(sprintf(
      "[24]   %d stations needed for 90%% coverage; %d for 95%% (of %d total stations)\n",
      n_90, n_95, nrow(pa_mat)
    ))
    cat("[24]   Saved: station_optimisation_order.csv + station_optimisation_curve.png\n")
  },
  error = function(e) message(sprintf("[24] Section 6 ERROR: %s", conditionMessage(e)))
)

# ==============================================================================
# SECTION 7 — TEMPORAL CO-OCCURRENCE NETWORK (activity overlap graph)
# ==============================================================================
tryCatch(
  {
    cat("\n[24] Section 7: Temporal co-occurrence network...\n")

    overlap_path <- file.path(cfg$paths$results_dir, "community_ecology",
                              "activity_overlap_matrix.csv")
    if (!file.exists(overlap_path)) {
      cat("[24]   activity_overlap_matrix.csv not found. Skipping.\n")
    } else {
      ov_raw  <- read_csv(overlap_path, show_col_types = FALSE)
      sp_names <- ov_raw[[1]]
      ov_mat  <- as.matrix(ov_raw[, -1])
      rownames(ov_mat) <- colnames(ov_mat) <- sp_names

      # Remove diagonal + set NA to 0
      diag(ov_mat) <- 0
      ov_mat[is.na(ov_mat)] <- 0

      # High temporal overlap threshold = Dhat4 > 0.75 (strong potential competition)
      threshold  <- 0.75
      adj_mat    <- ifelse(ov_mat > threshold, ov_mat, 0)
      n_edges_pre <- sum(adj_mat > 0) / 2

      g <- graph_from_adjacency_matrix(
        adj_mat, mode = "undirected", weighted = TRUE, diag = FALSE
      )

      # Remove isolated nodes
      g <- delete_vertices(g, which(degree(g) == 0))

      if (vcount(g) < 3) {
        cat(sprintf(
          "[24]   Too few connected species (%d) at threshold %.2f. Lowering to 0.6.\n",
          vcount(g), threshold
        ))
        threshold <- 0.60
        adj_mat   <- ifelse(ov_mat > threshold, ov_mat, 0)
        g <- graph_from_adjacency_matrix(adj_mat, mode = "undirected",
                                         weighted = TRUE, diag = FALSE)
        g <- delete_vertices(g, which(degree(g) == 0))
      }

      # Add guild attribute to nodes
      lkp <- read_csv(file.path(cfg$paths$interim_dir, "species_lookup.csv"),
                      show_col_types = FALSE) %>%
        distinct(canonical_name, .keep_all = TRUE) %>%
        select(canonical_name, guild = functional_group)
      guild_vec <- lkp$guild[match(V(g)$name, lkp$canonical_name)]
      V(g)$guild <- coalesce(guild_vec, "Unknown")

      # Centrality metrics
      V(g)$degree      <- degree(g)
      V(g)$betweenness <- betweenness(g, normalized = TRUE)
      V(g)$eigenvector <- eigen_centrality(g)$vector

      # Centrality table
      centrality_df <- data.frame(
        species     = V(g)$name,
        guild       = V(g)$guild,
        degree      = V(g)$degree,
        betweenness = V(g)$betweenness,
        eigenvector = V(g)$eigenvector,
        stringsAsFactors = FALSE
      ) %>% arrange(desc(degree))

      write_csv(centrality_df, file.path(out_dir, "temporal_network_centrality.csv"))

      # Edge table
      el <- as_data_frame(g, what = "edges")
      edge_df <- data.frame(
        sp1    = el$from,
        sp2    = el$to,
        dhat4  = el$weight,
        stringsAsFactors = FALSE
      ) %>% arrange(desc(dhat4))

      write_csv(edge_df, file.path(out_dir, "temporal_network_edges.csv"))

      # ggplot network visualisation
      set.seed(42)
      lo <- layout_with_fr(g)
      node_df <- data.frame(
        x    = lo[, 1],
        y    = lo[, 2],
        name = V(g)$name,
        guild = V(g)$guild,
        deg  = V(g)$degree,
        btw  = V(g)$betweenness,
        stringsAsFactors = FALSE
      )
      edges_raw <- as_data_frame(g, what = "edges")
      node_idx  <- setNames(seq_len(vcount(g)), V(g)$name)
      edge_df_plot <- data.frame(
        x    = lo[node_idx[edges_raw$from], 1],
        y    = lo[node_idx[edges_raw$from], 2],
        xend = lo[node_idx[edges_raw$to],   1],
        yend = lo[node_idx[edges_raw$to],   2],
        weight = edges_raw$weight,
        stringsAsFactors = FALSE
      )

      guild_cols <- c(
        Carnivore = "#E31A1C", Ungulate = "#33A02C", Primate = "#6A3D9A",
        Bird      = "#FF7F00", Rodent   = "#B15928", Unknown = "grey60"
      )

      p_net <- ggplot() +
        geom_segment(data = edge_df_plot,
                     aes(x = x, y = y, xend = xend, yend = yend, alpha = weight),
                     color = "grey60", linewidth = 0.6) +
        geom_point(data = node_df,
                   aes(x = x, y = y, color = guild, size = deg + 1),
                   alpha = 0.85) +
        geom_text(data = node_df,
                  aes(x = x, y = y, label = name),
                  size = 2.2, color = "grey15", nudge_y = 0.08, check_overlap = TRUE) +
        scale_color_manual(values = guild_cols, name = "Guild") +
        scale_size_continuous(range = c(2, 8), name = "Degree") +
        scale_alpha_continuous(range = c(0.2, 0.8), guide = "none") +
        labs(
          title    = "Temporal Co-occurrence Network",
          subtitle = sprintf(
            "Dhat4 > %.2f; %d species, %d edges; node size = degree centrality",
            threshold, vcount(g), ecount(g)
          )
        ) +
        theme_void(base_size = 11) +
        theme(
          plot.title    = element_text(size = 14, face = "bold"),
          plot.subtitle = element_text(size = 10, color = "grey40"),
          legend.position = "right"
        )

      ggsave(file.path(out_dir, "temporal_cooccurrence_network.png"),
             p_net, width = 11, height = 9, dpi = 300)

      cat(sprintf(
        "[24]   Network: %d species, %d edges (Dhat4 > %.2f)\n",
        vcount(g), ecount(g), threshold
      ))
      cat(sprintf(
        "[24]   Most connected species: %s (degree = %d)\n",
        centrality_df$species[1], centrality_df$degree[1]
      ))
      cat("[24]   Saved: temporal_network_centrality.csv + temporal_network_edges.csv + PNG\n")
    }
  },
  error = function(e) message(sprintf("[24] Section 7 ERROR: %s", conditionMessage(e)))
)

cat("\n=== 24: ADVANCED MODELS COMPLETE ===\n")
cat(sprintf("Outputs written to: %s\n", out_dir))
