# ================================================================================
# PHASE 2: SUMMARY TABLES AND KEY INSIGHTS
# ================================================================================
# Purpose: Generate summary tables and key insights from exploratory analysis
# Run this AFTER the main Phase 2 exploratory analysis script
# ================================================================================

library(dplyr)
library(knitr)
library(readr)
library(lubridate)

cat("=== GENERATING PHASE 2 SUMMARY TABLES ===\n")

# ── Output directory ───────────────────────────────────────────────────────────
tbl_dir <- file.path(cfg$paths$results_dir, "phase2", "tables")
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

# Each script runs in its own local environment; always load data fresh.
# The `if(!exists("data"))` guard finds base R's data() function and skips loading.
data <- read_csv(cfg$paths$cleaned_data_file) %>%
  mutate(
    month = month(DateTimeOriginal, label = TRUE),
    hour = hour(DateTimeOriginal),
    season = case_when(
      month %in% c("Dec", "Jan", "Feb") ~ "Winter",
      month %in% c("Mar", "Apr", "May") ~ "Spring",
      month %in% c("Jun", "Jul", "Aug") ~ "Summer",
      month %in% c("Sep", "Oct", "Nov") ~ "Autumn"
    )
  )

# ================================================================================
# 1. STATION SUMMARY TABLE
# ================================================================================

cat("1. Creating station summary table...\n")

station_summary_table <- data %>%
  group_by(station, latitude, longitude) %>%
  summarise(
    total_detections = n(),
    species_richness = n_distinct(Species),
    survey_days = as.numeric(max(Date) - min(Date)) + 1,
    detection_rate = round(total_detections / survey_days, 2),
    dominant_species = names(sort(table(Species), decreasing = TRUE))[1],
    dominant_species_detections = max(table(Species)),
    dominant_species_proportion = round(max(table(Species)) / n() * 100, 1),
    .groups = 'drop'
  ) %>%
  arrange(desc(total_detections))

# Export top 20 stations
write_csv(head(station_summary_table, 20), file.path(tbl_dir, "top_20_stations_summary.csv"))

cat("Top 10 Most Productive Stations:\n")
print(kable(head(station_summary_table, 10), digits = 2))

# ================================================================================
# 2. SPECIES SUMMARY TABLE
# ================================================================================

cat("\n2. Creating species summary table...\n")

species_summary_table <- data %>%
  group_by(Species) %>%
  summarise(
    total_detections = n(),
    stations_present = n_distinct(station),
    stations_percentage = round(stations_present / length(unique(data$station)) * 100, 1),
    mean_detections_per_station = round(total_detections / stations_present, 1),
    first_detection = min(Date),
    last_detection = max(Date),
    detection_span_days = as.numeric(last_detection - first_detection),
    peak_activity_hour = names(sort(table(hour), decreasing = TRUE))[1],
    peak_season = names(sort(table(season), decreasing = TRUE))[1],
    .groups = 'drop'
  ) %>%
  arrange(desc(total_detections))

# Export all species data
write_csv(species_summary_table, file.path(tbl_dir, "species_summary_table.csv"))

cat("Top 15 Species Summary:\n")
print(kable(head(species_summary_table, 15), digits = 1))

# ================================================================================
# 3. TEMPORAL PATTERNS SUMMARY
# ================================================================================

cat("\n3. Analyzing temporal patterns...\n")

# Monthly detection patterns
monthly_summary <- data %>%
  count(month) %>%
  mutate(
    percentage = round(n / sum(n) * 100, 1),
    season = case_when(
      month %in% c("Dec", "Jan", "Feb") ~ "Winter",
      month %in% c("Mar", "Apr", "May") ~ "Spring",
      month %in% c("Jun", "Jul", "Aug") ~ "Summer",
      month %in% c("Sep", "Oct", "Nov") ~ "Autumn"
    )
  ) %>%
  arrange(desc(n))

cat("Monthly Detection Summary:\n")
print(kable(monthly_summary))

# Hourly detection patterns
hourly_summary <- data %>%
  count(hour) %>%
  mutate(
    percentage = round(n / sum(n) * 100, 1),
    time_period = case_when(
      hour >= 6 & hour < 12 ~ "Morning",
      hour >= 12 & hour < 18 ~ "Afternoon",
      hour >= 18 & hour < 24 ~ "Evening",
      hour >= 0 & hour < 6 ~ "Night"
    )
  ) %>%
  arrange(desc(n))

time_period_summary <- hourly_summary %>%
  group_by(time_period) %>%
  summarise(
    total_detections = sum(n),
    percentage = round(sum(percentage), 1),
    peak_hour = hour[which.max(n)],
    .groups = 'drop'
  ) %>%
  arrange(desc(total_detections))

cat("\nTime Period Summary:\n")
print(kable(time_period_summary))

# ================================================================================
# 4. SPECIES CLASSIFICATION AND RECOMMENDATIONS
# ================================================================================

cat("\n4. Species classification for modeling...\n")

# Classify species based on detection numbers and spatial coverage
species_modeling_classification <- species_summary_table %>%
  mutate(
    modeling_suitability = case_when(
      total_detections >= 500 & stations_present >= 20 ~ "Excellent for all models",
      total_detections >= 200 & stations_present >= 15 ~ "Good for occupancy models",
      total_detections >= 100 & stations_present >= 10 ~ "Suitable for single-site models",
      total_detections >= 50 & stations_present >= 5 ~ "Marginal for modeling",
      TRUE ~ "Insufficient data"
    ),
    priority_level = case_when(
      Species %in% c("Tiger", "Elephant", "Snow leopard", "Clouded leopard") ~ "Conservation Priority",
      total_detections >= 1000 ~ "High Priority",
      total_detections >= 500 ~ "Medium Priority",
      TRUE ~ "Low Priority"
    )
  )

# Species recommendations for different model types
excellent_species <- species_modeling_classification %>%
  filter(modeling_suitability == "Excellent for all models") %>%
  pull(Species)

good_species <- species_modeling_classification %>%
  filter(modeling_suitability == "Good for occupancy models") %>%
  pull(Species)

conservation_priority <- species_modeling_classification %>%
  filter(priority_level == "Conservation Priority") %>%
  pull(Species)

cat("SPECIES RECOMMENDATIONS FOR MODELING:\n")
cat("\nExcellent for all models (n =", length(excellent_species), "):\n")
cat(paste(excellent_species, collapse = ", "), "\n")

cat("\nGood for occupancy models (n =", length(good_species), "):\n")
cat(paste(good_species, collapse = ", "), "\n")

cat("\nConservation priority species:\n")
cat(paste(conservation_priority, collapse = ", "), "\n")

# Export modeling recommendations
write_csv(species_modeling_classification, file.path(tbl_dir, "species_modeling_recommendations.csv"))

# ================================================================================
# 5. SPATIAL PATTERNS SUMMARY
# ================================================================================

cat("\n5. Spatial patterns summary...\n")

# Spatial clustering analysis - identify high-diversity hotspots
spatial_summary <- data %>%
  group_by(latitude, longitude) %>%
  summarise(
    station = first(station),
    species_richness = n_distinct(Species),
    total_detections = n(),
    .groups = 'drop'
  ) %>%
  mutate(
    richness_quartile = ntile(species_richness, 4),
    detection_quartile = ntile(total_detections, 4),
    hotspot_score = richness_quartile + detection_quartile
  ) %>%
  arrange(desc(hotspot_score))

# Identify biodiversity hotspots (top quartile for both richness and detections)
hotspots <- spatial_summary %>%
  filter(hotspot_score >= 7) %>%
  select(station, latitude, longitude, species_richness, total_detections, hotspot_score)

cat("Biodiversity Hotspots (top stations for richness and detections):\n")
print(kable(hotspots, digits = 4))

# Export spatial data
write_csv(spatial_summary, file.path(tbl_dir, "spatial_patterns_summary.csv"))

# ================================================================================
# 6. DETECTION EFFICIENCY ANALYSIS
# ================================================================================

cat("\n6. Detection efficiency analysis...\n")

# Calculate detection efficiency metrics
efficiency_metrics <- data %>%
  group_by(station) %>%
  summarise(
    survey_days = as.numeric(max(Date) - min(Date)) + 1,
    total_detections = n(),
    species_richness = n_distinct(Species),
    detection_rate = total_detections / survey_days,
    species_accumulation_rate = species_richness / survey_days,
    .groups = 'drop'
  ) %>%
  mutate(
    efficiency_score = scale(detection_rate)[,1] + scale(species_accumulation_rate)[,1],
    efficiency_rank = rank(-efficiency_score)
  ) %>%
  arrange(efficiency_rank)

cat("Most Efficient Stations (top 10):\n")
print(kable(head(efficiency_metrics, 10), digits = 3))

# ================================================================================
# 7. KEY INSIGHTS AND RECOMMENDATIONS
# ================================================================================

cat("\n=== KEY INSIGHTS AND RECOMMENDATIONS ===\n")

# Calculate key metrics
total_species <- length(unique(data$Species))
total_stations <- length(unique(data$station))
total_detections <- nrow(data)
survey_duration <- as.numeric(max(data$Date) - min(data$Date))

# Top species by different metrics
most_detected <- species_summary_table$Species[1]
most_widespread <- species_summary_table %>% arrange(desc(stations_present)) %>% slice(1) %>% pull(Species)
highest_rate <- species_summary_table %>% arrange(desc(mean_detections_per_station)) %>% slice(1) %>% pull(Species)

cat("DATASET OVERVIEW:\n")
cat("- Survey covered", survey_duration, "days across", total_stations, "stations\n")
cat("- Recorded", total_detections, "detections of", total_species, "species\n")
cat("- Most detected species:", most_detected, "(", species_summary_table$total_detections[1], "detections)\n")
cat("- Most widespread species:", most_widespread, "\n")
cat("- Highest detection rate:", highest_rate, "\n")

cat("\nMODELING RECOMMENDATIONS:\n")
cat("1. START WITH SINGLE-SPECIES MODELS:\n")
cat("   - Begin with", excellent_species[1], "(", species_summary_table$total_detections[1], "detections)\n")
cat("   - Test occupancy models with top 5 species\n")
cat("   - Validate detection probability estimation\n")

cat("\n2. MULTI-SPECIES COMMUNITY MODELS:\n")
cat("   - Use top", min(length(excellent_species), 8), "well-detected species\n")
cat("   - Include conservation priority species if data sufficient\n")
cat("   - Consider species interactions and co-occurrence\n")

cat("\n3. SPATIAL ANALYSIS PRIORITIES:\n")
cat("   - Focus on", nrow(hotspots), "identified biodiversity hotspots\n")
cat("   - Investigate corridor connectivity\n")
cat("   - Map species-specific habitat preferences\n")

cat("\n4. TEMPORAL ANALYSIS OPPORTUNITIES:\n")
cat("   - Peak detection period:", monthly_summary$month[1], "\n")
cat("   - Peak activity time:", time_period_summary$time_period[1], "\n")
cat("   - Investigate seasonal migration patterns\n")

cat("\n=== SUMMARY FILES CREATED -> ", tbl_dir, " ===\n")
cat("- top_20_stations_summary.csv\n")
cat("- species_summary_table.csv\n")
cat("- species_modeling_recommendations.csv\n")
cat("- spatial_patterns_summary.csv\n")

cat("\n=== PHASE 2 SUMMARY COMPLETED - READY FOR PHASE 3 ===\n")
