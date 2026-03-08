# ================================================================================
# PHASE 3: SINGLE-SEASON OCCUPANCY MODELS
# ================================================================================
# Purpose: Single-species occupancy modeling for camera trap data
# Analysis: Detection probability, occupancy estimation, and model validation
# ================================================================================

# Load required packages
library(unmarked)
library(dplyr)
library(ggplot2)
library(readr)
library(lubridate)
library(AICcmodavg)
library(MuMIn)
library(broom)
library(gridExtra)
library(corrplot)
library(furrr)

set.seed(42)  # reproducibility: parboot parametric bootstrap
# Use sequential within crew workers to avoid nested parallelism on Windows.
# Stage-level parallelism is already provided by crew in _targets.R.
plan(sequential)

# ── Output directories ─────────────────────────────────────────────────────────
fig_dir <- file.path(cfg$paths$results_dir, "occupancy_activity", "figures")
tbl_dir <- file.path(cfg$paths$results_dir, "occupancy_activity", "tables")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

# ── Publication-quality theme ──────────────────────────────────────────────────
theme_set(
  theme_bw(base_size = 12) +
    theme(
      plot.title       = element_text(size = 14, face = "bold"),
      plot.subtitle    = element_text(size = 11, color = "grey40"),
      axis.title       = element_text(size = 12, face = "bold"),
      axis.text        = element_text(size = 10, color = "black"),
      legend.title     = element_text(size = 11, face = "bold"),
      legend.text      = element_text(size = 10),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(color = "grey85", linewidth = 0.4),
      strip.background = element_rect(fill = "grey95", color = "grey70"),
      strip.text       = element_text(size = 10, face = "bold"),
      plot.margin      = ggplot2::margin(8, 8, 8, 8)
    )
)

# Goodness-of-fit statistics for unmarked occupancy models (used by parboot)
fitstats <- function(fm) {
  observed <- getY(fm@data)
  expected <- fitted(fm)
  resids   <- residuals(fm)
  sse      <- sum(resids^2, na.rm = TRUE)
  chisq    <- sum((observed - expected)^2 / expected, na.rm = TRUE)
  freeTuke <- sum((sqrt(observed) - sqrt(expected))^2, na.rm = TRUE)
  c(SSE = sse, Chisq = chisq, freemanTukey = freeTuke)
}

cat("=== PHASE 3: SINGLE-SEASON OCCUPANCY MODELS ===\n")

# ================================================================================
# 1. LOAD AND PREPARE DATA
# ================================================================================

# Load cleaned data
data <- read_csv(cfg$paths$cleaned_data_file)

# Join real DEM elevation (12.5 m DRUKREF 03; extracted by 23_extract_dem_elevation.R)
elev_path <- file.path(dirname(cfg$paths$cleaned_data_file), "station_elevation.csv")
if (file.exists(elev_path)) {
  station_elev <- read_csv(elev_path, show_col_types = FALSE)
  data <- left_join(data, station_elev, by = "station")
  cat(sprintf("[03] DEM elevation joined: %d stations, range %.0f-%.0f m\n",
              sum(!is.na(station_elev$elevation_m)),
              min(station_elev$elevation_m, na.rm = TRUE),
              max(station_elev$elevation_m, na.rm = TRUE)))
} else {
  warning("[03] station_elevation.csv not found — using latitude proxy. Run 23_extract_dem_elevation.R")
  data$elevation_m <- data$latitude * 100
}

# Join WorldClim bioclimatic covariates (250 m DRUKREF 03; extracted by 24_extract_bioclim_covariates.R)
# Key variables used in occupancy models:
#   bio1  = Annual Mean Temperature (°C)   — site climate suitability
#   bio12 = Annual Precipitation (mm)       — site climate suitability
#   bio15 = Precipitation Seasonality (CV)  — detection variability proxy
bio_path <- file.path(dirname(cfg$paths$cleaned_data_file), "station_bioclim.csv")
if (file.exists(bio_path)) {
  station_bio <- read_csv(bio_path, show_col_types = FALSE) %>%
    select(station, bio1, bio12, bio15)
  data <- left_join(data, station_bio, by = "station")
  # Impute the 2 stations outside bioclim extent with column medians
  data <- data %>%
    mutate(
      bio1  = ifelse(is.na(bio1),  median(bio1,  na.rm = TRUE), bio1),
      bio12 = ifelse(is.na(bio12), median(bio12, na.rm = TRUE), bio12),
      bio15 = ifelse(is.na(bio15), median(bio15, na.rm = TRUE), bio15)
    )
  cat(sprintf("[03] Bioclim joined: bio1 %.1f-%.1f °C | bio12 %.0f-%.0f mm | bio15 %.0f-%.0f CV\n",
              min(data$bio1, na.rm=TRUE), max(data$bio1, na.rm=TRUE),
              min(data$bio12, na.rm=TRUE), max(data$bio12, na.rm=TRUE),
              min(data$bio15, na.rm=TRUE), max(data$bio15, na.rm=TRUE)))
} else {
  warning("[03] station_bioclim.csv not found. Run 24_extract_bioclim_covariates.R")
  data$bio1  <- NA_real_
  data$bio12 <- NA_real_
  data$bio15 <- NA_real_
}

# Add temporal covariates
data <- data %>%
  mutate(
    julian_day = yday(DateTimeOriginal),
    hour = hour(DateTimeOriginal),
    month = month(DateTimeOriginal),
    week = week(DateTimeOriginal),

    # Standardize temporal variables (important for model convergence)
    julian_day_std = scale(julian_day)[,1],
    hour_std = scale(hour)[,1],
    week_std = scale(week)[,1],

    # Seasonal variables
    season = case_when(
      month %in% c(12, 1, 2) ~ "Winter",
      month %in% c(3, 4, 5) ~ "Spring",
      month %in% c(6, 7, 8) ~ "Summer",
      month %in% c(9, 10, 11) ~ "Autumn"
    ),

    # Time of day categories
    time_period = case_when(
      hour >= 6 & hour < 12 ~ "Morning",
      hour >= 12 & hour < 18 ~ "Afternoon",
      hour >= 18 & hour < 24 ~ "Evening",
      hour >= 0 & hour < 6 ~ "Night"
    )
  )

# Species selection: >= 500 detections for single-species occupancy modeling.
# With 7-day occasions (~50 occasions), 500 detections provides >= 10 detections
# per occasion on average, following MacKenzie et al. (2006) power recommendations.
species_counts <- data %>%
  count(Species, sort = TRUE)

target_species <- species_counts %>%
  filter(n >= 500) %>%
  head(5) %>%  # Focus on top 5 species
  pull(Species)

cat("Target species for occupancy modeling:\n")
print(species_counts %>% filter(Species %in% target_species))

# ================================================================================
# 2. CREATE DETECTION HISTORIES AND COVARIATES
# ================================================================================

cat("\n=== CREATING DETECTION HISTORIES ===\n")

# Function to create detection history for a species
create_detection_history <- function(species_name, sampling_days = 7) {

  cat("Processing", species_name, "...\n")

  # Filter data for the species
  species_data <- data %>%
    filter(Species == species_name)

  # Get all stations with this species
  stations_with_species <- unique(species_data$station)
  all_stations <- unique(data$station)

  # Create sampling occasions (weekly sampling periods)
  min_date <- min(data$Date)
  max_date <- max(data$Date)
  date_range <- seq(min_date, max_date, by = sampling_days)

  # Create detection history matrix
  det_history <- matrix(0, nrow = length(all_stations), ncol = length(date_range)-1)
  rownames(det_history) <- all_stations
  colnames(det_history) <- paste0("Week_", 1:(length(date_range)-1))

  # Fill detection history
  for(i in 1:(length(date_range)-1)) {
    period_start <- date_range[i]
    period_end <- date_range[i+1] - 1

    detections_in_period <- species_data %>%
      filter(Date >= period_start & Date <= period_end) %>%
      distinct(station) %>%
      pull(station)

    det_history[detections_in_period, i] <- 1
  }

  # Create site covariates
  site_covs <- data %>%
    group_by(station) %>%
    summarise(
      latitude = first(latitude),
      longitude = first(longitude),
      # DEM elevation from 02_data/01_external/dem/dem_bhutan.tif (DRUKREF 03, 12.5 m).
      # Falls back to latitude*100 proxy if station_elevation.csv is missing.
      elevation = first(elevation_m),
      total_detections = n(),
      species_richness = n_distinct(Species),
      # WorldClim bioclimatic covariates (250 m; extracted by 24_extract_bioclim_covariates.R)
      bio1  = first(bio1),   # Annual Mean Temperature (°C)
      bio12 = first(bio12),  # Annual Precipitation (mm)
      bio15 = first(bio15),  # Precipitation Seasonality (CV)
      .groups = 'drop'
    ) %>%
    arrange(match(station, all_stations)) %>%
    mutate(
      # Standardize continuous covariates
      lat_std  = scale(latitude)[,1],
      lon_std  = scale(longitude)[,1],
      elev_std = scale(elevation)[,1],
      det_std  = scale(log(total_detections + 1))[,1],
      rich_std = scale(species_richness)[,1],
      # Standardize bioclim covariates
      bio1_std  = if (all(is.na(bio1)))  rep(0, n()) else scale(bio1)[,1],
      bio12_std = if (all(is.na(bio12))) rep(0, n()) else scale(bio12)[,1],
      bio15_std = if (all(is.na(bio15))) rep(0, n()) else scale(bio15)[,1]
    )

  # Create detection covariates (occasion-specific)
  det_covs <- array(NA, dim = c(length(all_stations), length(date_range)-1, 4))
  dimnames(det_covs) <- list(all_stations,
                             paste0("Week_", 1:(length(date_range)-1)),
                             c("julian_day", "temperature", "effort", "moon_phase"))

  # Pre-compute scaled julian days across all occasions (avoids NaN from scale(scalar))
  n_occ <- length(date_range) - 1
  occ_jdays  <- yday(date_range[-length(date_range)])
  scaled_jdays <- if (n_occ > 1) as.vector(scale(occ_jdays)) else rep(0, n_occ)

  # Station-level effort: scaled trap nights (setup → retrieval span).
  # Effort varies by station but is assumed constant across occasions within a station.
  # Per-occasion failure data (SD swaps, battery deaths) is unavailable.
  # See 06_docs/known_limitations.md (Constant detection effort).
  tn_raw <- data %>%
    group_by(station) %>%
    summarise(
      s = suppressWarnings(min(as.Date(setup_date),    na.rm = TRUE)),
      r = suppressWarnings(max(as.Date(retrieval_date), na.rm = TRUE)),
      .groups = "drop"
    ) %>%
    mutate(tn = pmax(as.numeric(r - s), 1))
  tn_vec <- tn_raw$tn[match(all_stations, tn_raw$station)]
  tn_vec[is.na(tn_vec)] <- median(tn_vec, na.rm = TRUE)  # impute missing with median
  tn_scaled <- tn_vec / max(tn_vec, na.rm = TRUE)        # rescale to [0, 1]

  # Fill detection covariates
  for(i in seq_len(n_occ)) {
    det_covs[, i, "julian_day"] <- scaled_jdays[i]
    # Temperature proxy: peak shifted to day ~220 (mid-August, Bhutan monsoon peak)
    det_covs[, i, "temperature"] <- sin(2 * pi * (occ_jdays[i] - 40) / 365)
    det_covs[, i, "effort"]      <- tn_scaled  # station-varying: scaled trap nights
    det_covs[, i, "moon_phase"]  <- sin(2 * pi * i / 4)  # Moon phase proxy
  }

  return(list(
    detection_history = det_history,
    site_covariates = site_covs,
    detection_covariates = det_covs,
    species = species_name,
    n_stations = nrow(det_history),
    n_occasions = ncol(det_history)
  ))
}

# Create detection histories for all target species (parallel across species)
det_data_list <- future_map(target_species, create_detection_history,
                            .options = furrr_options(seed = TRUE))
names(det_data_list) <- target_species

# ================================================================================
# 3. SINGLE-SPECIES OCCUPANCY MODELING
# ================================================================================

cat("\n=== FITTING OCCUPANCY MODELS ===\n")

# Function to fit occupancy models for a species
fit_occupancy_models <- function(det_data) {

  species_name <- det_data$species
  cat("\nFitting occupancy models for", species_name, "...\n")

  # Create unmarkedFrameOccu object
  # siteCovs include DEM elevation and WorldClim bioclim variables
  has_bioclim <- !all(is.na(det_data$site_covariates$bio1_std))
  site_cov_cols <- c("lat_std", "lon_std", "elev_std", "det_std", "rich_std")
  if (has_bioclim) site_cov_cols <- c(site_cov_cols, "bio1_std", "bio12_std", "bio15_std")

  umf <- unmarkedFrameOccu(
    y = det_data$detection_history,
    siteCovs = det_data$site_covariates %>%
      select(all_of(site_cov_cols)),
    obsCovs = list(
      julian = det_data$detection_covariates[,,"julian_day"],
      temp   = det_data$detection_covariates[,,"temperature"],
      effort = det_data$detection_covariates[,,"effort"]
    )
  )

  # Model set: different combinations of covariates
  models <- list()

  # Null model
  models[["null"]] <- occu(~ 1 ~ 1, data = umf)

  # Detection covariates only
  models[["p_julian"]]      <- occu(~ julian ~ 1,         data = umf)
  models[["p_temp"]]        <- occu(~ temp ~ 1,           data = umf)
  models[["p_effort"]]      <- occu(~ effort ~ 1,         data = umf)
  models[["p_julian_temp"]] <- occu(~ julian + temp ~ 1,  data = umf)

  # Occupancy covariates only — terrain + location
  models[["psi_lat"]]      <- occu(~ 1 ~ lat_std,            data = umf)
  models[["psi_lon"]]      <- occu(~ 1 ~ lon_std,            data = umf)
  models[["psi_elev"]]     <- occu(~ 1 ~ elev_std,           data = umf)
  models[["psi_rich"]]     <- occu(~ 1 ~ rich_std,           data = umf)
  models[["psi_lat_elev"]] <- occu(~ 1 ~ lat_std + elev_std, data = umf)

  # Occupancy covariates — WorldClim climate (fitted only when bioclim available)
  if (has_bioclim) {
    models[["psi_temp_clim"]]   <- occu(~ 1 ~ bio1_std,              data = umf)
    models[["psi_precip"]]      <- occu(~ 1 ~ bio12_std,             data = umf)
    models[["psi_prec_season"]] <- occu(~ 1 ~ bio15_std,             data = umf)
    models[["psi_climate"]]     <- occu(~ 1 ~ bio1_std + bio12_std,  data = umf)
    models[["psi_elev_climate"]]<- occu(~ 1 ~ elev_std + bio1_std + bio12_std, data = umf)
  }

  # Combined models
  if (has_bioclim) {
    models[["global"]] <- occu(
      ~ julian + temp ~ lat_std + elev_std + bio1_std + bio12_std + rich_std, data = umf)
    models[["best_p_best_psi"]] <- occu(
      ~ julian + temp ~ lat_std + bio1_std + bio12_std, data = umf)
  } else {
    models[["global"]]          <- occu(~ julian + temp ~ lat_std + elev_std + rich_std, data = umf)
    models[["best_p_best_psi"]] <- occu(~ julian + temp ~ lat_std + rich_std,            data = umf)
  }

  # Handle model fitting errors
  fitted_models <- list()
  for(model_name in names(models)) {
    tryCatch({
      fitted_models[[model_name]] <- models[[model_name]]
    }, error = function(e) {
      cat("Warning: Model", model_name, "failed to converge\n")
    })
  }

  if(length(fitted_models) == 0) {
    cat("Error: No models converged for", species_name, "\n")
    return(NULL)
  }

  # Model selection
  model_selection <- aictab(fitted_models, modnames = names(fitted_models))

  # Get best model — use $Modnames, not rownames() which returns "1","2",...
  best_model <- fitted_models[[as.character(model_selection$Modnames[1])]]

  return(list(
    species = species_name,
    models = fitted_models,
    model_selection = model_selection,
    best_model = best_model,
    umf = umf
  ))
}

# Fit models for all target species (parallel across species)
occupancy_results_raw <- future_map(det_data_list, fit_occupancy_models,
                                    .options = furrr_options(seed = TRUE))
occupancy_results <- Filter(Negate(is.null), occupancy_results_raw)

# ================================================================================
# 4. MODEL VALIDATION AND GOODNESS-OF-FIT
# ================================================================================

cat("\n=== MODEL VALIDATION ===\n")

# Function to perform goodness-of-fit test
perform_gof_test <- function(model_result) {

  species_name <- model_result$species
  best_model <- model_result$best_model

  cat("Goodness-of-fit test for", species_name, "...\n")

  # Parametric bootstrap GOF test
  tryCatch({
    gof_result <- parboot(best_model, fitstats, nsim = 1000, report = 100)

    # Compute p-value: proportion of simulated stats >= observed
    p_val <- mean(gof_result@t.star[, 1] >= gof_result@t0[1], na.rm = TRUE)
    # c-hat = observed / expected (Burnham & Anderson 2002)
    chat  <- gof_result@t0[1] / mean(gof_result@t.star[, 1], na.rm = TRUE)
    return(list(
      species = species_name,
      gof_pvalue = p_val,
      chat = chat,
      adequate_fit = p_val > 0.05
    ))
  }, error = function(e) {
    cat("GOF test failed for", species_name, ":", e$message, "\n")
    return(NULL)
  })
}

# Perform GOF tests (parallel across species; parboot within each is single-threaded)
gof_results_raw <- future_map(occupancy_results, perform_gof_test,
                              .options = furrr_options(seed = TRUE))
gof_results <- Filter(Negate(is.null), gof_results_raw)

# ================================================================================
# 5. EXTRACT AND VISUALIZE RESULTS
# ================================================================================

cat("\n=== EXTRACTING RESULTS ===\n")

# Function to extract model results
extract_results <- function(model_result) {

  species_name <- model_result$species
  best_model <- model_result$best_model

  # Extract occupancy and detection estimates
  occupancy_est <- predict(best_model, type = "state")
  detection_est <- predict(best_model, type = "det")

  # Model summary
  model_summary <- summary(best_model)

  return(list(
    species = species_name,
    occupancy_probability = mean(occupancy_est$Predicted),
    occupancy_se = mean(occupancy_est$SE),
    detection_probability = mean(detection_est$Predicted),
    detection_se = mean(detection_est$SE),
    model_summary = model_summary,
    model_selection = model_result$model_selection
  ))
}

# Extract results for all species (parallel)
species_results <- future_map(occupancy_results, extract_results,
                              .options = furrr_options(seed = TRUE))

# Create summary table
results_summary <- data.frame(
  Species = sapply(species_results, function(x) x$species),
  Occupancy_Probability = round(sapply(species_results, function(x) x$occupancy_probability), 3),
  Occupancy_SE = round(sapply(species_results, function(x) x$occupancy_se), 3),
  Detection_Probability = round(sapply(species_results, function(x) x$detection_probability), 3),
  Detection_SE = round(sapply(species_results, function(x) x$detection_se), 3),
  stringsAsFactors = FALSE
)

cat("OCCUPANCY MODEL RESULTS SUMMARY:\n")
print(results_summary)

# ================================================================================
# 6. VISUALIZATION
# ================================================================================

cat("\n=== CREATING VISUALIZATIONS ===\n")

# Plot 1: Occupancy vs Detection Probability
p1 <- ggplot(results_summary, aes(x = Detection_Probability, y = Occupancy_Probability)) +
  geom_point(size = 4, alpha = 0.8, color = "steelblue") +
  geom_errorbar(aes(ymin = Occupancy_Probability - Occupancy_SE,
                    ymax = Occupancy_Probability + Occupancy_SE), width = 0.01) +
  geom_errorbarh(aes(xmin = Detection_Probability - Detection_SE,
                     xmax = Detection_Probability + Detection_SE), height = 0.01) +
  geom_text(aes(label = Species), vjust = -0.7, size = 3.5) +
  labs(title = "Occupancy vs Detection Probability",
       subtitle = "Single-season occupancy model results with ±1 SE",
       x = "Detection Probability",
       y = "Occupancy Probability")

ggsave(file.path(fig_dir, "occupancy_vs_detection.png"), p1, width = 10, height = 8, dpi = 300)

# Plot 2: Model selection results for each species
plot_model_selection <- function(model_result) {
  species_name <- model_result$species
  model_sel <- model_result$model_selection

  ggplot(model_sel, aes(x = reorder(Modnames, AICc), y = AICc)) +
    geom_point(size = 3, color = "steelblue") +
    geom_errorbar(aes(ymin = AICc - 2, ymax = AICc + 2), width = 0.2) +
    coord_flip() +
    labs(title = paste("Model Selection —", species_name),
         x = "Model",
         y = "AICc")
}

# Create model selection plots (parallel)
model_plots <- future_map(occupancy_results, plot_model_selection,
                          .options = furrr_options(seed = TRUE))

# Save model selection plots
for(i in seq_along(model_plots)) {
  species_name <- names(model_plots)[i]
  filename <- paste0("model_selection_", gsub(" ", "_", species_name), ".png")
  ggsave(file.path(fig_dir, filename), model_plots[[i]], width = 8, height = 6, dpi = 300)
}

# ================================================================================
# 7. EXPORT RESULTS
# ================================================================================

cat("\n=== EXPORTING RESULTS ===\n")

# Export summary table
write_csv(results_summary, file.path(tbl_dir, "occupancy_model_results.csv"))

# Export detailed model selection tables
for(species in names(occupancy_results)) {
  model_sel <- occupancy_results[[species]]$model_selection
  filename <- paste0("model_selection_", gsub(" ", "_", species), ".csv")
  write.csv(model_sel, file.path(tbl_dir, filename), row.names = FALSE)
}

# Export GOF results if available
if(length(gof_results) > 0) {
  gof_summary <- data.frame(
    Species = sapply(gof_results, function(x) x$species),
    GOF_pvalue = round(sapply(gof_results, function(x) x$gof_pvalue), 3),
    Chat = round(sapply(gof_results, function(x) x$chat), 3),
    Adequate_Fit = sapply(gof_results, function(x) x$adequate_fit),
    stringsAsFactors = FALSE
  )

  write_csv(gof_summary, file.path(tbl_dir, "goodness_of_fit_results.csv"))
  cat("Goodness-of-fit results:\n")
  print(gof_summary)
}

# ================================================================================
# 8. PREDICTIONS AND UNCERTAINTY
# ================================================================================

cat("\n=== GENERATING PREDICTIONS ===\n")

# Function to create prediction plots
create_prediction_plots <- function(model_result) {

  species_name <- model_result$species
  best_model <- model_result$best_model
  umf <- model_result$umf

  # Get site covariates
  site_covs <- siteCovs(umf)

  if(ncol(site_covs) > 0) {
    # Create prediction grids for each covariate
    plots <- list()

    for(cov_name in names(site_covs)) {
      if(is.numeric(site_covs[[cov_name]])) {
        # Create prediction data
        pred_data <- data.frame(
          cov_val = seq(min(site_covs[[cov_name]], na.rm = TRUE),
                        max(site_covs[[cov_name]], na.rm = TRUE),
                        length.out = 100)
        )
        names(pred_data)[1] <- cov_name

        # Add other covariates at their means
        for(other_cov in names(site_covs)) {
          if(other_cov != cov_name && is.numeric(site_covs[[other_cov]])) {
            pred_data[[other_cov]] <- mean(site_covs[[other_cov]], na.rm = TRUE)
          }
        }

        # Generate predictions
        tryCatch({
          predictions <- predict(best_model, type = "state", newdata = pred_data)

          pred_df <- data.frame(
            covariate = pred_data[[cov_name]],
            predicted = predictions$Predicted,
            lower = predictions$Predicted - 1.96 * predictions$SE,
            upper = predictions$Predicted + 1.96 * predictions$SE
          )

          plots[[cov_name]] <- ggplot(pred_df, aes(x = covariate, y = predicted)) +
            geom_line(linewidth = 1, color = "steelblue") +
            geom_ribbon(aes(ymin = lower, ymax = upper), alpha = 0.2, fill = "steelblue") +
            labs(title = paste(species_name, "— Occupancy vs", cov_name),
                 x = cov_name,
                 y = "Occupancy Probability")

        }, error = function(e) {
          cat("Prediction plot failed for", cov_name, ":", e$message, "\n")
        })
      }
    }

    return(plots)
  }

  return(NULL)
}

# Create prediction plots for all species (parallel)
prediction_plots <- future_map(occupancy_results, create_prediction_plots,
                               .options = furrr_options(seed = TRUE))

# Save prediction plots
for(species in names(prediction_plots)) {
  if(!is.null(prediction_plots[[species]])) {
    for(cov_name in names(prediction_plots[[species]])) {
      filename <- paste0("prediction_", gsub(" ", "_", species), "_", cov_name, ".png")
      ggsave(file.path(fig_dir, filename), prediction_plots[[species]][[cov_name]],
             width = 8, height = 6, dpi = 300)
    }
  }
}

cat("\n=== PHASE 3 STEP 5: OCCUPANCY MODELING COMPLETED ===\n")
cat("\nFIGURES ->", fig_dir, "\n")
cat("- occupancy_vs_detection.png\n")
cat("- model_selection_[species].png\n")
cat("- prediction_[species]_[covariate].png\n")
cat("\nTABLES ->", tbl_dir, "\n")
cat("- occupancy_model_results.csv\n")
cat("- model_selection_[species].csv\n")
cat("- goodness_of_fit_results.csv\n")

cat("\nKey findings:\n")
cat("- Occupancy probabilities range from", min(results_summary$Occupancy_Probability),
    "to", max(results_summary$Occupancy_Probability), "\n")
cat("- Detection probabilities range from", min(results_summary$Detection_Probability),
    "to", max(results_summary$Detection_Probability), "\n")
cat("- Species with highest occupancy:", results_summary$Species[which.max(results_summary$Occupancy_Probability)], "\n")
cat("- Species with highest detectability:", results_summary$Species[which.max(results_summary$Detection_Probability)], "\n")

cat("\n=== READY FOR STEP 6: ACTIVITY & TEMPORAL MODELS ===\n")

# plan(sequential) already set at top — no-op here
