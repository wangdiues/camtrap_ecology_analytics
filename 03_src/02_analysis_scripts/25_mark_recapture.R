################################################################################
# MARK-RECAPTURE — Spatially Explicit Capture-Recapture (SECR)
#   Reads individual ID annotations produced by the user, then estimates:
#   1. Shared prep — load annotations + station covariates
#   2. Data summary — recapture rates, detection events per individual
#   3. SECR model — density D, detection g0, movement scale sigma (secr pkg)
#   4. Abundance — N = D × survey area; 95% CI
#   5. Spatial use — per-individual detection maps, home range sigma plot
#   6. Detection function — half-normal detection vs distance to home range
#   7. Species comparison — Tiger vs Leopard side-by-side density estimates
#
# REQUIRES: 02_data/02_interim/individual_id_annotation_template.csv
#           with individual_id column filled in by the user.
#
# Run after annotating: "$RSCRIPT" run_stage.R mark_recapture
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
  library(sf)
  library(secr)
})

select    <- dplyr::select
filter    <- dplyr::filter
mutate    <- dplyr::mutate
arrange   <- dplyr::arrange
summarise <- dplyr::summarise
group_by  <- dplyr::group_by
ungroup   <- dplyr::ungroup
left_join <- dplyr::left_join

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

# Helper: safely extract parameter from secr predict() output.
# In secr >= 4.6, predict() returns a single data.frame (rows = parameters);
# in older versions it returned a named list of data.frames.
secr_param <- function(ests, param, col = "estimate") {
  if (is.data.frame(ests)) {
    # New format: rows named "D", "g0", "sigma" (or by position)
    rn <- trimws(rownames(ests))
    idx <- which(rn == param)
    if (length(idx) == 0) idx <- switch(param, D = 1L, g0 = 2L, sigma = 3L)
    as.numeric(ests[idx, col])
  } else if (is.list(ests) && !is.null(ests[[param]])) {
    as.numeric(ests[[param]][[col]])
  } else NA_real_
}

out_dir <- file.path(cfg$paths$results_dir, "mark_recapture")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

cat("=== 25: MARK-RECAPTURE (SECR) ===\n")

# Shared species colour + label maps used throughout all sections
sp_colours <- c(tiger = "#D73027", common_leopard = "#4575B4", elephant = "#1A9850")
sp_labels  <- c(tiger = "Tiger",   common_leopard = "Common Leopard",
                elephant = "Asian Elephant")

# ==============================================================================
# SECTION 1 — LOAD ANNOTATIONS + STATION COVARIATES
# ==============================================================================

# Primary source: auto_id output (tiger + leopard + elephant after Python pipeline).
# Fallback: human-reviewed template copy.
auto_id_path <- file.path(out_dir, "auto_id", "auto_id_annotation.csv")
annot_path   <- file.path(cfg$paths$interim_dir,
                          "individual_id_annotation_template.csv")

if (file.exists(auto_id_path)) {
  cat(sprintf("[25] Reading annotations from auto_id output: %s\n", auto_id_path))
  annot_raw <- read_csv(auto_id_path, show_col_types = FALSE)
} else if (file.exists(annot_path)) {
  cat(sprintf("[25] Reading annotations from template: %s\n", annot_path))
  annot_raw <- read_csv(annot_path, show_col_types = FALSE)
} else {
  stop(paste0(
    "[25] No annotation file found.\n",
    "      Run: python 05_tools/02_diagnostic/extract_individual_ids.py\n",
    "      or fill: ", annot_path
  ))
}

# Check individual_id column is filled
n_total    <- nrow(annot_raw)
n_annotated <- sum(!is.na(annot_raw$individual_id) & annot_raw$individual_id != "")

cat(sprintf("[25] Annotation file: %d rows, %d with individual_id filled (%.0f%%)\n",
            n_total, n_annotated, 100 * n_annotated / n_total))

if (n_annotated == 0) {
  stop(paste0(
    "[25] No individual IDs found in annotation file.\n",
    "      Open 02_data/02_interim/individual_id_annotation_template.csv,\n",
    "      fill the individual_id column, and re-run this stage."
  ))
}

# Keep only annotated, usable images
annot <- annot_raw %>%
  filter(!is.na(individual_id), individual_id != "") %>%
  filter(is.na(image_quality) | !image_quality %in% c("UNUSABLE")) %>%
  mutate(
    datetime = as.POSIXct(paste(date, time), format = "%Y-%m-%d %H:%M:%S", tz = "UTC"),
    date_dt  = as.Date(date)
  ) %>%
  filter(!is.na(datetime))

cat(sprintf("[25] Usable annotated detections: %d\n", nrow(annot)))

# Station coordinates
station_effort <- read_csv(cfg$paths$cleaned_data_file, show_col_types = FALSE) %>%
  distinct(station, latitude, longitude, setup_date, retrieval_date) %>%
  filter(!is.na(latitude), !is.na(longitude))

# ==============================================================================
# SECTION 2 — DATA SUMMARY
# ==============================================================================
tryCatch({
  cat("\n[25] Section 2: Data summary...\n")

  # Per-species summary
  sp_summary <- annot %>%
    group_by(species) %>%
    summarise(
      n_images      = n(),
      n_individuals = n_distinct(individual_id),
      n_stations    = n_distinct(station),
      n_detections  = n_distinct(paste(individual_id, station, date)),
      .groups = "drop"
    )
  write_csv(sp_summary, file.path(out_dir, "species_summary.csv"))
  print(sp_summary)

  # Per-individual detection frequency
  ind_freq <- annot %>%
    group_by(species, individual_id) %>%
    summarise(
      n_images   = n(),
      n_stations = n_distinct(station),
      n_days     = n_distinct(date),
      date_first = min(date_dt, na.rm = TRUE),
      date_last  = max(date_dt, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    arrange(species, desc(n_stations))

  write_csv(ind_freq, file.path(out_dir, "individual_detection_summary.csv"))

  # Recapture frequency histogram
  p_freq <- ggplot(ind_freq, aes(x = n_stations, fill = species)) +
    geom_histogram(binwidth = 1, color = "white", alpha = 0.85) +
    facet_wrap(~species, scales = "free_y",
               labeller = labeller(species = sp_labels)) +
    scale_fill_manual(values = sp_colours, guide = "none") +
    labs(
      title    = "Individual Recapture Frequency",
      subtitle = "Number of stations where each individual was detected",
      x = "Number of Stations (recaptures)",
      y = "Number of Individuals"
    )

  ggsave(file.path(out_dir, "individual_recapture_frequency.png"),
         p_freq, width = 9, height = 5, dpi = 300)

  for (sp_i in sp_summary$species) {
    lbl <- sp_labels[sp_i]
    if (is.na(lbl)) lbl <- sp_i
    cat(sprintf("[25]   %-20s %d individuals at %d stations\n",
                paste0(lbl, ":"),
                sum(ind_freq$species == sp_i),
                sp_summary$n_stations[sp_summary$species == sp_i]))
  }
  cat("[25]   Saved: species_summary.csv + individual_detection_summary.csv\n")
}, error = function(e) message(sprintf("[25] Section 2 ERROR: %s", conditionMessage(e))))

# ==============================================================================
# SECTION 3 — SECR MODEL FITTING
# ==============================================================================
# Helper: build secr capthist + fit model for one species
fit_secr_species <- function(sp_name, occasion_days = 7) {
  sp_annot <- annot %>%
    filter(species == sp_name)

  if (n_distinct(sp_annot$individual_id) < 3) {
    message(sprintf("[25]   %s: fewer than 3 individuals — skipping SECR", sp_name))
    return(NULL)
  }

  # Define occasions (weekly windows) — clamp to sensible survey window
  all_dates <- sp_annot$date_dt
  all_dates <- all_dates[!is.na(all_dates) &
                           all_dates >= as.Date("2020-01-01") &
                           all_dates <= as.Date("2025-12-31")]
  if (length(all_dates) == 0) {
    message(sprintf("[25]   %s: no valid dates found", sp_name)); return(NULL)
  }
  min_date   <- min(all_dates)
  max_date   <- max(all_dates)
  occ_breaks <- seq(min_date, max_date + occasion_days, by = occasion_days)
  n_occ      <- length(occ_breaks) - 1
  cat(sprintf("[25]   %s date range: %s to %s → %d occasions\n",
              sp_name, min_date, max_date, n_occ))

  # Apply independence filter: one detection per individual per station per occasion
  sp_indep <- sp_annot %>%
    mutate(occasion = as.integer(cut(date_dt, breaks = occ_breaks,
                                     labels = FALSE, right = FALSE))) %>%
    filter(!is.na(occasion)) %>%
    # One record per individual × station × occasion
    distinct(individual_id, station, occasion, .keep_all = TRUE)

  if (nrow(sp_indep) == 0) {
    message(sprintf("[25]   %s: no detections after independence filter", sp_name))
    return(NULL)
  }

  # Station detector coordinates (in metres via UTM zone 46N for Bhutan)
  stn_coords <- station_effort %>%
    filter(station %in% unique(sp_indep$station)) %>%
    st_as_sf(coords = c("longitude", "latitude"), crs = 4326) %>%
    st_transform(32646) %>%          # UTM zone 46N
    mutate(
      x = st_coordinates(.)[, 1],
      y = st_coordinates(.)[, 2]
    ) %>%
    st_drop_geometry() %>%
    select(station, x, y)

  # Build secr traps object
  traps_df <- as.data.frame(stn_coords[, c("x", "y")])
  rownames(traps_df) <- stn_coords$station
  traps_obj <- read.traps(data = traps_df, detector = "proximity")

  # Drop detections at stations with no coordinates (not in stn_coords / traps_obj)
  # This prevents "failed to match capture locations to detector sites" from make.capthist
  sp_indep <- sp_indep %>% filter(station %in% stn_coords$station)
  if (nrow(sp_indep) == 0) {
    message(sprintf("[25]   %s: no detections remain after coordinate filter", sp_name))
    return(NULL)
  }
  n_coord_dropped <- n_distinct(sp_annot$station) - n_distinct(sp_indep$station)
  if (n_coord_dropped > 0) {
    message(sprintf("[25]   %s: dropped %d station(s) with no coordinates",
                    sp_name, n_coord_dropped))
  }

  # Build capture matrix: rows = individual, cols = occasion, cell = station name or 0
  # secr capthist format: list of matrices (one per session) or single matrix
  individuals <- sort(unique(sp_indep$individual_id))
  cap_matrix  <- matrix(0L,
    nrow = length(individuals),
    ncol = n_occ,
    dimnames = list(individuals, paste0("occ", seq_len(n_occ)))
  )

  # For proximity detectors: capture history is occasions × individuals × detectors
  # Use make.capthist from a data.frame: session, ID, occasion, trap
  cap_df <- sp_indep %>%
    select(individual_id, occasion, station) %>%
    mutate(session = 1L) %>%
    rename(ID = individual_id, trap = station) %>%
    select(session, ID, occasion, trap) %>%
    as.data.frame()

  capthist_obj <- tryCatch(
    make.capthist(cap_df, traps_obj, fmt = "trapID", noccasions = n_occ),
    error = function(e) {
      message(sprintf("[25]   %s capthist error: %s", sp_name, conditionMessage(e)))
      NULL
    }
  )
  if (is.null(capthist_obj)) return(NULL)

  cat(sprintf("[25]   %s: %d individuals, %d occasions, %d detections\n",
              sp_name, length(individuals), n_occ, nrow(sp_indep)))

  # Habitat mask: trapbuffer with species-appropriate scale
  # Tiger     sigma ~5-10 km → buffer 4×sigma = 30 km
  # Leopard   sigma ~2-5 km  → buffer 4×sigma = 15 km
  # Elephant  sigma ~10-25km → buffer 4×sigma = 50 km (wide-ranging herds)
  buf_m <- dplyr::case_when(
    grepl("tiger",    sp_name, ignore.case = TRUE) ~ 30000,
    grepl("elephant", sp_name, ignore.case = TRUE) ~ 50000,
    TRUE ~ 15000
  )
  mask_obj <- tryCatch(
    make.mask(traps_obj, buffer = buf_m, type = "trapbuffer", spacing = 2000),
    error = function(e) NULL
  )

  # Fit null SECR model (half-normal detection function)
  # sigma in metres; D in individuals / hectare (convert later)
  m_null <- tryCatch(
    secr.fit(capthist_obj,
             mask     = mask_obj,
             model    = list(D ~ 1, g0 ~ 1, sigma ~ 1),
             detectfn = "HN",        # half-normal
             trace    = FALSE,
             ncores   = 1),
    error = function(e) {
      message(sprintf("[25]   %s SECR fit error: %s", sp_name, conditionMessage(e)))
      NULL
    }
  )

  list(
    capthist = capthist_obj,
    traps    = traps_obj,
    model    = m_null,
    sp_indep = sp_indep,
    n_occ    = n_occ,
    stn_coords = stn_coords
  )
}

secr_results <- list()
for (sp in c("tiger", "common_leopard", "elephant")) {
  tryCatch({
    cat(sprintf("\n[25] Section 3: Fitting SECR for %s...\n", sp))
    res <- fit_secr_species(sp)
    if (!is.null(res)) secr_results[[sp]] <- res
  }, error = function(e) message(sprintf("[25] Section 3 ERROR (%s): %s", sp, conditionMessage(e))))
}

# ==============================================================================
# SECTION 4 — DENSITY AND ABUNDANCE ESTIMATES
# ==============================================================================
tryCatch({
  cat("\n[25] Section 4: Density and abundance estimates...\n")

  if (length(secr_results) == 0) {
    cat("[25]   No SECR models fitted. Skipping.\n")
  } else {
    density_rows <- list()

    for (sp in names(secr_results)) {
      res <- secr_results[[sp]]
      if (is.null(res$model)) next

      m <- res$model

      # Extract parameter estimates
      ests <- tryCatch(predict(m), error = function(e) NULL)
      if (is.null(ests)) next

      # D is in individuals/hectare; convert to /100km²
      D_ha    <- secr_param(ests, "D", "estimate")
      D_se_ha <- secr_param(ests, "D", "SE.estimate")
      D_lo_ha <- secr_param(ests, "D", "lcl")
      D_hi_ha <- secr_param(ests, "D", "ucl")

      D_per100km2    <- D_ha    * 10000
      D_se_per100km2 <- D_se_ha * 10000
      D_lo_per100km2 <- D_lo_ha * 10000
      D_hi_per100km2 <- D_hi_ha * 10000

      # Survey area (convex hull of station coordinates + sigma buffer)
      sigma_m <- secr_param(ests, "sigma", "estimate")
      stn_sf  <- res$stn_coords %>%
        st_as_sf(coords = c("x", "y"), crs = 32646)
      survey_area_ha <- tryCatch({
        hull <- st_convex_hull(st_union(stn_sf))
        hull_buf <- st_buffer(hull, dist = 2 * sigma_m)
        as.numeric(st_area(hull_buf)) / 10000
      }, error = function(e) NA_real_)

      N_est <- D_ha * survey_area_ha
      N_lo  <- D_lo_ha * survey_area_ha
      N_hi  <- D_hi_ha * survey_area_ha

      density_rows[[sp]] <- data.frame(
        species            = sp,
        n_individuals      = summary(res$capthist)$counts["n", 1],
        n_stations         = nrow(res$stn_coords),
        n_occasions        = res$n_occ,
        D_per_ha           = round(D_ha, 6),
        D_SE_per_ha        = round(D_se_ha, 6),
        D_per_100km2       = round(D_per100km2, 4),
        D_lo_95_per_100km2 = round(D_lo_per100km2, 4),
        D_hi_95_per_100km2 = round(D_hi_per100km2, 4),
        sigma_m            = round(sigma_m, 1),
        g0                 = round(secr_param(ests, "g0", "estimate"), 4),
        survey_area_ha     = round(survey_area_ha, 1),
        N_est              = round(N_est, 1),
        N_lo_95            = round(N_lo, 1),
        N_hi_95            = round(N_hi, 1),
        AIC                = round(as.numeric(AIC(m)$AIC), 2),
        stringsAsFactors   = FALSE
      )

      cat(sprintf(
        "[25]   %-18s D = %.4f/ha (%.2f/100km²; 95%%CI: %.2f–%.2f) | sigma=%.0fm | N~%.0f\n",
        sp, D_ha, D_per100km2, D_lo_per100km2, D_hi_per100km2, sigma_m, N_est
      ))
    }

    if (length(density_rows) > 0) {
      density_df <- bind_rows(density_rows)
      write_csv(density_df, file.path(out_dir, "secr_density_estimates.csv"))

      # Density comparison plot
      p_dens <- ggplot(density_df, aes(
        x    = reorder(species, D_per_100km2),
        y    = D_per_100km2,
        fill = species
      )) +
        geom_col(alpha = 0.85, width = 0.5) +
        geom_errorbar(aes(ymin = D_lo_95_per_100km2, ymax = D_hi_95_per_100km2),
                      width = 0.15, linewidth = 0.8) +
        scale_fill_manual(values = sp_colours, labels = sp_labels, guide = "none") +
        scale_x_discrete(labels = sp_labels) +
        labs(
          title    = "SECR Density Estimates — South Central Bhutan 2022",
          subtitle = "Half-normal detection function; bars = 95% CI; D in individuals/100 km²",
          x = NULL, y = "Density (individuals / 100 km²)"
        )

      ggsave(file.path(out_dir, "secr_density_comparison.png"),
             p_dens, width = 7, height = 5, dpi = 300)

      cat("[25]   Saved: secr_density_estimates.csv + secr_density_comparison.png\n")
    }
  }
}, error = function(e) message(sprintf("[25] Section 4 ERROR: %s", conditionMessage(e))))

# ==============================================================================
# SECTION 5 — SPATIAL USE: PER-INDIVIDUAL DETECTION MAPS
# ==============================================================================
tryCatch({
  cat("\n[25] Section 5: Spatial detection maps...\n")

  gpkg_path <- file.path(cfg$paths$data_dir, "01_external", "spatial_data.gpkg")
  aoi <- tryCatch(
    st_read(gpkg_path, layer = "study_area", quiet = TRUE) %>%
      st_union() %>% st_transform(4326),
    error = function(e) NULL
  )

  for (sp in names(secr_results)) {
    res <- secr_results[[sp]]
    sp_label <- sp_labels[sp]
    if (is.na(sp_label)) sp_label <- sp

    sp_indep <- res$sp_indep %>%
      left_join(station_effort %>% select(station, latitude, longitude), by = "station")

    ind_stn <- sp_indep %>%
      group_by(individual_id) %>%
      summarise(
        n_det      = n(),
        n_stations = n_distinct(station),
        .groups = "drop"
      ) %>%
      arrange(desc(n_stations))

    # Only map individuals detected at ≥ 2 stations (have movement info)
    multi_ind <- ind_stn$individual_id[ind_stn$n_stations >= 2]

    if (length(multi_ind) == 0) {
      cat(sprintf("[25]   %s: no individuals detected at ≥2 stations. Skipping map.\n", sp))
      next
    }

    det_sf <- sp_indep %>%
      filter(individual_id %in% multi_ind,
             !is.na(latitude), !is.na(longitude)) %>%
      st_as_sf(coords = c("longitude", "latitude"), crs = 4326)

    # Colour palette: up to 20 individuals
    n_ind  <- length(multi_ind)
    pal    <- scales::hue_pal()(min(n_ind, 20))

    p_map <- ggplot() +
      { if (!is.null(aoi)) geom_sf(data = aoi, fill = "grey96",
                                   color = "grey60", linewidth = 0.7) } +
      geom_sf(data = det_sf %>% filter(individual_id %in% multi_ind[seq_len(min(n_ind, 20))]),
              aes(color = individual_id), size = 2.5, alpha = 0.8) +
      scale_color_manual(values = pal, name = "Individual") +
      labs(
        title    = sprintf("%s — Detection Locations per Individual", sp_label),
        subtitle = sprintf(
          "%d individuals detected at ≥2 stations shown | points = detection events",
          min(n_ind, 20)
        )
      ) +
      theme(legend.position = "right",
            legend.key.size = unit(0.4, "cm"),
            legend.text     = element_text(size = 7))

    fn <- sprintf("spatial_detections_%s.png", gsub(" ", "_", sp))
    ggsave(file.path(out_dir, fn), p_map, width = 10, height = 8, dpi = 300)
    cat(sprintf("[25]   %s: saved %s (%d multi-station individuals)\n", sp_label, fn, n_ind))
  }
}, error = function(e) message(sprintf("[25] Section 5 ERROR: %s", conditionMessage(e))))

# ==============================================================================
# SECTION 6 — DETECTION FUNCTION PLOT
# ==============================================================================
tryCatch({
  cat("\n[25] Section 6: Detection function plots...\n")

  if (length(secr_results) == 0) {
    cat("[25]   No SECR models. Skipping.\n")
  } else {
    det_fn_rows <- list()

    for (sp in names(secr_results)) {
      res <- secr_results[[sp]]
      if (is.null(res$model)) next

      ests <- tryCatch(predict(res$model), error = function(e) NULL)
      if (is.null(ests)) next

      g0    <- secr_param(ests, "g0",    "estimate")
      sigma <- secr_param(ests, "sigma", "estimate")

      # Half-normal detection function: g(d) = g0 * exp(-d²/(2σ²))
      d_seq <- seq(0, sigma * 4, length.out = 200)
      g_d   <- g0 * exp(-d_seq^2 / (2 * sigma^2))

      det_fn_rows[[sp]] <- data.frame(
        species = sp,
        distance_m = d_seq,
        detection_prob = g_d
      )
    }

    if (length(det_fn_rows) > 0) {
      det_fn_df <- bind_rows(det_fn_rows)

      p_detfn <- ggplot(det_fn_df, aes(x = distance_m / 1000, y = detection_prob,
                                        color = species)) +
        geom_line(linewidth = 1.2) +
        scale_color_manual(values = sp_colours, labels = sp_labels, name = "Species") +
        scale_y_continuous(limits = c(0, 1), labels = percent_format()) +
        labs(
          title    = "SECR Detection Function — Half-Normal",
          subtitle = "g(d) = g₀ × exp(−d² / 2σ²); d = distance from home range centre to detector",
          x = "Distance from Home Range Centre (km)",
          y = "Detection Probability g(d)"
        )

      ggsave(file.path(out_dir, "secr_detection_function.png"),
             p_detfn, width = 8, height = 5, dpi = 300)
      cat("[25]   Saved: secr_detection_function.png\n")
    }
  }
}, error = function(e) message(sprintf("[25] Section 6 ERROR: %s", conditionMessage(e))))

# ==============================================================================
# SECTION 7 — SIGMA (HOME RANGE SCALE) COMPARISON
# ==============================================================================
tryCatch({
  cat("\n[25] Section 7: Home range scale summary...\n")

  if (length(secr_results) == 0) {
    cat("[25]   No SECR models. Skipping.\n")
  } else {
    sigma_rows <- list()

    for (sp in names(secr_results)) {
      res <- secr_results[[sp]]
      if (is.null(res$model)) next

      ests <- tryCatch(predict(res$model), error = function(e) NULL)
      if (is.null(ests)) next

      sigma_m  <- secr_param(ests, "sigma", "estimate")
      sigma_lo <- secr_param(ests, "sigma", "lcl")
      sigma_hi <- secr_param(ests, "sigma", "ucl")

      # Effective Detection Radius (EDR) = sigma × sqrt(2π) / 2 for HN
      edr_m <- sigma_m * sqrt(2 * pi) / 2
      # MMDM (Mean Maximum Distance Moved) proxy = 2 * sigma
      mmdm_proxy_km <- 2 * sigma_m / 1000

      sigma_rows[[sp]] <- data.frame(
        species        = sp,
        sigma_m        = round(sigma_m, 1),
        sigma_lo_m     = round(sigma_lo, 1),
        sigma_hi_m     = round(sigma_hi, 1),
        EDR_m          = round(edr_m, 1),
        MMDM_proxy_km  = round(mmdm_proxy_km, 2),
        g0             = round(secr_param(ests, "g0", "estimate"), 4),
        g0_lo          = round(secr_param(ests, "g0", "lcl"), 4),
        g0_hi          = round(secr_param(ests, "g0", "ucl"), 4),
        stringsAsFactors = FALSE
      )

      cat(sprintf("[25]   %-18s sigma=%.0fm (%.0f-%.0fm), EDR=%.0fm, MMDM~%.1fkm\n",
                  sp, sigma_m, sigma_lo, sigma_hi, edr_m, mmdm_proxy_km))
    }

    if (length(sigma_rows) > 0) {
      sigma_df <- bind_rows(sigma_rows)
      write_csv(sigma_df, file.path(out_dir, "secr_sigma_homerange.csv"))

      p_sigma <- ggplot(sigma_df, aes(
        x    = reorder(species, sigma_m),
        y    = sigma_m / 1000,   # km
        fill = species,
        ymin = sigma_lo_m / 1000,
        ymax = sigma_hi_m / 1000
      )) +
        geom_col(alpha = 0.85, width = 0.5) +
        geom_errorbar(width = 0.15, linewidth = 0.8) +
        scale_fill_manual(values = sp_colours, guide = "none") +
        scale_x_discrete(labels = sp_labels) +
        labs(
          title    = "SECR Movement Scale (σ) — Half-Normal Detection",
          subtitle = "σ = distance where detection probability drops to g₀/e; bars = 95% CI",
          x = NULL, y = "σ (km)"
        )

      ggsave(file.path(out_dir, "secr_sigma_comparison.png"),
             p_sigma, width = 7, height = 5, dpi = 300)
      cat("[25]   Saved: secr_sigma_homerange.csv + secr_sigma_comparison.png\n")
    }
  }
}, error = function(e) message(sprintf("[25] Section 7 ERROR: %s", conditionMessage(e))))

cat("\n=== 25: MARK-RECAPTURE COMPLETE ===\n")
cat(sprintf("Outputs written to: %s\n", out_dir))
