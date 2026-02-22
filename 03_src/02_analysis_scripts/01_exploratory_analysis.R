# ================================================================================
# PHASE 2: EXPLORATORY ANALYSIS - CAMERA TRAP DATA
# ================================================================================
# Purpose: Comprehensive exploratory analysis of cleaned camera trap dataset
# Steps: Descriptive statistics and basic ecological patterns
# ================================================================================

# Load required packages
library(dplyr)
library(ggplot2)
library(lubridate)
library(readr)
library(tidyr)
library(viridis)
library(sf)
library(rnaturalearth)
library(rnaturalearthdata)
library(gridExtra)
library(circular)
library(vegan)
library(overlap)
library(ggmap)
library(scales)
library(patchwork)

# ── Output directories ─────────────────────────────────────────────────────────
fig_dir <- file.path(cfg$paths$results_dir, "phase2", "figures")
tbl_dir <- file.path(cfg$paths$results_dir, "phase2", "tables")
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
      plot.margin      = margin(8, 8, 8, 8)
    )
)

# ================================================================================
# 1. LOAD AND PREPARE DATA
# ================================================================================

cat("=== LOADING CLEANED CAMERA TRAP DATA ===\n")

# Load the cleaned dataset
data <- read_csv(cfg$paths$cleaned_data_file)

cat("Dataset loaded:", nrow(data), "records from", length(unique(data$station)), "stations\n")
cat("Survey period:", min(data$Date), "to", max(data$Date), "\n")
cat("Species recorded:", length(unique(data$Species)), "\n")

# Create additional variables for analysis
data <- data %>%
  mutate(
    # Temporal variables
    month = month(DateTimeOriginal, label = TRUE),
    week = week(DateTimeOriginal),
    day_of_year = yday(DateTimeOriginal),
    hour = hour(DateTimeOriginal),

    # Season classification
    season = case_when(
      month %in% c("Dec", "Jan", "Feb") ~ "Winter",
      month %in% c("Mar", "Apr", "May") ~ "Spring",
      month %in% c("Jun", "Jul", "Aug") ~ "Summer",
      month %in% c("Sep", "Oct", "Nov") ~ "Autumn"
    ),

    # Time of day classification
    time_period = case_when(
      hour >= 6 & hour < 12 ~ "Morning",
      hour >= 12 & hour < 18 ~ "Afternoon",
      hour >= 18 & hour < 24 ~ "Evening",
      hour >= 0 & hour < 6 ~ "Night"
    )
  )

# ================================================================================
# STEP 3: DESCRIPTIVE STATISTICS
# ================================================================================

cat("\n=== STEP 3: DESCRIPTIVE STATISTICS ===\n")

# ================================================================================
# 3.1 SPECIES ACCUMULATION CURVES BY STATION
# ================================================================================

cat("3.1 Creating species accumulation curves by station...\n")

# Calculate species accumulation for top 10 stations
top_stations <- data %>%
  count(station, sort = TRUE) %>%
  head(10)

# Function to calculate species accumulation curve
calc_species_accumulation <- function(station_data) {
  station_data %>%
    arrange(DateTimeOriginal) %>%
    mutate(
      detection_order = row_number(),
      cumulative_species = cumsum(!duplicated(Species))
    )
}

# Calculate accumulation curves for top stations
accumulation_data <- data %>%
  filter(station %in% top_stations$station) %>%
  group_by(station) %>%
  group_modify(~ calc_species_accumulation(.x)) %>%
  ungroup()

# Plot species accumulation curves
p1 <- ggplot(accumulation_data, aes(x = detection_order, y = cumulative_species, color = station)) +
  geom_line(linewidth = 1) +
  labs(title = "Species Accumulation Curves by Station",
       subtitle = "Top 10 Most Productive Stations",
       x = "Detection Number",
       y = "Cumulative Species Count",
       color = "Station") +
  scale_color_viridis_d() +
  theme(legend.position = "right")

ggsave(file.path(fig_dir, "species_accumulation_curves.png"), p1, width = 12, height = 8, dpi = 300)
cat("Species accumulation curves saved\n")

# Summary statistics for accumulation curves
accumulation_summary <- accumulation_data %>%
  group_by(station) %>%
  summarise(
    total_detections = max(detection_order),
    total_species = max(cumulative_species),
    detections_per_species = round(total_detections / total_species, 1),
    .groups = 'drop'
  )

print(accumulation_summary)

# ================================================================================
# 3.2 ACTIVITY PATTERN ANALYSIS (DAILY/SEASONAL)
# ================================================================================

cat("\n3.2 Analyzing activity patterns...\n")

# Daily activity patterns (24-hour cycle)
hourly_activity <- data %>%
  count(hour, Species) %>%
  group_by(Species) %>%
  mutate(proportion = n / sum(n)) %>%
  ungroup()

# Focus on top 8 species for detailed activity analysis
top_species <- data %>%
  count(Species, sort = TRUE) %>%
  head(8) %>%
  pull(Species)

# Create circular plots for top species
daily_activity_top <- hourly_activity %>%
  filter(Species %in% top_species)

p2 <- ggplot(daily_activity_top, aes(x = hour, y = proportion, fill = Species)) +
  geom_col(alpha = 0.75) +
  facet_wrap(~ Species, scales = "free_y") +
  labs(title = "Daily Activity Patterns",
       subtitle = "Top 8 Species — 24-hour Activity Cycles",
       x = "Hour of Day",
       y = "Proportion of Detections") +
  scale_x_continuous(breaks = seq(0, 23, 4)) +
  scale_fill_viridis_d() +
  theme(legend.position = "none")

ggsave(file.path(fig_dir, "daily_activity_patterns.png"), p2, width = 14, height = 10, dpi = 300)

# Seasonal activity patterns
seasonal_activity <- data %>%
  filter(Species %in% top_species) %>%
  count(season, Species) %>%
  group_by(Species) %>%
  mutate(proportion = n / sum(n)) %>%
  ungroup()

p3 <- ggplot(seasonal_activity, aes(x = season, y = proportion, fill = season)) +
  geom_col() +
  facet_wrap(~ Species, scales = "free_y") +
  labs(title = "Seasonal Activity Patterns",
       subtitle = "Top 8 Species — Activity by Season",
       x = "Season",
       y = "Proportion of Detections") +
  scale_fill_viridis_d() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        legend.position = "none")

ggsave(file.path(fig_dir, "seasonal_activity_patterns.png"), p3, width = 12, height = 10, dpi = 300)
cat("Activity patterns saved\n")

# ================================================================================
# 3.3 DETECTION RATE CALCULATIONS
# ================================================================================

cat("\n3.3 Calculating detection rates...\n")

# Calculate survey effort per station (assuming cameras active throughout date range)
station_effort <- data %>%
  group_by(station) %>%
  summarise(
    first_detection = min(Date),
    last_detection = max(Date),
    survey_days = as.numeric(last_detection - first_detection) + 1,
    total_detections = n(),
    species_richness = n_distinct(Species),
    .groups = 'drop'
  ) %>%
  mutate(
    detection_rate = round(total_detections / survey_days, 2),
    species_rate = round(species_richness / survey_days, 3)
  )

# Species-specific detection rates
species_detection_rates <- data %>%
  group_by(Species, station) %>%
  summarise(detections = n(), .groups = 'drop') %>%
  left_join(station_effort %>% select(station, survey_days), by = "station") %>%
  mutate(detection_rate = detections / survey_days) %>%
  group_by(Species) %>%
  summarise(
    stations_detected = n(),
    mean_detection_rate = round(mean(detection_rate), 3),
    median_detection_rate = round(median(detection_rate), 3),
    max_detection_rate = round(max(detection_rate), 3),
    total_detections = sum(detections),
    .groups = 'drop'
  ) %>%
  arrange(desc(total_detections))

# Plot detection rates by station
p4 <- ggplot(station_effort, aes(x = reorder(station, detection_rate), y = detection_rate)) +
  geom_col(fill = "steelblue", alpha = 0.85) +
  coord_flip() +
  labs(title = "Detection Rates by Station",
       subtitle = "Total detections per camera-day",
       x = "Station",
       y = "Detections per Day") +
  theme(axis.text.y = element_text(size = 8))

ggsave(file.path(fig_dir, "detection_rates_by_station.png"), p4, width = 12, height = 15, dpi = 300)

print("Top 10 species by detection rate:")
print(head(species_detection_rates, 10))

# ================================================================================
# 3.4 INTER-DETECTION TIME DISTRIBUTIONS
# ================================================================================

cat("\n3.4 Analyzing inter-detection time distributions...\n")

# Filter out first detections (delta.time.days = 0)
inter_detection_data <- data %>%
  filter(delta.time.days > 0, Species %in% top_species)

# Summary statistics for inter-detection times
inter_detection_summary <- inter_detection_data %>%
  group_by(Species) %>%
  summarise(
    n_intervals = n(),
    mean_days = round(mean(delta.time.days), 2),
    median_days = round(median(delta.time.days), 2),
    min_days = round(min(delta.time.days), 3),
    max_days = round(max(delta.time.days), 1),
    q75_days = round(quantile(delta.time.days, 0.75), 2),
    .groups = 'drop'
  ) %>%
  arrange(mean_days)

print("Inter-detection interval summary (days):")
print(inter_detection_summary)

# Plot inter-detection time distributions
p5 <- ggplot(inter_detection_data, aes(x = delta.time.days, fill = Species)) +
  geom_histogram(bins = 30, alpha = 0.75) +
  facet_wrap(~ Species, scales = "free") +
  scale_x_log10() +
  labs(title = "Inter-detection Time Distributions",
       subtitle = "Time between consecutive detections (log scale)",
       x = "Days between detections (log scale)",
       y = "Frequency") +
  scale_fill_viridis_d() +
  theme(legend.position = "none")

ggsave(file.path(fig_dir, "inter_detection_distributions.png"), p5, width = 14, height = 10, dpi = 300)
cat("Inter-detection time analysis saved\n")

# ================================================================================
# 3.5 SPATIAL DISTRIBUTION MAPPING
# ================================================================================

cat("\n3.5 Creating spatial distribution maps...\n")

# Create station summary for mapping
station_spatial <- data %>%
  group_by(station, latitude, longitude) %>%
  summarise(
    total_detections = n(),
    species_richness = n_distinct(Species),
    dominant_species = names(sort(table(Species), decreasing = TRUE))[1],
    .groups = 'drop'
  )

# Basic spatial distribution plot
p6 <- ggplot(station_spatial, aes(x = longitude, y = latitude)) +
  geom_point(aes(size = total_detections, color = species_richness), alpha = 0.75) +
  scale_size_continuous(range = c(2, 8), name = "Total\nDetections") +
  scale_color_viridis_c(name = "Species\nRichness") +
  labs(title = "Spatial Distribution of Camera Trap Stations",
       subtitle = "Bhutan Camera Trap Survey",
       x = "Longitude",
       y = "Latitude") +
  coord_fixed(ratio = 1)

ggsave(file.path(fig_dir, "spatial_distribution_stations.png"), p6, width = 12, height = 8, dpi = 300)

# Species-specific spatial distributions for top species
species_spatial <- data %>%
  filter(Species %in% head(top_species, 6)) %>%
  group_by(Species, station, latitude, longitude) %>%
  summarise(detections = n(), .groups = 'drop')

p7 <- ggplot(species_spatial, aes(x = longitude, y = latitude)) +
  geom_point(aes(size = detections), alpha = 0.65, color = "#c0392b") +
  facet_wrap(~ Species) +
  scale_size_continuous(range = c(1, 5), name = "Detections") +
  labs(title = "Species-Specific Spatial Distributions",
       subtitle = "Top 6 Species Detection Locations",
       x = "Longitude",
       y = "Latitude") +
  coord_fixed(ratio = 1)

ggsave(file.path(fig_dir, "species_spatial_distributions.png"), p7, width = 14, height = 10, dpi = 300)
cat("Spatial distribution maps saved\n")

# ================================================================================
# STEP 4: BASIC ECOLOGICAL PATTERNS
# ================================================================================

cat("\n=== STEP 4: BASIC ECOLOGICAL PATTERNS ===\n")

# ================================================================================
# 4.1 SPECIES RICHNESS VS. SURVEY EFFORT
# ================================================================================

cat("4.1 Analyzing species richness vs. survey effort...\n")

# Correlation between effort and richness
effort_richness_cor <- cor(station_effort$survey_days, station_effort$species_richness)
cat("Correlation between survey effort and species richness:", round(effort_richness_cor, 3), "\n")

p8 <- ggplot(station_effort, aes(x = survey_days, y = species_richness)) +
  geom_point(aes(size = total_detections), alpha = 0.65, color = "darkblue") +
  geom_smooth(method = "lm", se = TRUE, color = "#c0392b", fill = "#c0392b", alpha = 0.15) +
  scale_size_continuous(range = c(2, 8), name = "Total\nDetections") +
  labs(title = "Species Richness vs. Survey Effort",
       subtitle = paste("Pearson r =", round(effort_richness_cor, 3)),
       x = "Survey Days",
       y = "Species Richness") +
  annotate("text", x = max(station_effort$survey_days) * 0.7,
           y = max(station_effort$species_richness) * 0.9,
           label = paste("r =", round(effort_richness_cor, 3)),
           size = 4)

ggsave(file.path(fig_dir, "richness_vs_effort.png"), p8, width = 10, height = 8, dpi = 300)

# ================================================================================
# 4.2 TEMPORAL OVERLAP ANALYSIS BETWEEN SPECIES PAIRS
# ================================================================================

cat("\n4.2 Calculating temporal overlap between species pairs...\n")

# Function to calculate temporal overlap coefficient
calculate_overlap <- function(species1_data, species2_data) {
  if(nrow(species1_data) < 10 || nrow(species2_data) < 10) return(NA)

  # Convert hours to radians for circular analysis
  times1 <- species1_data$hour * 2 * pi / 24
  times2 <- species2_data$hour * 2 * pi / 24

  # Calculate overlap coefficient using overlap package
  tryCatch({
    overlap::overlapEst(times1, times2, type = "Dhat4")
  }, error = function(e) NA)
}

# Calculate pairwise temporal overlaps for top species
overlap_matrix <- matrix(NA, length(top_species), length(top_species))
rownames(overlap_matrix) <- colnames(overlap_matrix) <- top_species

for(i in 1:length(top_species)) {
  for(j in i:length(top_species)) {
    if(i == j) {
      overlap_matrix[i, j] <- 1.0
    } else {
      sp1_data <- data %>% filter(Species == top_species[i])
      sp2_data <- data %>% filter(Species == top_species[j])

      overlap_coef <- calculate_overlap(sp1_data, sp2_data)
      overlap_matrix[i, j] <- overlap_matrix[j, i] <- overlap_coef
    }
  }
}

# Convert to data frame for plotting
overlap_df <- expand.grid(Species1 = top_species, Species2 = top_species) %>%
  mutate(Overlap = as.vector(overlap_matrix))

p9 <- ggplot(overlap_df, aes(x = Species1, y = Species2, fill = Overlap)) +
  geom_tile(color = "white", linewidth = 0.4) +
  scale_fill_viridis_c(name = "Temporal\nOverlap", na.value = "grey90",
                       limits = c(0, 1)) +
  labs(title = "Temporal Overlap Between Species Pairs",
       subtitle = "Daily activity pattern similarity (Dhat4 coefficient)",
       x = NULL,
       y = NULL) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        axis.text.y = element_text(angle = 45, hjust = 1))

ggsave(file.path(fig_dir, "temporal_overlap_matrix.png"), p9, width = 12, height = 10, dpi = 300)

# ================================================================================
# 4.3 CO-OCCURRENCE PATTERNS (NAIVE)
# ================================================================================

cat("\n4.3 Analyzing co-occurrence patterns...\n")

# Create species presence-absence matrix by station
species_matrix <- data %>%
  filter(Species %in% top_species) %>%
  distinct(station, Species) %>%
  mutate(present = 1) %>%
  pivot_wider(names_from = Species, values_from = present, values_fill = 0)

# Calculate Jaccard similarity matrix
species_only <- species_matrix %>% select(-station)
jaccard_matrix <- vegdist(t(species_only), method = "jaccard", binary = TRUE)
jaccard_matrix <- 1 - as.matrix(jaccard_matrix)  # Convert to similarity

# Convert to data frame for plotting
jaccard_df <- expand.grid(Species1 = colnames(species_only),
                          Species2 = colnames(species_only)) %>%
  mutate(Jaccard = as.vector(jaccard_matrix))

p10 <- ggplot(jaccard_df, aes(x = Species1, y = Species2, fill = Jaccard)) +
  geom_tile(color = "white", linewidth = 0.4) +
  scale_fill_viridis_c(name = "Jaccard\nSimilarity", limits = c(0, 1)) +
  labs(title = "Co-occurrence Patterns (Jaccard Similarity)",
       subtitle = "Naive co-occurrence based on shared stations",
       x = NULL,
       y = NULL) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        axis.text.y = element_text(angle = 45, hjust = 1))

ggsave(file.path(fig_dir, "cooccurrence_patterns.png"), p10, width = 12, height = 10, dpi = 300)

# ================================================================================
# 4.4 IDENTIFY RARE VS. COMMON SPECIES THRESHOLDS
# ================================================================================

cat("\n4.4 Identifying rare vs. common species thresholds...\n")

# Species abundance distribution
species_abundance <- data %>%
  count(Species, sort = TRUE) %>%
  mutate(
    rank = row_number(),
    proportion = n / sum(n),
    cumulative_prop = cumsum(proportion)
  )

# Define thresholds
common_threshold <- quantile(species_abundance$n, 0.8)  # Top 20%
rare_threshold <- quantile(species_abundance$n, 0.2)    # Bottom 20%

species_classification <- species_abundance %>%
  mutate(
    abundance_class = case_when(
      n >= common_threshold ~ "Common",
      n <= rare_threshold ~ "Rare",
      TRUE ~ "Intermediate"
    )
  )

# Plot species abundance distribution
p11 <- ggplot(species_abundance, aes(x = rank, y = n)) +
  geom_point(alpha = 0.7, size = 2) +
  geom_hline(yintercept = common_threshold, color = "#27ae60", linetype = "dashed", linewidth = 0.8) +
  geom_hline(yintercept = rare_threshold, color = "#c0392b", linetype = "dashed", linewidth = 0.8) +
  scale_y_log10() +
  labs(title = "Species Abundance Distribution",
       subtitle = paste("Common threshold:", common_threshold, "| Rare threshold:", rare_threshold),
       x = "Species Rank",
       y = "Number of Detections (log scale)") +
  annotate("text", x = max(species_abundance$rank) * 0.8, y = common_threshold * 2,
           label = "Common", color = "#27ae60", size = 4) +
  annotate("text", x = max(species_abundance$rank) * 0.8, y = rare_threshold / 2,
           label = "Rare", color = "#c0392b", size = 4)

ggsave(file.path(fig_dir, "species_abundance_distribution.png"), p11, width = 10, height = 8, dpi = 300)

# Summary of species classifications
classification_summary <- species_classification %>%
  count(abundance_class) %>%
  mutate(percentage = round(n / sum(n) * 100, 1))

cat("Species classification summary:\n")
print(classification_summary)

cat("Common species (top 20%):\n")
print(species_classification %>% filter(abundance_class == "Common") %>% select(Species, n))

cat("Rare species (bottom 20%):\n")
print(species_classification %>% filter(abundance_class == "Rare") %>% select(Species, n) %>% head(10))

# ================================================================================
# SUMMARY REPORT
# ================================================================================

cat("\n=== PHASE 2 EXPLORATORY ANALYSIS COMPLETED ===\n")

# Create summary statistics
summary_stats <- list(
  total_records = nrow(data),
  total_stations = length(unique(data$station)),
  total_species = length(unique(data$Species)),
  survey_period_days = as.numeric(max(data$Date) - min(data$Date)) + 1,
  common_species = sum(species_classification$abundance_class == "Common"),
  rare_species = sum(species_classification$abundance_class == "Rare"),
  mean_detection_rate = round(mean(station_effort$detection_rate), 2),
  mean_species_richness = round(mean(station_effort$species_richness), 1)
)

cat("SUMMARY STATISTICS:\n")
cat("- Total records:", summary_stats$total_records, "\n")
cat("- Total stations:", summary_stats$total_stations, "\n")
cat("- Total species:", summary_stats$total_species, "\n")
cat("- Survey period:", summary_stats$survey_period_days, "days\n")
cat("- Common species:", summary_stats$common_species, "\n")
cat("- Rare species:", summary_stats$rare_species, "\n")
cat("- Mean detection rate:", summary_stats$mean_detection_rate, "detections/day\n")
cat("- Mean species richness per station:", summary_stats$mean_species_richness, "\n")

cat("\nFIGURES -> ", fig_dir, "\n")
cat("- species_accumulation_curves.png\n")
cat("- daily_activity_patterns.png\n")
cat("- seasonal_activity_patterns.png\n")
cat("- detection_rates_by_station.png\n")
cat("- inter_detection_distributions.png\n")
cat("- spatial_distribution_stations.png\n")
cat("- species_spatial_distributions.png\n")
cat("- richness_vs_effort.png\n")
cat("- temporal_overlap_matrix.png\n")
cat("- cooccurrence_patterns.png\n")
cat("- species_abundance_distribution.png\n")

cat("\n=== PHASE 2 EXPLORATORY ANALYSIS COMPLETED SUCCESSFULLY ===\n")
cat("Ready to proceed to Phase 3: Single-Species Models\n")
