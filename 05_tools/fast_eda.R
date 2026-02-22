################################################################################
# fast_eda.R  — Comprehensive EDA using the canonical dataset
# Uses base R + dplyr only (fast to load). Writes CSVs + plain-text reports.
################################################################################

library(dplyr)

set.seed(42)

project_dir <- "F:/camtrap_ecology_analytics"
data_file   <- file.path(project_dir, "02_data/02_interim/camera_trap_data_canonical.csv")
out_dir     <- file.path(project_dir, "08_results/eda")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

d <- read.csv(data_file, stringsAsFactors = FALSE)
d$Date <- as.Date(d$Date)
d$DateTimeOriginal <- as.POSIXct(d$DateTimeOriginal, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
d$hour  <- as.integer(format(d$DateTimeOriginal, "%H"))
d$month <- as.integer(format(d$Date, "%m"))
d$month_name <- months(d$Date, abbreviate = TRUE)
d$season <- ifelse(d$month %in% c(12,1,2), "Winter",
             ifelse(d$month %in% 3:5, "Spring",
             ifelse(d$month %in% 6:8, "Summer", "Autumn")))

cat("=======================================================\n")
cat(" CAMTRAP EDA REPORT — South-Central Bhutan\n")
cat("=======================================================\n")
cat(sprintf(" Records    : %d\n", nrow(d)))
cat(sprintf(" Stations   : %d\n", length(unique(d$station))))
cat(sprintf(" Species    : %d canonical\n", length(unique(d$Species))))
cat(sprintf(" Date range : %s to %s\n", min(d$Date, na.rm=TRUE), max(d$Date, na.rm=TRUE)))
cat("=======================================================\n\n")

# ── 1. SPECIES DETECTION SUMMARY ─────────────────────────────────────────────
cat("[1] SPECIES DETECTION SUMMARY\n")
sp_summary <- d %>%
  group_by(Species, functional_group) %>%
  summarise(
    n_records  = n(),
    n_stations = n_distinct(station),
    pct_records = round(n() / nrow(d) * 100, 2),
    .groups = "drop"
  ) %>%
  arrange(desc(n_records))

write.csv(sp_summary, file.path(out_dir, "01_species_detection_summary.csv"), row.names = FALSE)

cat("Top 20 species by detections:\n")
print(head(sp_summary, 20), row.names = FALSE)

# ── 2. STATION PRODUCTIVITY SUMMARY ─────────────────────────────────────────
cat("\n[2] STATION PRODUCTIVITY\n")
st_summary <- d %>%
  group_by(station, latitude, longitude) %>%
  summarise(
    n_records       = n(),
    n_species       = n_distinct(Species),
    survey_days     = as.numeric(max(Date) - min(Date)) + 1,
    detection_rate  = round(n() / (as.numeric(max(Date) - min(Date)) + 1), 3),
    dominant_sp     = names(sort(table(Species), decreasing = TRUE))[1],
    .groups = "drop"
  ) %>%
  arrange(desc(n_records))

write.csv(st_summary, file.path(out_dir, "02_station_productivity.csv"), row.names = FALSE)

cat("Top 20 stations by detections:\n")
print(head(st_summary[, c("station","n_records","n_species","detection_rate","dominant_sp")], 20),
      row.names = FALSE)

# ── 3. DAILY ACTIVITY PATTERNS (by functional group) ─────────────────────────
cat("\n[3] HOURLY ACTIVITY BY FUNCTIONAL GROUP\n")
activity <- d %>%
  filter(functional_group %in% c("Ungulate","Carnivore","Primate","Bird")) %>%
  group_by(functional_group, hour) %>%
  summarise(n = n(), .groups = "drop") %>%
  group_by(functional_group) %>%
  mutate(pct = round(n / sum(n) * 100, 2))

write.csv(activity, file.path(out_dir, "03_hourly_activity_by_group.csv"), row.names = FALSE)

# Print summary: peak hours
peak_hours <- activity %>%
  group_by(functional_group) %>%
  slice_max(pct, n = 3) %>%
  summarise(peak_hours = paste(hour, collapse = ", "))
print(peak_hours, row.names = FALSE)

# ── 4. KEY WILDLIFE TEMPORAL PATTERNS ────────────────────────────────────────
cat("\n[4] KEY SPECIES TEMPORAL PATTERNS\n")
key_sp <- c("Tiger", "Common Leopard", "Gaur", "Barking Deer",
            "Asian Elephant", "Dhole", "Clouded Leopard")

sp_activity <- d %>%
  filter(Species %in% key_sp) %>%
  group_by(Species, hour) %>%
  summarise(n = n(), .groups = "drop") %>%
  group_by(Species) %>%
  mutate(pct = round(n / sum(n) * 100, 2)) %>%
  ungroup()

write.csv(sp_activity, file.path(out_dir, "04_key_species_hourly_activity.csv"), row.names = FALSE)

# Diel category
sp_diel <- d %>%
  filter(Species %in% key_sp) %>%
  mutate(
    period = case_when(
      hour >= 6 & hour < 12 ~ "Morning(6-12)",
      hour >= 12 & hour < 18 ~ "Afternoon(12-18)",
      hour >= 18 | hour < 0  ~ "Evening(18-24)",
      TRUE ~ "Night(0-6)"
    )
  ) %>%
  group_by(Species, period) %>%
  summarise(n = n(), .groups = "drop") %>%
  group_by(Species) %>%
  mutate(pct = round(n / sum(n) * 100, 1)) %>%
  tidyr::pivot_wider(id_cols = Species, names_from = period, values_from = pct, values_fill = 0)

cat("Key species diel activity (% of detections):\n")
print(sp_diel, row.names = FALSE)
write.csv(sp_diel, file.path(out_dir, "05_key_species_diel_activity.csv"), row.names = FALSE)

# ── 5. TIGER ANALYSIS ────────────────────────────────────────────────────────
cat("\n[5] TIGER ANALYSIS\n")
tiger <- d %>% filter(Species == "Tiger")
cat(sprintf("  Total tiger detections : %d\n", nrow(tiger)))
cat(sprintf("  Stations with tiger    : %d / %d\n",
            length(unique(tiger$station)), length(unique(d$station))))

tiger_stations <- tiger %>%
  group_by(station, latitude, longitude) %>%
  summarise(n_tiger = n(), .groups = "drop") %>%
  arrange(desc(n_tiger))
cat("  Tiger detections per station:\n")
print(tiger_stations, row.names = FALSE)
write.csv(tiger_stations, file.path(out_dir, "06_tiger_station_summary.csv"), row.names = FALSE)

# Tiger hourly
tiger_hourly <- tiger %>%
  group_by(hour) %>%
  summarise(n = n()) %>%
  mutate(pct = round(n / sum(n) * 100, 1))
cat("  Tiger hourly activity:\n")
print(tiger_hourly, row.names = FALSE)

# Tiger nocturnality index (night = 18:00–06:00)
tiger_night_pct <- sum(tiger$hour >= 18 | tiger$hour < 6) / nrow(tiger) * 100
cat(sprintf("  Tiger nocturnality (18h-6h): %.1f%%\n", tiger_night_pct))

# ── 6. PREDATOR–PREY OVERLAP ─────────────────────────────────────────────────
cat("\n[6] NAIVE PREDATOR-PREY STATION OVERLAP\n")
predators <- c("Tiger", "Common Leopard", "Dhole", "Clouded Leopard")
prey      <- c("Barking Deer", "Sambar", "Gaur", "Wild Boar", "Asian Elephant")

get_stations <- function(sp) unique(d$station[d$Species == sp])

overlap_mat <- outer(
  predators, prey,
  Vectorize(function(p, q) {
    length(intersect(get_stations(p), get_stations(q)))
  })
)
rownames(overlap_mat) <- predators
colnames(overlap_mat) <- prey
cat("Shared stations (predator rows × prey cols):\n")
print(overlap_mat)
write.csv(as.data.frame(overlap_mat),
          file.path(out_dir, "07_predator_prey_station_overlap.csv"))

# ── 7. SPECIES RICHNESS BY LAND MANAGEMENT UNIT ──────────────────────────────
cat("\n[7] SPECIES RICHNESS BY MANAGEMENT UNIT\n")
d$unit <- sub("_.*", "", d$station)  # PWS, RMNP, SFD
unit_summary <- d %>%
  group_by(unit) %>%
  summarise(
    n_stations = n_distinct(station),
    n_records  = n(),
    n_species  = n_distinct(Species),
    n_large_carnivores = n_distinct(Species[Species %in%
      c("Tiger","Common Leopard","Clouded Leopard","Dhole","Asiatic Black Bear")]),
    .groups = "drop"
  ) %>%
  mutate(records_per_station = round(n_records / n_stations, 1))

cat("By management unit (PWS=Phipsoo WS, RMNP=Royal Manas NP, SFD=South Forest Div):\n")
print(unit_summary, row.names = FALSE)
write.csv(unit_summary, file.path(out_dir, "08_richness_by_management_unit.csv"),
          row.names = FALSE)

# ── 8. SEASONAL PATTERNS ─────────────────────────────────────────────────────
cat("\n[8] SEASONAL PATTERNS\n")
seasonal <- d %>%
  filter(Species %in% key_sp) %>%
  group_by(Species, season) %>%
  summarise(n = n(), .groups = "drop") %>%
  group_by(Species) %>%
  mutate(pct = round(n / sum(n) * 100, 1)) %>%
  tidyr::pivot_wider(id_cols = Species, names_from = season, values_from = pct, values_fill = 0)

print(seasonal, row.names = FALSE)
write.csv(seasonal, file.path(out_dir, "09_key_species_seasonal_patterns.csv"), row.names = FALSE)

# ── 9. HUMAN DISTURBANCE SIGNAL ──────────────────────────────────────────────
cat("\n[9] HUMAN DISTURBANCE SIGNAL\n")
human_stations <- unique(d$station[d$Species == "Human"])
cat(sprintf("  Human detected at %d / %d stations\n",
            length(human_stations), length(unique(d$station))))

# Do large carnivores avoid high-human stations?
human_freq <- d %>%
  filter(Species == "Human") %>%
  count(station, name = "human_n")

carnivore_freq <- d %>%
  filter(Species %in% c("Tiger","Common Leopard","Clouded Leopard","Dhole")) %>%
  count(station, name = "carnivore_n")

disturbance_df <- full_join(human_freq, carnivore_freq, by = "station") %>%
  mutate(human_n = coalesce(human_n, 0L),
         carnivore_n = coalesce(carnivore_n, 0L))

cor_val <- cor(disturbance_df$human_n, disturbance_df$carnivore_n, use = "complete.obs")
cat(sprintf("  Spearman corr (human freq × large carnivore freq): %.3f\n",
            cor(disturbance_df$human_n, disturbance_df$carnivore_n,
                method = "spearman", use = "complete.obs")))
cat("  (negative = carnivores avoid high-human areas)\n")

write.csv(disturbance_df, file.path(out_dir, "10_human_carnivore_station_freq.csv"),
          row.names = FALSE)

# ── SUMMARY ───────────────────────────────────────────────────────────────────
cat("\n=======================================================\n")
cat(" EDA COMPLETE. Outputs written to:\n")
cat(sprintf("  %s/\n", out_dir))
cat(" Files:\n")
for (f in list.files(out_dir)) cat(sprintf("  - %s\n", f))
cat("=======================================================\n")
