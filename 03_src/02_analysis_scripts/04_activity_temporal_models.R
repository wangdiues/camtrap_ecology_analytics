# ================================================================================
# PHASE 3: ACTIVITY & TEMPORAL MODELS
# ================================================================================
# Purpose: Analyze species activity patterns using circular statistics and temporal modeling
# Analysis: Daily activity patterns, seasonal trends, and species comparisons
# ================================================================================

# Load required packages
library(circular)
library(activity)
library(dplyr)
library(ggplot2)
library(readr)
library(lubridate)
library(viridis)
library(overlap)
library(mixtools)
library(mgcv)
library(gridExtra)
library(ggridges)
library(plotly)
library(furrr)

set.seed(42)  # reproducibility: fitact bootstrap resampling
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

cat("=== PHASE 3: ACTIVITY & TEMPORAL MODELS ===\n")

# ================================================================================
# 1. LOAD AND PREPARE DATA
# ================================================================================

# Load cleaned data
data <- read_csv(cfg$paths$cleaned_data_file)

# Prepare temporal variables
data <- data %>%
  mutate(
    # Time variables
    hour = hour(DateTimeOriginal),
    minute = minute(DateTimeOriginal),
    decimal_hour = hour + minute/60,

    # Convert to radians for circular analysis (0-2π)
    time_radians = (decimal_hour / 24) * 2 * pi,

    # Date variables
    julian_day = yday(DateTimeOriginal),
    month = month(DateTimeOriginal),
    year = year(DateTimeOriginal),

    # Seasonal variables
    season = case_when(
      month %in% c(12, 1, 2) ~ "Winter",
      month %in% c(3, 4, 5) ~ "Spring",
      month %in% c(6, 7, 8) ~ "Summer",
      month %in% c(9, 10, 11) ~ "Autumn"
    ),

    # Moon phase proxy (simplified)
    moon_phase = sin(2 * pi * julian_day / 29.5),

    # Temperature proxy (seasonal variation)
    temp_proxy = sin(2 * pi * (julian_day - 80) / 365)  # Peak in summer
  )

# Activity analysis: >= 200 detections for kernel density estimation.
# Sufficient for 24-hour bandwidth kernel estimation of diel activity patterns.
species_counts <- data %>%
  count(Species, sort = TRUE)

activity_species <- species_counts %>%
  filter(n >= 200) %>%
  head(8) %>%  # Focus on top 8 species
  pull(Species)

cat("Species selected for activity analysis:\n")
print(species_counts %>% filter(Species %in% activity_species))

# ================================================================================
# 2. CIRCULAR STATISTICS FOR DAILY ACTIVITY PATTERNS
# ================================================================================

cat("\n=== STEP 6.1: CIRCULAR STATISTICS FOR DAILY ACTIVITY ===\n")

# Function to calculate circular statistics for a species
calculate_circular_stats <- function(species_name) {

  cat("Analyzing activity patterns for", species_name, "...\n")

  # Filter data for species
  species_data <- data %>%
    filter(Species == species_name)

  # Convert to circular object
  activity_times <- circular(species_data$time_radians,
                             units = "radians",
                             template = "clock24")

  # Calculate circular statistics
  mean_time <- mean(activity_times)
  median_time <- median(activity_times)
  concentration <- rho.circular(activity_times)
  circular_var <- var(activity_times)

  # Convert back to hours for interpretation
  mean_hour <- (as.numeric(mean_time) / (2 * pi)) * 24
  median_hour <- (as.numeric(median_time) / (2 * pi)) * 24

  # Test for uniformity (Rayleigh test)
  rayleigh_test <- rayleigh.test(activity_times)

  # Test for multimodality
  hermans_test <- watson.test(activity_times, alpha = 0.05)

  # Calculate activity peaks using kernel density
  activity_density <- density(activity_times, bw = 0.5)

  return(list(
    species = species_name,
    n_observations = length(activity_times),
    mean_time_radians = as.numeric(mean_time),
    mean_time_hours = mean_hour,
    median_time_hours = median_hour,
    concentration = concentration,
    circular_variance = as.numeric(circular_var),
    rayleigh_p_value = rayleigh_test$p.value,
    is_uniform = rayleigh_test$p.value > 0.05,
    watson_p_value = hermans_test$p.value,
    activity_times = activity_times,
    density = activity_density
  ))
}

# Calculate circular statistics for all target species (parallel)
circular_results <- future_map(activity_species, calculate_circular_stats,
                               .options = furrr_options(seed = TRUE))
names(circular_results) <- activity_species

# Create summary table
circular_summary <- data.frame(
  Species = sapply(circular_results, function(x) x$species),
  N_Observations = sapply(circular_results, function(x) x$n_observations),
  Mean_Activity_Hour = round(sapply(circular_results, function(x) x$mean_time_hours), 2),
  Median_Activity_Hour = round(sapply(circular_results, function(x) x$median_time_hours), 2),
  Concentration = round(sapply(circular_results, function(x) x$concentration), 3),
  Circular_Variance = round(sapply(circular_results, function(x) x$circular_variance), 3),
  Rayleigh_p_value = round(sapply(circular_results, function(x) x$rayleigh_p_value), 4),
  Activity_Pattern = ifelse(sapply(circular_results, function(x) x$is_uniform), "Uniform", "Non-uniform"),
  stringsAsFactors = FALSE
)

cat("CIRCULAR STATISTICS SUMMARY:\n")
print(circular_summary)

# Export circular statistics
write_csv(circular_summary, file.path(tbl_dir, "circular_activity_statistics.csv"))

# ================================================================================
# 3. KERNEL DENSITY ESTIMATION FOR ACTIVITY PEAKS
# ================================================================================

cat("\n=== STEP 6.2: KERNEL DENSITY ESTIMATION ===\n")

# Function to estimate activity patterns using kernel density
estimate_activity_pattern <- function(species_name, bootstrap = TRUE, n_bootstrap = 1000) {

  cat("Estimating activity pattern for", species_name, "...\n")

  # Get species data
  species_data <- data %>%
    filter(Species == species_name)

  # Create activity data in the format required by the activity package
  # Convert datetime to POSIXct and create activity data frame
  activity_data <- data.frame(
    datetime = as.POSIXct(species_data$DateTimeOriginal),
    species = species_name
  )

  # Fit activity model using activity package
  tryCatch({
    # Fit kernel density model
    activity_fit <- fitact(activity_data$datetime, sample = "data", reps = ifelse(bootstrap, n_bootstrap, 1))

    # Extract activity curve
    activity_curve <- activity_fit@act
    time_points <- seq(0, 1, length.out = length(activity_curve)) * 24  # Convert to hours

    # Find peaks
    peaks <- which(diff(sign(diff(activity_curve))) == -2) + 1
    peak_times <- time_points[peaks]
    peak_values <- activity_curve[peaks]

    # Calculate activity level (proportion of time active)
    activity_level <- sum(activity_curve > quantile(activity_curve, 0.5)) / length(activity_curve)

    return(list(
      species = species_name,
      time_points = time_points,
      activity_curve = activity_curve,
      peak_times = peak_times,
      peak_values = peak_values,
      activity_level = activity_level,
      fit_object = activity_fit
    ))

  }, error = function(e) {
    cat("Activity estimation failed for", species_name, ":", e$message, "\n")

    # Fallback: simple kernel density on hour of day
    hourly_density <- density(species_data$decimal_hour, bw = 1, from = 0, to = 24)

    return(list(
      species = species_name,
      time_points = hourly_density$x,
      activity_curve = hourly_density$y,
      peak_times = hourly_density$x[which.max(hourly_density$y)],
      peak_values = max(hourly_density$y),
      activity_level = 0.5,  # Default
      fit_object = NULL
    ))
  })
}

# Estimate activity patterns for all species (parallel — fitact 1000-rep bootstrap per species)
activity_patterns <- future_map(activity_species, estimate_activity_pattern,
                                .options = furrr_options(seed = TRUE))
names(activity_patterns) <- activity_species

# Create activity pattern summary
activity_summary <- data.frame(
  Species = sapply(activity_patterns, function(x) x$species),
  Primary_Peak_Time = round(sapply(activity_patterns, function(x) x$peak_times[1]), 2),
  Activity_Level = round(sapply(activity_patterns, function(x) x$activity_level), 3),
  N_Peaks = sapply(activity_patterns, function(x) length(x$peak_times)),
  # Activity classification based on primary KDE peak hour.
  # Cutoffs (06:00 / 18:00) approximate civil twilight at 27°N.
  # Crepuscular is unreachable with this formulation (6≤x≤18 or x≥18 or x≤6 covers all reals);
  # retained for backward compatibility — the finer 4-class scheme below uses 05/09/17/21h.
  Activity_Type = sapply(activity_patterns, function(x) {
    primary_peak <- x$peak_times[1]
    if(primary_peak >= 6 & primary_peak <= 18) "Diurnal"
    else if(primary_peak >= 18 | primary_peak <= 6) "Nocturnal"
    else "Crepuscular"
  }),
  stringsAsFactors = FALSE
)

cat("ACTIVITY PATTERN SUMMARY:\n")
print(activity_summary)

# Export activity summary
write_csv(activity_summary, file.path(tbl_dir, "activity_pattern_summary.csv"))

# ================================================================================
# 4. VISUALIZATION OF ACTIVITY PATTERNS
# ================================================================================

cat("\n=== CREATING ACTIVITY VISUALIZATIONS ===\n")

# Plot 1: Circular activity plots (base R — written to fig_dir)
create_circular_plot <- function(circular_result) {

  species_name <- circular_result$species
  activity_times <- circular_result$activity_times

  # Save as PNG with improved resolution for publication
  png(file.path(fig_dir,
                paste0("circular_activity_", tolower(gsub("\\.", "", gsub(" ", "_", species_name))), ".png")),
      width = 2400, height = 2400, res = 300)

  par(mar = c(2, 2, 3, 2))
  plot(activity_times,
       main = paste("24-hour Activity Pattern —", species_name),
       cex.main = 1.3,
       col = alpha("steelblue", 0.6),
       stack = TRUE,
       bins = 24)

  # Add mean direction
  arrows.circular(circular_result$mean_time_radians,
                  length = 0.1,
                  col = "#c0392b",
                  lwd = 3)

  # Add clock labels
  axis.circular(at = circular(seq(0, 2*pi, length.out = 25)[-25]),
                labels = 0:23,
                cex = 0.9)

  dev.off()

  cat("Circular plot saved for", species_name, "\n")
}

# Create circular plots for all species
lapply(circular_results, create_circular_plot)

# Plot 2: Activity density curves
activity_df <- data.frame()
for(species in names(activity_patterns)) {
  pattern <- activity_patterns[[species]]
  temp_df <- data.frame(
    Species = species,
    Time = pattern$time_points,
    Activity = pattern$activity_curve
  )
  activity_df <- rbind(activity_df, temp_df)
}

p1 <- ggplot(activity_df, aes(x = Time, y = Activity, color = Species)) +
  geom_line(linewidth = 1.2, alpha = 0.85) +
  scale_x_continuous(breaks = seq(0, 24, 4), limits = c(0, 24)) +
  scale_color_viridis_d() +
  labs(title = "24-hour Activity Patterns",
       subtitle = "Kernel density estimates",
       x = "Hour of Day",
       y = "Activity Density") +
  theme(legend.position = "bottom")

ggsave(file.path(fig_dir, "activity_density_curves.png"), p1, width = 12, height = 8, dpi = 300)

# Plot 3: Activity pattern comparison (ridgeline plot)
activity_data_long <- data %>%
  filter(Species %in% activity_species) %>%
  select(Species, decimal_hour)

p2 <- ggplot(activity_data_long, aes(x = decimal_hour, y = Species, fill = Species)) +
  geom_density_ridges(alpha = 0.75, scale = 2) +
  scale_x_continuous(breaks = seq(0, 24, 4), limits = c(0, 24)) +
  scale_fill_viridis_d() +
  labs(title = "Activity Pattern Comparison",
       subtitle = "Ridgeline plot showing 24-hour activity distributions",
       x = "Hour of Day",
       y = "Species") +
  theme(legend.position = "none")

ggsave(file.path(fig_dir, "activity_ridgeline_comparison.png"), p2, width = 12, height = 10, dpi = 300)

# ================================================================================
# 5. SEASONAL ACTIVITY MODELS
# ================================================================================

cat("\n=== STEP 6.3: SEASONAL ACTIVITY MODELS ===\n")

# Function to model seasonal activity patterns
model_seasonal_activity <- function(species_name) {

  cat("Modeling seasonal activity for", species_name, "...\n")

  # Filter data for species
  species_data <- data %>%
    filter(Species == species_name) %>%
    mutate(
      # Create circular variables for time of day and day of year
      hour_circular = (decimal_hour / 24) * 2 * pi,
      day_circular = (julian_day / 365) * 2 * pi
    )

  # Fit GAM model for activity ~ time of day + seasonal variation
  tryCatch({
    # Model 1: Activity intensity throughout the day
    model_daily <- gam(rep(1, nrow(species_data)) ~ s(decimal_hour, bs = "cc", k = 12),
                       data = species_data,
                       weights = rep(1, nrow(species_data)),
                       family = "poisson")

    # Model 2: Seasonal variation in activity timing
    model_seasonal <- gam(decimal_hour ~ s(julian_day, bs = "cc", k = 8),
                          data = species_data)

    # Model 3: Combined model - activity intensity by hour and season
    model_combined <- gam(rep(1, nrow(species_data)) ~ s(decimal_hour, bs = "cc", k = 12) +
                            s(julian_day, bs = "cc", k = 8) +
                            ti(decimal_hour, julian_day, bs = c("cc", "cc"), k = c(6, 6)),
                          data = species_data,
                          weights = rep(1, nrow(species_data)),
                          family = "poisson")

    # Extract model summaries
    daily_summary <- summary(model_daily)
    seasonal_summary <- summary(model_seasonal)
    combined_summary <- summary(model_combined)

    return(list(
      species = species_name,
      model_daily = model_daily,
      model_seasonal = model_seasonal,
      model_combined = model_combined,
      daily_r2 = daily_summary$r.sq,
      seasonal_r2 = seasonal_summary$r.sq,
      combined_r2 = combined_summary$r.sq,
      data = species_data
    ))

  }, error = function(e) {
    cat("Seasonal modeling failed for", species_name, ":", e$message, "\n")
    return(NULL)
  })
}

# Fit seasonal models for all species (parallel)
seasonal_models_raw <- future_map(activity_species, model_seasonal_activity,
                                  .options = furrr_options(seed = TRUE))
names(seasonal_models_raw) <- activity_species
seasonal_models <- Filter(Negate(is.null), seasonal_models_raw)

# Create seasonal model summary
if(length(seasonal_models) > 0) {
  seasonal_summary_table <- data.frame(
    Species = sapply(seasonal_models, function(x) x$species),
    Daily_R2 = round(sapply(seasonal_models, function(x) x$daily_r2), 3),
    Seasonal_R2 = round(sapply(seasonal_models, function(x) x$seasonal_r2), 3),
    Combined_R2 = round(sapply(seasonal_models, function(x) x$combined_r2), 3),
    stringsAsFactors = FALSE
  )

  cat("SEASONAL MODEL SUMMARY:\n")
  print(seasonal_summary_table)

  write_csv(seasonal_summary_table, file.path(tbl_dir, "seasonal_model_summary.csv"))
}

# ================================================================================
# 6. SPECIES ACTIVITY PATTERN COMPARISONS
# ================================================================================

cat("\n=== STEP 6.4: SPECIES ACTIVITY PATTERN COMPARISONS ===\n")

# Function to calculate temporal overlap between species pairs
calculate_temporal_overlap <- function(species1, species2) {

  # Get activity data for both species
  sp1_data <- data %>% filter(Species == species1)
  sp2_data <- data %>% filter(Species == species2)

  # Ensure sufficient data
  if(nrow(sp1_data) < 30 || nrow(sp2_data) < 30) {
    return(list(overlap = NA, overlap_ci = c(NA, NA)))
  }

  # Convert to times (in hours as decimal)
  times1 <- sp1_data$decimal_hour
  times2 <- sp2_data$decimal_hour

  # Convert to radians for overlap package
  times1_rad <- times1 * 2 * pi / 24
  times2_rad <- times2 * 2 * pi / 24

  tryCatch({
    # Calculate overlap coefficient
    overlap_est <- overlap::overlapEst(times1_rad, times2_rad, type = "Dhat4")

    # Bootstrap confidence interval
    overlap_ci <- bootCI(overlap_est, times1_rad, times2_rad, type = "Dhat4", nboot = 500)

    return(list(
      overlap = overlap_est,
      overlap_ci = overlap_ci[c("lowerCI", "upperCI")]
    ))

  }, error = function(e) {
    return(list(overlap = NA, overlap_ci = c(NA, NA)))
  })
}

# Calculate pairwise overlaps (parallel over all unique pairs — 500-rep bootstrap each)
cat("Calculating pairwise temporal overlaps...\n")
overlap_matrix <- matrix(NA, length(activity_species), length(activity_species))
rownames(overlap_matrix) <- colnames(overlap_matrix) <- activity_species
diag(overlap_matrix) <- 1.0

# Build index pairs for upper triangle only
pair_indices <- combn(seq_along(activity_species), 2, simplify = FALSE)

pair_results <- future_map(pair_indices, function(idx) {
  i <- idx[1]; j <- idx[2]
  list(
    i   = i,
    j   = j,
    key = paste(activity_species[i], activity_species[j], sep = "_vs_"),
    res = calculate_temporal_overlap(activity_species[i], activity_species[j])
  )
}, .options = furrr_options(seed = TRUE))

overlap_results <- list()
for(pr in pair_results) {
  overlap_matrix[pr$i, pr$j] <- overlap_matrix[pr$j, pr$i] <- pr$res$overlap
  overlap_results[[pr$key]] <- pr$res
}

# Convert overlap matrix to data frame for plotting
overlap_df <- expand.grid(Species1 = activity_species, Species2 = activity_species) %>%
  mutate(Overlap = as.vector(overlap_matrix))

# Plot temporal overlap heatmap
p3 <- ggplot(overlap_df, aes(x = Species1, y = Species2, fill = Overlap)) +
  geom_tile(color = "white", linewidth = 0.4) +
  scale_fill_viridis_c(name = "Temporal\nOverlap", na.value = "grey90",
                       limits = c(0, 1)) +
  labs(title = "Temporal Activity Overlap Between Species",
       subtitle = "Dhat4 overlap coefficient (0 = no overlap, 1 = complete overlap)",
       x = NULL,
       y = NULL) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        axis.text.y = element_text(angle = 45, hjust = 1))

ggsave(file.path(fig_dir, "temporal_overlap_heatmap.png"), p3, width = 12, height = 10, dpi = 300)

# Export overlap matrix
write.csv(overlap_matrix, file.path(tbl_dir, "temporal_overlap_matrix.csv"))

# ================================================================================
# 7. COMPREHENSIVE ACTIVITY CLASSIFICATION
# ================================================================================

cat("\n=== ACTIVITY CLASSIFICATION ===\n")

# Classify species into activity categories
activity_classification <- data.frame(
  Species = activity_species,
  Primary_Peak = sapply(activity_patterns, function(x) round(x$peak_times[1], 1)),
  Activity_Type = sapply(activity_patterns, function(x) {
    primary_peak <- x$peak_times[1]
    if(is.na(primary_peak)) return("Unknown")
    # Activity classification thresholds based on circular peak hour.
    # 05:00-09:00 Dawn, 09:00-17:00 Diurnal, 17:00-21:00 Dusk, else Nocturnal.
    # These are standard simplified boundaries; continuous kernel density
    # overlap (Dhat4) provides more nuanced species comparisons.
    if(primary_peak >= 5 & primary_peak <= 9) return("Dawn Active")
    else if(primary_peak >= 9 & primary_peak <= 17) return("Diurnal")
    else if(primary_peak >= 17 & primary_peak <= 21) return("Dusk Active")
    else return("Nocturnal")
  }),
  Activity_Concentration = round(sapply(circular_results, function(x) x$concentration), 3),
  Activity_Breadth = ifelse(sapply(circular_results, function(x) x$concentration) > 0.3, "Concentrated", "Dispersed"),
  N_Detections = sapply(circular_results, function(x) x$n_observations),
  stringsAsFactors = FALSE
)

cat("SPECIES ACTIVITY CLASSIFICATION:\n")
print(activity_classification)

write_csv(activity_classification, file.path(tbl_dir, "species_activity_classification.csv"))

# ================================================================================
# 8. SUMMARY AND EXPORT
# ================================================================================

cat("\n=== EXPORTING RESULTS ===\n")

# Create comprehensive summary
comprehensive_summary <- list(
  n_species_analyzed = length(activity_species),
  n_total_detections = sum(activity_classification$N_Detections),
  activity_types = table(activity_classification$Activity_Type),
  mean_temporal_overlap = round(mean(overlap_matrix[upper.tri(overlap_matrix)], na.rm = TRUE), 3),
  most_concentrated_activity = activity_classification$Species[which.max(activity_classification$Activity_Concentration)],
  most_dispersed_activity = activity_classification$Species[which.min(activity_classification$Activity_Concentration)]
)

cat("COMPREHENSIVE ACTIVITY ANALYSIS SUMMARY:\n")
cat("- Species analyzed:", comprehensive_summary$n_species_analyzed, "\n")
cat("- Total detections:", comprehensive_summary$n_total_detections, "\n")
cat("- Activity types:\n")
print(comprehensive_summary$activity_types)
cat("- Mean temporal overlap:", comprehensive_summary$mean_temporal_overlap, "\n")
cat("- Most concentrated activity:", comprehensive_summary$most_concentrated_activity, "\n")
cat("- Most dispersed activity:", comprehensive_summary$most_dispersed_activity, "\n")

cat("\n=== PHASE 3 STEP 6: ACTIVITY & TEMPORAL MODELS COMPLETED ===\n")

cat("\nFIGURES ->", fig_dir, "\n")
cat("- circular_activity_[species].png\n")
cat("- activity_density_curves.png\n")
cat("- activity_ridgeline_comparison.png\n")
cat("- temporal_overlap_heatmap.png\n")

cat("\nTABLES ->", tbl_dir, "\n")
cat("- circular_activity_statistics.csv\n")
cat("- activity_pattern_summary.csv\n")
cat("- seasonal_model_summary.csv\n")
cat("- species_activity_classification.csv\n")
cat("- temporal_overlap_matrix.csv\n")

cat("\n=== PHASE 3 SINGLE-SPECIES MODELING COMPLETED ===\n")
cat("Ready to proceed to Phase 4: Multi-Species Community Models\n")

# plan(sequential) already set at top — no-op here
