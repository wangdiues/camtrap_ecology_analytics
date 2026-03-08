################################################################################
# SYNTHESIS — Eight cross-stage analyses
#   1. Shared prep (load all result files, build master station table)
#   2. Conservation priority map (enhanced composite score)
#   3. Environmental correlates heatmap (covariates vs diversity metrics)
#   4. Occupancy vs RAI scatter (per species — occupancy_activity × community_ecology)
#   5. Station-level metric correlation matrix
#   6. BEWS × species richness / occupancy stability
#   7. Summary species table (manuscript Table 1)
#   8. Occupancy stability landscape (dynamic proxy × guild)
################################################################################

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(ggplot2)
  library(viridis)
  library(patchwork)
  library(scales)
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

out_dir <- file.path(cfg$paths$results_dir, "synthesis")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

res_dir <- cfg$paths$results_dir

cat("=== 23: SYNTHESIS ===\n")

# ==============================================================================
# SECTION 1 — SHARED PREP: load all result files, build master station table
# ==============================================================================

# ---- Station-level inputs ----
disturbance_path <- file.path(res_dir, "spatial_disturbance", "station_disturbance_metrics.csv")
water_path       <- file.path(res_dir, "spatial_disturbance", "station_water_distance.csv")
conflict_path    <- file.path(res_dir, "spatial_disturbance", "conflict_risk_scores.csv")
richness_path    <- file.path(res_dir, "extended",            "station_richness_chao1.csv")
bews_path        <- file.path(res_dir, "behaviormap")
prey_path        <- file.path(res_dir, "community_structure", "prey_tiger_station_table.csv")
nmds_path        <- file.path(res_dir, "community_structure", "nmds_scores.csv")
covariates_path  <- file.path(cfg$paths$data_dir, "02_interim", "covariates",
                               "station_covariates_extracted.csv")

# ---- Species-level inputs ----
occupancy_path   <- file.path(res_dir, "occupancy_activity", "tables", "occupancy_model_results.csv")
rai_matrix_path  <- file.path(res_dir, "community_ecology", "rai_matrix.csv")
dynpxy_path      <- file.path(res_dir, "extended",          "dynamic_occupancy_proxy.csv")
bayesian_path    <- file.path(res_dir, "bayesian",          "beta_binomial_occupancy_posteriors.csv")
activity_path    <- file.path(res_dir, "occupancy_activity", "tables",  "species_activity_classification.csv")
overlap_path     <- file.path(res_dir, "community_ecology", "activity_overlap_matrix.csv")
coverage_path    <- file.path(res_dir, "operational",       "species_coverage_classes.csv")
cond_diel_path   <- file.path(res_dir, "temporal_behaviour","conditional_diel_overlap_table.csv")

# Helper: safe read (returns NULL if file missing)
safe_read <- function(p, ...) {
  if (file.exists(p)) read_csv(p, show_col_types = FALSE, ...) else NULL
}

stn_dist     <- safe_read(disturbance_path)
stn_water    <- safe_read(water_path)
stn_conflict <- safe_read(conflict_path)
stn_rich     <- safe_read(richness_path)
stn_prey     <- safe_read(prey_path)
stn_nmds     <- safe_read(nmds_path)
stn_cov      <- safe_read(covariates_path)

sp_occ       <- safe_read(occupancy_path)
rai_wide     <- safe_read(rai_matrix_path)
sp_dynpxy    <- safe_read(dynpxy_path)
sp_bayes     <- safe_read(bayesian_path)
sp_act       <- safe_read(activity_path)
sp_coverage  <- safe_read(coverage_path)
sp_cond_diel <- safe_read(cond_diel_path)

# Load BEWS (CSV in behaviormap dir)
bews_csv <- list.files(bews_path, pattern = "\\.csv$", full.names = TRUE)
stn_bews <- if (length(bews_csv) > 0) read_csv(bews_csv[1], show_col_types = FALSE) else NULL

# ---- Build master station table ----
# Start from disturbance metrics (covers all 149 stations)
master_stn <- stn_dist %>%
  rename(latitude = lat, longitude = lon)

if (!is.null(stn_water)) {
  master_stn <- master_stn %>%
    left_join(stn_water %>% select(station, dist_water_m, dist_source_m, ungulate_RAI),
              by = "station")
}

if (!is.null(stn_conflict)) {
  master_stn <- master_stn %>%
    left_join(stn_conflict %>% select(station, conflict_score, human_pressure_score, conflict_risk),
              by = "station")
}

if (!is.null(stn_rich)) {
  master_stn <- master_stn %>%
    left_join(stn_rich %>% rename(station = station) %>%
                select(station, species_richness = s_obs, chao1, trap_days),
              by = "station")
}

if (!is.null(stn_bews)) {
  master_stn <- master_stn %>%
    left_join(stn_bews %>% select(station, BEWS), by = "station")
}

if (!is.null(stn_nmds)) {
  master_stn <- master_stn %>%
    left_join(stn_nmds %>% select(station, NMDS1, NMDS2, region), by = "station")
}

if (!is.null(stn_prey)) {
  master_stn <- master_stn %>%
    left_join(stn_prey %>% select(station, prey_RAI, in_tiger_territory), by = "station")
}

write_csv(master_stn, file.path(out_dir, "master_station_table.csv"))
cat(sprintf(
  "[23] Master station table: %d stations, %d columns\n",
  nrow(master_stn), ncol(master_stn)
))

# ==============================================================================
# SECTION 2 — ENHANCED CONSERVATION PRIORITY MAP
# ==============================================================================
tryCatch(
  {
    cat("\n[23] Section 2: Conservation priority map...\n")

    # Inputs: species_richness, chao1, BEWS (inverted = lower BEWS = less disturbed),
    #         tiger_RAI (keystone presence), conflict_risk (inverted = lower = safer),
    #         ungulate_RAI (prey availability), trap_nights (effort correction weight)
    req_cols <- c("species_richness", "BEWS", "tiger_RAI", "conflict_risk",
                  "ungulate_RAI", "latitude", "longitude")
    ok <- all(req_cols %in% names(master_stn)) &&
          sum(!is.na(master_stn$species_richness)) >= 10

    if (!ok) {
      cat("[23]   Insufficient columns for priority map. Skipping.\n")
    } else {
      z <- function(x) {
        x[is.na(x)] <- median(x, na.rm = TRUE)
        as.numeric(scale(x))
      }

      priority <- master_stn %>%
        filter(!is.na(latitude), !is.na(longitude)) %>%
        mutate(
          z_richness   =  z(species_richness),
          z_tiger      =  z(tiger_RAI),
          z_prey       =  z(coalesce(ungulate_RAI, 0)),
          z_bews_safe  = -z(coalesce(BEWS, 0)),          # low BEWS = ecologically stable
          z_risk_safe  = -z(coalesce(conflict_risk, 0)), # low conflict risk
          priority_score = z_richness + z_tiger + z_prey + z_bews_safe + z_risk_safe,
          priority_rank  = rank(-priority_score)
        ) %>%
        arrange(priority_rank)

      write_csv(priority %>% select(
        station, latitude, longitude,
        species_richness, tiger_RAI, ungulate_RAI, BEWS, conflict_risk,
        z_richness, z_tiger, z_prey, z_bews_safe, z_risk_safe,
        priority_score, priority_rank
      ), file.path(out_dir, "conservation_priority_enhanced.csv"))

      # Load AOI for background
      gpkg_path <- file.path(cfg$paths$data_dir, "01_external", "spatial_data.gpkg")
      aoi <- tryCatch(
        st_read(gpkg_path, layer = "study_area", quiet = TRUE) %>%
          st_union() %>% st_transform(4326),
        error = function(e) NULL
      )

      priority_sf <- priority %>%
        st_as_sf(coords = c("longitude", "latitude"), crs = 4326)

      p_priority <- ggplot() +
        { if (!is.null(aoi)) geom_sf(data = aoi, fill = "grey96", color = "grey50",
                                     linewidth = 0.8) } +
        geom_sf(data = priority_sf, aes(color = priority_score), size = 3, alpha = 0.85) +
        scale_color_viridis_c(
          option = "plasma", name = "Priority\nScore",
          labels = label_number(accuracy = 0.1)
        ) +
        # Label top 10 stations
        geom_sf_text(
          data = priority_sf %>% filter(priority_rank <= 10),
          aes(label = station), size = 2.2, color = "grey10",
          nudge_y = 0.015, check_overlap = TRUE
        ) +
        labs(
          title    = "Enhanced Conservation Priority Map",
          subtitle = paste(
            "Score = z(richness) + z(tiger RAI) + z(prey RAI)",
            "\u2212 z(BEWS) \u2212 z(conflict risk); top 10 labelled"
          )
        ) +
        theme(legend.position = "right")

      ggsave(file.path(out_dir, "conservation_priority_map.png"),
             p_priority, width = 11, height = 8, dpi = 300)

      cat(sprintf(
        "[23]   Top station: %s (score = %.2f)\n",
        priority$station[1], priority$priority_score[1]
      ))
      cat("[23]   Saved: conservation_priority_enhanced.csv + conservation_priority_map.png\n")
    }
  },
  error = function(e) message(sprintf("[23] Section 2 ERROR: %s", conditionMessage(e)))
)

# ==============================================================================
# SECTION 3 — ENVIRONMENTAL CORRELATES HEATMAP
# ==============================================================================
tryCatch(
  {
    cat("\n[23] Section 3: Environmental correlates heatmap...\n")

    if (is.null(stn_cov)) {
      cat("[23]   Covariates file not found. Skipping.\n")
    } else {
      # Join covariates with key diversity / disturbance metrics
      env_metrics <- stn_cov %>%
        select(station,
               elevation_m, bio1_ann_temp, bio12_ann_precip,
               bio4_temp_seasonality, bio15_precip_seasonality,
               dist_water_source_m, dist_major_river_m, dist_stream_m,
               dist_road_m, dist_building_m) %>%
        left_join(master_stn %>% select(
          station, species_richness, wildlife_RAI, tiger_RAI,
          human_RAI, BEWS, conflict_risk, ungulate_RAI
        ), by = "station") %>%
        filter(!is.na(species_richness))

      env_num <- env_metrics %>% select(-station)

      # Correlation matrix: env predictors (rows) × diversity outcomes (cols)
      env_pred <- c("elevation_m", "bio1_ann_temp", "bio12_ann_precip",
                    "bio4_temp_seasonality", "bio15_precip_seasonality",
                    "dist_water_source_m", "dist_major_river_m", "dist_stream_m",
                    "dist_road_m", "dist_building_m")
      div_out  <- c("species_richness", "wildlife_RAI", "tiger_RAI",
                    "human_RAI", "BEWS", "conflict_risk", "ungulate_RAI")

      # Keep only columns that exist
      env_pred <- intersect(env_pred, names(env_num))
      div_out  <- intersect(div_out,  names(env_num))

      cor_mat <- matrix(NA_real_, nrow = length(env_pred), ncol = length(div_out),
                        dimnames = list(env_pred, div_out))
      pval_mat <- cor_mat

      for (i in seq_along(env_pred)) {
        for (j in seq_along(div_out)) {
          x <- env_num[[env_pred[i]]]
          y <- env_num[[div_out[j]]]
          ok <- complete.cases(x, y)
          if (sum(ok) >= 5) {
            ct <- tryCatch(cor.test(x[ok], y[ok], method = "pearson"),
                           error = function(e) NULL)
            if (!is.null(ct)) {
              cor_mat[i, j]  <- ct$estimate
              pval_mat[i, j] <- ct$p.value
            }
          }
        }
      }

      cor_df <- as.data.frame(cor_mat) %>%
        mutate(predictor = rownames(cor_mat)) %>%
        pivot_longer(-predictor, names_to = "outcome", values_to = "r")

      pval_df <- as.data.frame(pval_mat) %>%
        mutate(predictor = rownames(pval_mat)) %>%
        pivot_longer(-predictor, names_to = "outcome", values_to = "p_value")

      cor_long <- left_join(cor_df, pval_df, by = c("predictor", "outcome")) %>%
        mutate(
          sig = case_when(
            is.na(p_value)  ~ "",
            p_value < 0.001 ~ "***",
            p_value < 0.01  ~ "**",
            p_value < 0.05  ~ "*",
            TRUE            ~ ""
          ),
          label = ifelse(is.na(r), "", paste0(sprintf("%.2f", r), sig)),
          predictor = factor(predictor, levels = rev(env_pred)),
          outcome   = factor(outcome,   levels = div_out)
        )

      write_csv(cor_long, file.path(out_dir, "environmental_correlates.csv"))

      p_cor <- ggplot(cor_long, aes(x = outcome, y = predictor, fill = r)) +
        geom_tile(color = "white", linewidth = 0.4) +
        geom_text(aes(label = label), size = 3.0, color = "grey10") +
        scale_fill_gradient2(
          low = "#2166AC", mid = "white", high = "#B2182B",
          midpoint = 0, limits = c(-1, 1), name = "Pearson r",
          na.value = "grey92"
        ) +
        scale_x_discrete(labels = c(
          species_richness = "Species\nRichness", wildlife_RAI = "Wildlife\nRAI",
          tiger_RAI = "Tiger\nRAI", human_RAI = "Human\nRAI",
          BEWS = "BEWS", conflict_risk = "Conflict\nRisk", ungulate_RAI = "Ungulate\nRAI"
        )) +
        scale_y_discrete(labels = c(
          elevation_m = "Elevation (m)", bio1_ann_temp = "Ann. Temp (°C)",
          bio12_ann_precip = "Ann. Precip (mm)", bio4_temp_seasonality = "Temp Seasonality",
          bio15_precip_seasonality = "Precip Seasonality",
          dist_water_source_m = "Dist Water Source", dist_major_river_m = "Dist Major River",
          dist_stream_m = "Dist Stream", dist_road_m = "Dist Road",
          dist_building_m = "Dist Building"
        )) +
        labs(
          title    = "Environmental Correlates of Wildlife Diversity Metrics",
          subtitle = "Pearson r; * p<0.05, ** p<0.01, *** p<0.001",
          x = NULL, y = NULL
        ) +
        theme(axis.text.x = element_text(angle = 30, hjust = 1))

      ggsave(file.path(out_dir, "environmental_correlates_heatmap.png"),
             p_cor, width = 10, height = 7, dpi = 300)

      n_sig <- sum(cor_long$sig != "" & !is.na(cor_long$r), na.rm = TRUE)
      cat(sprintf("[23]   %d significant correlations (p<0.05) out of %d pairs\n",
                  n_sig, nrow(cor_long)))
      cat("[23]   Saved: environmental_correlates.csv + environmental_correlates_heatmap.png\n")
    }
  },
  error = function(e) message(sprintf("[23] Section 3 ERROR: %s", conditionMessage(e)))
)

# ==============================================================================
# SECTION 4 — OCCUPANCY vs RAI (per species)
# ==============================================================================
tryCatch(
  {
    cat("\n[23] Section 4: Occupancy vs RAI scatter...\n")

    if (is.null(sp_occ) || is.null(rai_wide)) {
      cat("[23]   Missing occupancy_model_results.csv or rai_matrix.csv. Skipping.\n")
    } else {
      # Mean RAI per species across all stations
      mean_rai <- rai_wide %>%
        select(-station) %>%
        summarise(across(everything(), ~ mean(.x, na.rm = TRUE))) %>%
        pivot_longer(everything(), names_to = "Species", values_to = "mean_RAI")

      # Name normalisation: occupancy CSV uses slightly different names than RAI matrix
      occ_name_fix <- c(
        "Sambar Deer" = "Sambar",
        "Elephant"    = "Asian Elephant"
      )

      # Join with occupancy estimates (try direct join, then alias-corrected join)
      sp_occ_norm <- sp_occ %>%
        filter(!Species %in% c("Human")) %>%
        mutate(Species = coalesce(occ_name_fix[Species], Species))

      occ_rai <- sp_occ_norm %>%
        left_join(mean_rai, by = "Species") %>%
        filter(!is.na(mean_RAI), !is.na(Occupancy_Probability))

      # Join dynamic occupancy proxy
      if (!is.null(sp_dynpxy)) {
        occ_rai <- occ_rai %>%
          left_join(sp_dynpxy %>% select(Species, occupancy_stability),
                    by = "Species")
      } else {
        occ_rai$occupancy_stability <- NA_real_
      }

      write_csv(occ_rai, file.path(out_dir, "occupancy_vs_rai.csv"))

      ct_occ <- tryCatch(
        cor.test(log1p(occ_rai$mean_RAI), occ_rai$Occupancy_Probability, method = "pearson"),
        error = function(e) NULL
      )
      cor_label <- if (!is.null(ct_occ)) {
        sprintf("r = %.2f, p = %.3f (n = %d)",
                ct_occ$estimate, ct_occ$p.value, nrow(occ_rai))
      } else {
        sprintf("n = %d species", nrow(occ_rai))
      }

      p_occ <- ggplot(occ_rai, aes(
        x = log1p(mean_RAI), y = Occupancy_Probability
      )) +
        geom_point(
          aes(color = coalesce(occupancy_stability, 0.5)),
          size = 3, alpha = 0.8
        ) +
        geom_smooth(method = "lm", se = TRUE, color = "firebrick",
                    fill = "firebrick", alpha = 0.15, linewidth = 0.9,
                    formula = y ~ x) +
        geom_text(aes(label = Species), size = 2.3, color = "grey25",
                  nudge_y = 0.018, check_overlap = TRUE) +
        scale_color_viridis_c(
          option = "mako", name = "Occupancy\nStability", begin = 0.2, end = 0.9
        ) +
        annotate("text", x = Inf, y = -Inf, hjust = 1.05, vjust = -0.5,
                 label = cor_label, size = 3.3, color = "grey30") +
        labs(
          title    = "Single-Season Occupancy Probability vs Mean RAI",
          subtitle = "Each point = one species; colour = dynamic occupancy stability index",
          x = "log1p(Mean RAI across stations)",
          y = "Occupancy Probability (\u03c8)"
        ) +
        theme(legend.position = "right")

      ggsave(file.path(out_dir, "occupancy_vs_rai_scatter.png"),
             p_occ, width = 10, height = 7, dpi = 300)

      cat(sprintf("[23]   %d species with both occupancy and RAI data\n", nrow(occ_rai)))
      cat("[23]   Saved: occupancy_vs_rai.csv + occupancy_vs_rai_scatter.png\n")
    }
  },
  error = function(e) message(sprintf("[23] Section 4 ERROR: %s", conditionMessage(e)))
)

# ==============================================================================
# SECTION 5 — STATION-LEVEL METRIC CORRELATION MATRIX
# ==============================================================================
tryCatch(
  {
    cat("\n[23] Section 5: Station-level correlation matrix...\n")

    metric_cols <- c(
      "species_richness", "wildlife_RAI", "tiger_RAI", "human_RAI",
      "ungulate_RAI", "BEWS", "conflict_risk",
      "dist_road_m", "dist_building_m", "dist_water_m", "trap_nights"
    )
    avail_cols <- intersect(metric_cols, names(master_stn))

    if (length(avail_cols) < 4) {
      cat("[23]   Too few columns for correlation matrix. Skipping.\n")
    } else {
      mat <- master_stn %>%
        select(all_of(avail_cols)) %>%
        mutate(across(everything(), as.numeric))

      cor_m <- cor(mat, use = "pairwise.complete.obs")

      # Long form for ggplot
      cor_long2 <- as.data.frame(cor_m) %>%
        mutate(var1 = rownames(cor_m)) %>%
        pivot_longer(-var1, names_to = "var2", values_to = "r") %>%
        mutate(
          var1 = factor(var1, levels = avail_cols),
          var2 = factor(var2, levels = avail_cols)
        )

      write_csv(cor_long2, file.path(out_dir, "station_metric_correlations.csv"))

      p_cormat <- ggplot(cor_long2, aes(x = var2, y = var1, fill = r)) +
        geom_tile(color = "white", linewidth = 0.4) +
        geom_text(aes(label = sprintf("%.2f", r)), size = 2.7, color = "grey10") +
        scale_fill_gradient2(
          low = "#2166AC", mid = "white", high = "#B2182B",
          midpoint = 0, limits = c(-1, 1), name = "Pearson r"
        ) +
        scale_x_discrete(labels = function(x) gsub("_", "\n", x)) +
        scale_y_discrete(labels = function(x) gsub("_", "\n", x)) +
        labs(
          title    = "Station-Level Metric Correlation Matrix",
          subtitle = "Pairwise Pearson r (pairwise complete observations)",
          x = NULL, y = NULL
        ) +
        theme(axis.text.x = element_text(angle = 40, hjust = 1))

      ggsave(file.path(out_dir, "station_metric_correlation_matrix.png"),
             p_cormat, width = 10, height = 9, dpi = 300)

      cat(sprintf("[23]   %d x %d correlation matrix\n", length(avail_cols), length(avail_cols)))
      cat("[23]   Saved: station_metric_correlations.csv + station_metric_correlation_matrix.png\n")
    }
  },
  error = function(e) message(sprintf("[23] Section 5 ERROR: %s", conditionMessage(e)))
)

# ==============================================================================
# SECTION 6 — BEWS × RICHNESS / OCCUPANCY STABILITY
# ==============================================================================
tryCatch(
  {
    cat("\n[23] Section 6: BEWS × richness and occupancy stability...\n")

    if (!"BEWS" %in% names(master_stn) || !"species_richness" %in% names(master_stn)) {
      cat("[23]   BEWS or species_richness not in master table. Skipping.\n")
    } else {
      bews_rich <- master_stn %>%
        filter(!is.na(BEWS), !is.na(species_richness))

      # --- Plot A: BEWS vs species richness ---
      ct_br <- tryCatch(
        cor.test(bews_rich$BEWS, bews_rich$species_richness, method = "pearson"),
        error = function(e) NULL
      )
      lbl_br <- if (!is.null(ct_br))
        sprintf("r = %.2f, p = %.3f", ct_br$estimate, ct_br$p.value)
      else ""

      p_bews_rich <- ggplot(bews_rich, aes(x = BEWS, y = species_richness)) +
        geom_point(aes(color = coalesce(tiger_RAI, 0)), size = 2.5, alpha = 0.75) +
        geom_smooth(method = "lm", se = TRUE, color = "firebrick",
                    fill = "firebrick", alpha = 0.15, linewidth = 0.9,
                    formula = y ~ x) +
        scale_color_viridis_c(option = "inferno", name = "Tiger\nRAI", begin = 0.1) +
        annotate("text", x = Inf, y = -Inf, hjust = 1.05, vjust = -0.5,
                 label = lbl_br, size = 3.3, color = "grey30") +
        labs(
          title    = "BEWS Score vs Species Richness",
          subtitle = "Each point = one camera station; colour = Tiger RAI",
          x = "BEWS Score (higher = more disturbed signal)",
          y = "Species Richness (observed)"
        )

      # --- Plot B: BEWS vs conflict risk ---
      bews_crf <- master_stn %>% filter(!is.na(BEWS), !is.na(conflict_risk))

      ct_bc <- tryCatch(
        cor.test(bews_crf$BEWS, bews_crf$conflict_risk, method = "pearson"),
        error = function(e) NULL
      )
      lbl_bc <- if (!is.null(ct_bc))
        sprintf("r = %.2f, p = %.3f", ct_bc$estimate, ct_bc$p.value)
      else ""

      p_bews_crf <- ggplot(bews_crf, aes(x = BEWS, y = conflict_risk)) +
        geom_point(aes(color = coalesce(human_RAI, 0)), size = 2.5, alpha = 0.75) +
        geom_smooth(method = "lm", se = TRUE, color = "steelblue4",
                    fill = "steelblue4", alpha = 0.15, linewidth = 0.9,
                    formula = y ~ x) +
        scale_color_viridis_c(option = "mako", name = "Human\nRAI", begin = 0.2) +
        annotate("text", x = Inf, y = -Inf, hjust = 1.05, vjust = -0.5,
                 label = lbl_bc, size = 3.3, color = "grey30") +
        labs(
          title    = "BEWS Score vs Human–Wildlife Conflict Risk",
          subtitle = "Each point = one station; colour = Human RAI",
          x = "BEWS Score",
          y = "Conflict Risk Score"
        )

      p_bews_combined <- p_bews_rich / p_bews_crf +
        plot_annotation(
          title = "Behavioural Early-Warning System vs Ecological Metrics",
          theme = theme(plot.title = element_text(size = 14, face = "bold"))
        )

      ggsave(file.path(out_dir, "bews_vs_ecology_metrics.png"),
             p_bews_combined, width = 9, height = 11, dpi = 300)

      # --- Occupancy stability by BEWS quartile ---
      if (!is.null(sp_dynpxy) && !is.null(rai_wide)) {
        # For each species, mean BEWS at stations where it's detected
        sp_bews <- rai_wide %>%
          pivot_longer(-station, names_to = "Species", values_to = "RAI") %>%
          filter(RAI > 0) %>%
          left_join(master_stn %>% select(station, BEWS), by = "station") %>%
          filter(!is.na(BEWS)) %>%
          group_by(Species) %>%
          summarise(mean_BEWS_at_detection = mean(BEWS, na.rm = TRUE), .groups = "drop")

        stab_bews <- sp_dynpxy %>%
          left_join(sp_bews, by = "Species") %>%
          filter(!is.na(mean_BEWS_at_detection), !is.na(occupancy_stability))

        if (nrow(stab_bews) >= 5) {
          ct_sb <- tryCatch(
            cor.test(stab_bews$mean_BEWS_at_detection,
                     stab_bews$occupancy_stability, method = "pearson"),
            error = function(e) NULL
          )
          lbl_sb <- if (!is.null(ct_sb))
            sprintf("r = %.2f, p = %.3f (n = %d species)",
                    ct_sb$estimate, ct_sb$p.value, nrow(stab_bews))
          else ""

          p_stab <- ggplot(stab_bews, aes(
            x = mean_BEWS_at_detection, y = occupancy_stability
          )) +
            geom_point(size = 2.5, alpha = 0.8, color = "steelblue4") +
            geom_smooth(method = "lm", se = TRUE, color = "firebrick",
                        fill = "firebrick", alpha = 0.15, linewidth = 0.9,
                        formula = y ~ x) +
            geom_text(aes(label = Species), size = 2.2, color = "grey25",
                      nudge_y = 0.02, check_overlap = TRUE) +
            annotate("text", x = Inf, y = -Inf, hjust = 1.05, vjust = -0.5,
                     label = lbl_sb, size = 3.3, color = "grey30") +
            labs(
              title    = "BEWS at Detection Sites vs Dynamic Occupancy Stability",
              subtitle = "Each point = one species; stability = 1 - extinction_rate",
              x = "Mean BEWS at stations where species is detected",
              y = "Occupancy Stability Index"
            )

          ggsave(file.path(out_dir, "bews_vs_occupancy_stability.png"),
                 p_stab, width = 9, height = 7, dpi = 300)
          cat("[23]   Saved: bews_vs_occupancy_stability.png\n")
          write_csv(stab_bews, file.path(out_dir, "bews_occupancy_stability_table.csv"))
        }
      }

      cat("[23]   Saved: bews_vs_ecology_metrics.png\n")
    }
  },
  error = function(e) message(sprintf("[23] Section 6 ERROR: %s", conditionMessage(e)))
)

# ==============================================================================
# SECTION 7 — SUMMARY SPECIES TABLE (MANUSCRIPT TABLE 1)
# ==============================================================================
tryCatch(
  {
    cat("\n[23] Section 7: Summary species table (Table 1)...\n")

    if (is.null(rai_wide)) {
      cat("[23]   RAI matrix not found. Skipping.\n")
    } else {
      # Per-species: n_stations detected, mean RAI, total detections proxy
      sp_summary <- rai_wide %>%
        pivot_longer(-station, names_to = "Species", values_to = "RAI") %>%
        group_by(Species) %>%
        summarise(
          n_stations  = sum(RAI > 0, na.rm = TRUE),
          mean_RAI    = mean(RAI[RAI > 0], na.rm = TRUE),
          max_RAI     = max(RAI, na.rm = TRUE),
          .groups = "drop"
        )

      # Join occupancy
      if (!is.null(sp_occ)) {
        sp_summary <- sp_summary %>%
          left_join(sp_occ %>% rename(Species = Species) %>%
                      select(Species, Occupancy_Probability, Occupancy_SE,
                             Detection_Probability, Detection_SE),
                    by = "Species")
      }

      # Join activity classification
      if (!is.null(sp_act)) {
        sp_summary <- sp_summary %>%
          left_join(sp_act %>% select(Species, Activity_Type),
                    by = "Species")
      }

      # Join coverage class
      if (!is.null(sp_coverage)) {
        sp_summary <- sp_summary %>%
          left_join(sp_coverage %>% rename(Species = Species) %>%
                      select(Species, class),
                    by = "Species")
      }

      # Join dynamic stability
      if (!is.null(sp_dynpxy)) {
        sp_summary <- sp_summary %>%
          left_join(sp_dynpxy %>% select(Species, colonization, extinction, occupancy_stability),
                    by = "Species")
      }

      # Join Bayesian posterior occupancy (median + 95% CI)
      if (!is.null(sp_bayes)) {
        sp_summary <- sp_summary %>%
          left_join(sp_bayes %>% rename(Species = Species) %>%
                      select(Species,
                             bayes_occ_mean  = post_mean,
                             bayes_occ_ci025 = ci_2_5,
                             bayes_occ_ci975 = ci_97_5),
                    by = "Species")
      }

      # Join conditional diel overlap
      if (!is.null(sp_cond_diel)) {
        sp_summary <- sp_summary %>%
          left_join(sp_cond_diel %>% select(Species = species, diel_overlap_Dhat4 = Dhat4),
                    by = "Species")
      }

      sp_summary <- sp_summary %>%
        arrange(desc(n_stations), desc(coalesce(mean_RAI, 0)))

      write_csv(sp_summary, file.path(out_dir, "species_summary_table1.csv"))

      cat(sprintf("[23]   Table 1: %d species, %d columns\n",
                  nrow(sp_summary), ncol(sp_summary)))
      cat("[23]   Saved: species_summary_table1.csv\n")
    }
  },
  error = function(e) message(sprintf("[23] Section 7 ERROR: %s", conditionMessage(e)))
)

# ==============================================================================
# SECTION 8 — OCCUPANCY STABILITY LANDSCAPE (dynamic proxy × guild)
# ==============================================================================
tryCatch(
  {
    cat("\n[23] Section 8: Occupancy stability landscape...\n")

    if (is.null(sp_dynpxy)) {
      cat("[23]   dynamic_occupancy_proxy.csv not found. Skipping.\n")
    } else {
      # Load lookup for guild
      lookup_path <- file.path(cfg$paths$interim_dir, "species_lookup.csv")
      lkp <- read_csv(lookup_path, show_col_types = FALSE) %>%
        distinct(canonical_name, .keep_all = TRUE) %>%
        select(Species = canonical_name, guild = functional_group)

      stab <- sp_dynpxy %>%
        left_join(lkp, by = "Species") %>%
        mutate(
          guild = coalesce(guild, "Unknown"),
          guild = if_else(guild %in% c("Human", "Domestic"), "Unknown", guild)
        ) %>%
        filter(guild != "Unknown") %>%
        arrange(guild, desc(occupancy_stability))

      # --- Plot A: bubble chart colonization vs extinction, bubble = stability ---
      p_stab_land <- ggplot(stab, aes(
        x = colonization, y = extinction,
        color = guild, size = occupancy_stability
      )) +
        geom_point(alpha = 0.75) +
        geom_text(aes(label = Species), size = 2.0, color = "grey25",
                  nudge_y = 0.025, check_overlap = TRUE) +
        scale_color_viridis_d(option = "turbo", name = "Guild") +
        scale_size_continuous(name = "Stability", range = c(1.5, 8)) +
        geom_vline(xintercept = 0.5, linetype = "dashed", color = "grey60", linewidth = 0.5) +
        geom_hline(yintercept = 0.5, linetype = "dashed", color = "grey60", linewidth = 0.5) +
        labs(
          title    = "Dynamic Occupancy Stability Landscape",
          subtitle = "Quadrants: top-left = low col. / high ext. (declining); bottom-right = high col. / low ext. (recovering)\nBubble size = occupancy stability (1 \u2212 extinction)",
          x = "Colonisation Rate",
          y = "Extinction Rate"
        ) +
        theme(legend.position = "right")

      # --- Plot B: per-guild stability boxplot ---
      p_guild_stab <- ggplot(stab, aes(
        x = reorder(guild, -occupancy_stability, FUN = median),
        y = occupancy_stability,
        fill = guild
      )) +
        geom_boxplot(alpha = 0.7, show.legend = FALSE, outlier.alpha = 0.5) +
        geom_jitter(aes(color = guild), width = 0.15, size = 1.5,
                    alpha = 0.6, show.legend = FALSE) +
        scale_fill_viridis_d(option = "turbo") +
        scale_color_viridis_d(option = "turbo") +
        labs(
          title    = "Occupancy Stability by Functional Guild",
          subtitle = "Stability = 1 \u2212 extinction rate (dynamic occupancy proxy)",
          x = "Functional Guild",
          y = "Occupancy Stability"
        ) +
        theme(axis.text.x = element_text(angle = 30, hjust = 1))

      p_stab_combined <- p_stab_land / p_guild_stab +
        plot_layout(heights = c(3, 2))

      ggsave(file.path(out_dir, "occupancy_stability_landscape.png"),
             p_stab_combined, width = 11, height = 13, dpi = 300)

      write_csv(stab, file.path(out_dir, "occupancy_stability_by_guild.csv"))

      cat(sprintf(
        "[23]   %d species across %d guilds; most stable guild: %s\n",
        nrow(stab),
        n_distinct(stab$guild),
        stab %>% group_by(guild) %>%
          summarise(med = median(occupancy_stability)) %>%
          slice_max(med, n = 1) %>% pull(guild)
      ))
      cat("[23]   Saved: occupancy_stability_landscape.png + occupancy_stability_by_guild.csv\n")
    }
  },
  error = function(e) message(sprintf("[23] Section 8 ERROR: %s", conditionMessage(e)))
)

cat("\n=== 23: SYNTHESIS COMPLETE ===\n")
cat(sprintf("Outputs written to: %s\n", out_dir))
