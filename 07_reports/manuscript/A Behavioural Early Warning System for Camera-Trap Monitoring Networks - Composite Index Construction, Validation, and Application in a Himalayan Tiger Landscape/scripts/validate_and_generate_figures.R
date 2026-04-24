#!/usr/bin/env Rscript
# Paper E: BEWS Validation Analyses + Missing Figures
# Implements: Permutation test, Subsampling sensitivity, LOO-CV
# Plus: Component correlation matrix (Fig S1), Study area map (Fig 1b)

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(ggplot2)
  library(sf)
  library(tidyr)
})

set.seed(42)
theme_set(theme_bw(base_size = 12))

proj  <- "F:/camtrap_ecology_analytics"
fig_d <- file.path(
  proj,
  "07_reports/manuscript/A Behavioural Early Warning System for Camera-Trap Monitoring Networks - Composite Index Construction, Validation, and Application in a Himalayan Tiger Landscape/figures"
)
tab_d <- file.path(
  proj,
  "07_reports/manuscript/A Behavioural Early Warning System for Camera-Trap Monitoring Networks - Composite Index Construction, Validation, and Application in a Himalayan Tiger Landscape/tables"
)
dir.create(fig_d, showWarnings = FALSE, recursive = TRUE)
dir.create(tab_d, showWarnings = FALSE, recursive = TRUE)

# ── Load data ─────────────────────────────────────────────────────────────────
bews <- read_csv(file.path(proj, "08_results/behaviormap/behaviormap_station_metrics.csv"),
                 show_col_types = FALSE)
stations <- read_csv(file.path(proj, "08_results/synthesis/master_station_table.csv"),
                     show_col_types = FALSE)
elev <- read_csv(file.path(proj, "02_data/02_interim/station_elevation.csv"),
                 show_col_types = FALSE)
bioclim <- read_csv(file.path(proj, "02_data/02_interim/station_bioclim.csv"),
                    show_col_types = FALSE)

bews_full <- bews |>
  left_join(stations |> select(station, species_richness, wildlife_RAI, trap_nights,
                                dist_road_m, dist_building_m, region),
            by = "station") |>
  left_join(elev, by = "station") |>
  left_join(bioclim |> select(station, bio1, bio12, bio15), by = "station")

cat(sprintf("Loaded %d stations with BEWS scores\n", nrow(bews_full)))
cat(sprintf("BEWS range: %.2f to %.2f\n", min(bews_full$BEWS, na.rm=TRUE),
            max(bews_full$BEWS, na.rm=TRUE)))

# ═══════════════════════════════════════════════════════════════════════════════
# VALIDATION 1: Permutation Test
# Shuffle BEWS component z-scores across stations → null distribution of variance
# ═══════════════════════════════════════════════════════════════════════════════
cat("\n=== Validation 1: Permutation Test ===\n")

observed_var <- var(bews_full$BEWS, na.rm = TRUE)
cat(sprintf("Observed BEWS variance: %.4f\n", observed_var))

n_perm <- 999
null_vars <- numeric(n_perm)

# Get the z-score columns
z_cols <- c("PAI_z", "RT50_z", "dH_z", "FDI_z", "DPG_z")
z_mat  <- as.matrix(bews_full[, z_cols])

for (i in seq_len(n_perm)) {
  # Shuffle each z-score column independently (breaks spatial structure)
  shuffled <- apply(z_mat, 2, sample)
  # Recompute BEWS as row-wise mean of non-NA shuffled z-scores
  bews_null <- apply(shuffled, 1, function(x) mean(x, na.rm = TRUE))
  null_vars[i] <- var(bews_null, na.rm = TRUE)
}

perm_p <- mean(null_vars >= observed_var)
cat(sprintf("Permutation p-value: %.4f (observed > %.1f%% of null)\n",
            perm_p, (1 - perm_p) * 100))

# Save results
write_csv(data.frame(
  test = "permutation",
  observed_variance = observed_var,
  null_mean = mean(null_vars),
  null_95th = quantile(null_vars, 0.95),
  p_value = perm_p,
  n_permutations = n_perm
), file.path(tab_d, "table6_permutation_test.csv"))

# Plot: histogram of null distribution with observed line
perm_df <- data.frame(null_variance = null_vars)
p_perm <- ggplot(perm_df, aes(x = null_variance)) +
  geom_histogram(bins = 40, fill = "grey70", colour = "white") +
  geom_vline(xintercept = observed_var, colour = "#BC6C25", linewidth = 1.2, linetype = "solid") +
  geom_vline(xintercept = quantile(null_vars, 0.95), colour = "grey40",
             linewidth = 0.8, linetype = "dashed") +
  annotate("text", x = observed_var, y = Inf, label = sprintf("Observed\n(p = %.3f)", perm_p),
           hjust = -0.1, vjust = 1.5, colour = "#BC6C25", size = 4) +
  labs(
    x = "BEWS variance (permuted)",
    y = "Frequency"
  )
ggsave(file.path(fig_d, "fig7_permutation_null.png"), p_perm,
       width = 8, height = 5, dpi = 300)
cat("Fig 7 saved.\n")

# ═══════════════════════════════════════════════════════════════════════════════
# VALIDATION 2: Subsampling Sensitivity
# Remove % of z-score data → recompute BEWS → rank correlation with full
# ═══════════════════════════════════════════════════════════════════════════════
cat("\n=== Validation 2: Subsampling Sensitivity ===\n")

full_bews <- bews_full$BEWS
removal_pcts <- c(20, 40, 60, 80)
n_rep <- 100

subsamp_results <- data.frame()
for (pct in removal_pcts) {
  rhos <- numeric(n_rep)
  for (r in seq_len(n_rep)) {
    # For each station, randomly set pct% of z-score values to NA
    z_sub <- z_mat
    for (j in seq_len(ncol(z_sub))) {
      valid_idx <- which(!is.na(z_sub[, j]))
      n_remove  <- round(length(valid_idx) * pct / 100)
      if (n_remove > 0) {
        remove_idx <- sample(valid_idx, n_remove)
        z_sub[remove_idx, j] <- NA
      }
    }
    bews_sub <- apply(z_sub, 1, function(x) mean(x, na.rm = TRUE))
    rhos[r] <- cor(full_bews, bews_sub, use = "complete.obs", method = "spearman")
  }
  subsamp_results <- rbind(subsamp_results, data.frame(
    removal_pct = pct,
    mean_rho    = mean(rhos, na.rm = TRUE),
    sd_rho      = sd(rhos, na.rm = TRUE),
    ci_lower    = quantile(rhos, 0.025, na.rm = TRUE),
    ci_upper    = quantile(rhos, 0.975, na.rm = TRUE)
  ))
  cat(sprintf("  %d%% removal: rho = %.3f (95%% CI: %.3f - %.3f)\n",
              pct, mean(rhos, na.rm=TRUE),
              quantile(rhos, 0.025, na.rm=TRUE), quantile(rhos, 0.975, na.rm=TRUE)))
}

write_csv(subsamp_results, file.path(tab_d, "table5_subsampling_sensitivity.csv"))

# Plot subsampling curve
p_sub <- ggplot(subsamp_results, aes(x = removal_pct, y = mean_rho)) +
  geom_ribbon(aes(ymin = ci_lower, ymax = ci_upper), fill = "#2D6A4F", alpha = 0.2) +
  geom_line(colour = "#2D6A4F", linewidth = 1) +
  geom_point(colour = "#2D6A4F", size = 3) +
  geom_hline(yintercept = 0.7, linetype = "dashed", colour = "grey50") +
  annotate("text", x = 75, y = 0.72, label = "r = 0.7 threshold", colour = "grey40", size = 3.5) +
  scale_x_continuous(breaks = removal_pcts, labels = paste0(removal_pcts, "%")) +
  scale_y_continuous(limits = c(0, 1)) +
  labs(
    x = "Data removed (%)",
    y = "Spearman rank correlation with full BEWS"
  )
ggsave(file.path(fig_d, "fig8_subsampling_curve.png"), p_sub,
       width = 7, height = 5, dpi = 300)
cat("Fig 8 saved.\n")

# ═══════════════════════════════════════════════════════════════════════════════
# VALIDATION 3: Leave-One-Out Cross-Validation
# ═══════════════════════════════════════════════════════════════════════════════
cat("\n=== Validation 3: LOO-CV ===\n")

loocv_data <- bews_full |>
  filter(!is.na(BEWS) & !is.na(elevation_m) & !is.na(bio1) & !is.na(dist_road_m)) |>
  select(station, BEWS, elevation_m, bio1, bio12, dist_road_m, dist_building_m, trap_nights)

n_cv <- nrow(loocv_data)
predicted <- numeric(n_cv)

for (i in seq_len(n_cv)) {
  train <- loocv_data[-i, ]
  test  <- loocv_data[i, ]
  fit   <- lm(BEWS ~ elevation_m + bio1 + bio12 + dist_road_m + trap_nights, data = train)
  predicted[i] <- predict(fit, newdata = test)
}

observed_cv <- loocv_data$BEWS
rmse <- sqrt(mean((observed_cv - predicted)^2))
ss_res <- sum((observed_cv - predicted)^2)
ss_tot <- sum((observed_cv - mean(observed_cv))^2)
r2_cv  <- 1 - ss_res / ss_tot

cat(sprintf("LOO-CV RMSE: %.4f\n", rmse))
cat(sprintf("LOO-CV R2:   %.4f\n", r2_cv))

write_csv(data.frame(
  metric = c("RMSE", "R2", "n_stations"),
  value  = c(rmse, r2_cv, n_cv)
), file.path(tab_d, "tableS3_loocv_results.csv"))

# Plot predicted vs observed
cv_df <- data.frame(observed = observed_cv, predicted = predicted)
p_cv <- ggplot(cv_df, aes(x = observed, y = predicted)) +
  geom_point(alpha = 0.5, colour = "#2D6A4F") +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "grey50") +
  geom_smooth(method = "lm", colour = "#BC6C25", fill = "#BC6C25", alpha = 0.2) +
  annotate("text", x = min(observed_cv) + 0.5, y = max(predicted) - 0.2,
           label = sprintf("R\u00b2 = %.3f\nRMSE = %.3f", r2_cv, rmse),
           hjust = 0, size = 4) +
  labs(
    x = "Observed BEWS",
    y = "Predicted BEWS (LOO-CV)"
  ) +
  coord_equal()
ggsave(file.path(fig_d, "figS3_loocv_scatter.png"), p_cv,
       width = 7, height = 7, dpi = 300)
cat("Fig S3 saved.\n")

# ═══════════════════════════════════════════════════════════════════════════════
# SUPPLEMENTARY FIGURES
# ═══════════════════════════════════════════════════════════════════════════════

# ── Fig S1: Component correlation matrix ─────────────────────────────────────
cat("\nGenerating Fig S1: Component correlation matrix\n")

z_df <- bews_full |> select(all_of(z_cols))
z_complete <- z_df[complete.cases(z_df), ]

if (nrow(z_complete) >= 10) {
  cor_mat <- cor(z_complete, use = "pairwise.complete.obs")
  cor_long <- as.data.frame(as.table(cor_mat)) |>
    rename(Var1 = 1, Var2 = 2, Correlation = 3) |>
    mutate(
      Var1 = gsub("_z$", "", Var1),
      Var2 = gsub("_z$", "", Var2)
    )

  pS1 <- ggplot(cor_long, aes(x = Var1, y = Var2, fill = Correlation)) +
    geom_tile(colour = "white") +
    geom_text(aes(label = round(Correlation, 2)), size = 4) +
    scale_fill_gradient2(low = "#2D6A4F", mid = "white", high = "#BC6C25",
                         midpoint = 0, limits = c(-1, 1)) +
    labs(x = NULL, y = NULL) +
    theme(axis.text.x = element_text(angle = 45, hjust = 1))
  ggsave(file.path(fig_d, "figS1_component_correlations.png"), pS1,
         width = 7, height = 6, dpi = 300)
  cat("Fig S1 saved.\n")
} else {
  cat("Warning: too few complete cases for component correlation matrix\n")
  # Make a simpler version with pairwise complete
  cor_mat <- cor(z_df, use = "pairwise.complete.obs")
  cor_long <- as.data.frame(as.table(cor_mat)) |>
    rename(Var1 = 1, Var2 = 2, Correlation = 3) |>
    mutate(
      Var1 = gsub("_z$", "", Var1),
      Var2 = gsub("_z$", "", Var2)
    )
  pS1 <- ggplot(cor_long, aes(x = Var1, y = Var2, fill = Correlation)) +
    geom_tile(colour = "white") +
    geom_text(aes(label = round(Correlation, 2)), size = 4) +
    scale_fill_gradient2(low = "#2D6A4F", mid = "white", high = "#BC6C25",
                         midpoint = 0, limits = c(-1, 1)) +
    labs(x = NULL, y = NULL) +
    theme(axis.text.x = element_text(angle = 45, hjust = 1))
  ggsave(file.path(fig_d, "figS1_component_correlations.png"), pS1,
         width = 7, height = 6, dpi = 300)
  cat("Fig S1 saved (pairwise).\n")
}

# ── Fig S2: Component spatial maps ───────────────────────────────────────────
cat("Generating Fig S2: Component spatial maps\n")

gpkg <- file.path(proj, "02_data/01_external/spatial_data.gpkg")
aoi  <- st_read(gpkg, layer = "study_area", quiet = TRUE) |>
  st_zm(drop = TRUE, what = "ZM") |> st_transform(4326)

bews_sf <- st_as_sf(bews_full |> filter(!is.na(latitude)),
                    coords = c("longitude", "latitude"), crs = 4326)

make_comp_map <- function(col_name, title) {
  vals <- bews_sf[[col_name]]
  if (all(is.na(vals))) return(NULL)
  ggplot() +
    geom_sf(data = aoi, fill = "grey95", colour = "grey40") +
    geom_sf(data = bews_sf |> filter(!is.na(.data[[col_name]])),
            aes(colour = .data[[col_name]]), size = 2) +
    scale_colour_viridis_c(option = "turbo", name = gsub("_z$", "", col_name)) +
    labs(title = title) +
    theme(axis.text = element_blank(), axis.ticks = element_blank(),
          legend.position = "right")
}

library(patchwork)
maps <- list(
  make_comp_map("PAI_z",  "Predator Activity (PAI)"),
  make_comp_map("dH_z",   "Shannon Diversity (dH)"),
  make_comp_map("FDI_z",  "Functional Diversity (FDI)"),
  make_comp_map("DPG_z",  "Diel Partitioning (DPG)"),
  make_comp_map("RT50_z", "Return Time (RT50)")
)
maps <- maps[!sapply(maps, is.null)]

if (length(maps) >= 2) {
  pS2 <- wrap_plots(maps, ncol = 2)
  ggsave(file.path(fig_d, "figS2_component_maps.png"), pS2,
         width = 12, height = ceiling(length(maps)/2) * 5, dpi = 300)
  cat("Fig S2 saved.\n")
}

# ── Study area map (Fig 1 alt) ──────────────────────────────────────────────
cat("Generating study area map\n")
sta_sf <- st_as_sf(bews_full |> filter(!is.na(latitude)),
                   coords = c("longitude", "latitude"), crs = 4326)

p_map <- ggplot() +
  geom_sf(data = aoi, fill = "grey95", colour = "grey40", linewidth = 0.5) +
  geom_sf(data = sta_sf, aes(colour = BEWS), size = 2.5, alpha = 0.85) +
  scale_colour_viridis_c(option = "turbo", name = "BEWS") +
  labs(x = "Longitude", y = "Latitude") +
  theme(legend.position = "right", panel.grid.minor = element_blank())
ggsave(file.path(fig_d, "fig1_bews_spatial_map.png"), p_map,
       width = 9, height = 7, dpi = 300)
cat("Study area BEWS map saved.\n")

cat("\n=== All figures and validations complete ===\n")
