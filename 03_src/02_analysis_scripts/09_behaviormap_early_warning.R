############################################################
# BehaviorMap: Early-Warning System from Camera-Trap Data
# Data: camera_trap_data_cleaned.csv
# Author: Wangdi
# R version: 4.x
############################################################

# ==========================================================
# 0. PACKAGES
# ==========================================================
# Install if needed:
# install.packages(c("tidyverse", "lubridate", "entropy",
#                    "survival", "circular", "sf", "terra",
#                    "igraph", "spatstat.geom"))

library(tidyverse)
library(lubridate)
library(entropy)
library(survival)
library(circular)
library(sf)
library(terra)
library(igraph)
library(spatstat.geom)

# Global publication theme (300 DPI outputs via ggsave)
theme_set(
  theme_bw(base_size = 12) +
    theme(panel.grid.minor = element_blank(),
          strip.background = element_blank())
)

# ==========================================================
# 1. CONFIG: EDIT THIS SECTION
# ==========================================================

# 1.1 Input data file
data_path <- cfg$paths$cleaned_data_file
dir.create(file.path(cfg$paths$results_dir, "behaviormap"), recursive = TRUE, showWarnings = FALSE)

# 1.2 Functional groups — canonical names from camera_trap_data_canonical.csv
predator_species   <- c("Tiger")
elephant_species   <- c("Asian Elephant")
prey_species       <- c("Sambar", "Wild Boar", "Barking Deer", "Gaur",
                        "Himalayan Serow", "Sambar Deer")   # canonical + aliases
mesopredator_spp   <- c("Common Leopard", "Dhole", "Leopard Cat")
human_species      <- c("Human", "Domestic Livestock", "Vehicle",
                        "Domestic Animal", "Domestic Dog")

# 1.3 Parameters
independence_threshold_mins <- 60     # event independence
pre_days      <- 7                    # pre-event window length
post_windows  <- list(
  "post_0_1d"  = c(0, 1),
  "post_1_3d"  = c(1, 3),
  "post_3_7d"  = c(3, 7),
  "post_7_14d" = c(7, 14)
)

alpha_decay <- 5000   # decay constant (meters) for FDI/DPG
bews_weights <- c(
  PAI   = 1,
  RT50  = 1,
  dH    = 1,
  FDI   = 1,
  DPG   = 1
)

# ==========================================================
# 2. LOAD DATA
# ==========================================================
df_raw <- read.csv(data_path, stringsAsFactors = FALSE)

# Check column names quickly
print(names(df_raw))

# Expected key columns (already present in your file):
# "station", "Species", "DateTimeOriginal", "Date", "Time",
# "delta.time.mins", "latitude", "longitude",
# "setup_date", "retrieval_date", "FileName", "Directory",
# "Species_Original", "DateTimeOriginal_Raw"

# ==========================================================
# 3. BASIC CLEANING AND TIME PARSING
# ==========================================================
df <- df_raw %>%
  mutate(
    DateTimeOriginal = ymd_hms(DateTimeOriginal, quiet = TRUE),
    Date             = ymd(Date, quiet = TRUE),
    Time_hms         = hms(Time),
    hour             = hour(DateTimeOriginal),
    # fallback if delta.time.mins missing (should not be needed)
    delta.time.mins  = ifelse(is.na(delta.time.mins),
                              as.numeric(difftime(DateTimeOriginal,
                                                  lag(DateTimeOriginal),
                                                  units = "mins")),
                              delta.time.mins)
  ) %>%
  arrange(station, Species, DateTimeOriginal)

# ==========================================================
# 4. DEFINE FUNCTIONAL GROUPS
# ==========================================================
df <- df %>%
  mutate(
    group = case_when(
      Species %in% predator_species   ~ "predator",
      Species %in% elephant_species   ~ "elephant",
      Species %in% prey_species       ~ "prey",
      Species %in% mesopredator_spp   ~ "mesopredator",
      Species %in% human_species      ~ "human",
      TRUE                            ~ "other"
    )
  )

# ==========================================================
# 5. EVENT INDEPENDENCE (60-minute rule within station + species)
# ==========================================================
df <- df %>%
  group_by(station, Species) %>%
  arrange(DateTimeOriginal, .by_group = TRUE) %>%
  mutate(
    new_event = if_else(
      is.na(delta.time.mins) | delta.time.mins >= independence_threshold_mins,
      1L, 0L
    ),
    event_id = cumsum(replace_na(new_event, 1L))
  ) %>%
  ungroup()

# Collapse to independent events (keep first record per event_id)
events <- df %>%
  group_by(station, Species, group, event_id) %>%
  summarise(
    DateTimeOriginal = first(DateTimeOriginal),
    Date             = first(Date),
    hour             = first(hour),
    latitude         = first(latitude),
    longitude        = first(longitude),
    .groups = "drop"
  )

# ==========================================================
# 6. BASELINE DIEL ACTIVITY AND ENTROPY
# ==========================================================

# 6.1 Diel activity (hourly counts per species + station)
activity_hourly <- events %>%
  group_by(station, Species, hour) %>%
  summarise(n = n(), .groups = "drop")

# 6.2 Baseline entropy H for each species per station
entropy_baseline <- activity_hourly %>%
  group_by(station, Species) %>%
  summarise(
    total = sum(n),
    p     = list(n / sum(n)),
    .groups = "drop"
  ) %>%
  rowwise() %>%
  mutate(
    H_baseline = ifelse(length(p) > 1,
                        entropy::entropy(unlist(p), unit = "log"),
                        0)
  ) %>%
  ungroup() %>%
  select(station, Species, H_baseline)

# ==========================================================
# 7. IDENTIFY PREDATOR (TIGER) AND HUMAN EVENTS
# ==========================================================
tiger_events <- events %>%
  filter(Species %in% predator_species) %>%
  mutate(
    T0        = DateTimeOriginal,
    event_id_pred = row_number()
  )

human_events <- events %>%
  filter(group == "human") %>%
  mutate(
    T0        = DateTimeOriginal,
    event_id_human = row_number()
  )

# Convenience: prey-only events
prey_events <- events %>%
  filter(group == "prey")

# ==========================================================
# 8. LOCAL EARLY-WARNING INDICATORS
# ==========================================================

# 8.1 Helper: compute detection rate in a time window
# window specified relative to T0 in days
get_detection_rate <- function(T0, station_id, species_vec, days_min, days_max, ev_df) {
  t_start <- T0 + days_min * 86400
  t_end   <- T0 + days_max * 86400
  
  n <- ev_df %>%
    filter(
      station == station_id,
      Species %in% species_vec,
      DateTimeOriginal >= t_start,
      DateTimeOriginal <  t_end
    ) %>%
    nrow()
  
  effort_days <- as.numeric(difftime(t_end, t_start, units = "days"))
  if (effort_days <= 0) return(NA_real_)
  n / effort_days
}

# 8.2 Predator Arrival Impact (PAI) per event, then aggregate
pai_list <- list()

for (i in seq_len(nrow(tiger_events))) {
  te <- tiger_events[i, ]
  st <- te$station
  T0 <- te$T0
  
  pre_rate <- get_detection_rate(T0, st, prey_species,
                                 days_min = -pre_days,
                                 days_max = -1,
                                 ev_df = prey_events)
  
  post_rate <- get_detection_rate(T0, st, prey_species,
                                  days_min = 0,
                                  days_max = 1,
                                  ev_df = prey_events)
  
  PAI <- ifelse(!is.na(pre_rate) & pre_rate > 0,
                1 - (post_rate / pre_rate),
                NA_real_)
  
  pai_list[[i]] <- tibble(
    station = st,
    event_id_pred = te$event_id_pred,
    pre_rate = pre_rate,
    post_rate = post_rate,
    PAI = PAI
  )
}

PAI_events <- bind_rows(pai_list)

# Aggregate PAI per station (mean, ignoring NAs)
PAI_station <- PAI_events %>%
  group_by(station) %>%
  summarise(
    PAI_mean = mean(PAI, na.rm = TRUE),
    n_events = n(),
    .groups = "drop"
  )

# 8.3 Time-to-Return (RT50, RT90) using survival
# Build dataset of survival times for prey, per predator event and station
tt_list <- list()

for (i in seq_len(nrow(tiger_events))) {
  te <- tiger_events[i, ]
  st <- te$station
  T0 <- te$T0
  
  # first prey detection after T0 at this station
  post_prey <- prey_events %>%
    filter(station == st,
           DateTimeOriginal > T0) %>%
    arrange(DateTimeOriginal)
  
  if (nrow(post_prey) == 0) next
  
  t_first <- post_prey$DateTimeOriginal[1]
  time_days <- as.numeric(difftime(t_first, T0, units = "days"))
  
  tt_list[[i]] <- tibble(
    station = st,
    event_id_pred = te$event_id_pred,
    time_days = time_days,
    status = 1  # 1 = event observed, 0 = censored (simplified)
  )
}

tt_data <- bind_rows(tt_list)

# Fit simple Cox model (can be extended with covariates)
if (nrow(tt_data) > 0) {
  cox_fit <- coxph(Surv(time_days, status) ~ 1, data = tt_data)
  
  # Estimate RT50 and RT90 from survival curve
  surv_est <- survfit(cox_fit)
  # Find time when survival drops to 0.5 and 0.1 (since 1 - 0.9 = 0.1)
  # Note: here survival is "not yet returned"; lower S = faster return.
  
  RT50 <- approx(x = surv_est$surv,
                 y = surv_est$time,
                 xout = 0.5,
                 ties = "ordered")$y
  
  RT90 <- approx(x = surv_est$surv,
                 y = surv_est$time,
                 xout = 0.1,
                 ties = "ordered")$y
  
} else {
  RT50 <- NA_real_
  RT90 <- NA_real_
}

RT_summary <- tibble(
  RT50 = RT50,
  RT90 = RT90
)

# 8.4 Behavioral Entropy Shift (ΔH)
# For simplicity: recompute entropy using only post-disturbance window (e.g. 0–7 days)
# Here we illustrate for all prey events following any predator event (global ΔH).

if (nrow(tiger_events) > 0) {
  T0_min <- min(tiger_events$T0, na.rm = TRUE)
  T0_max <- max(tiger_events$T0, na.rm = TRUE)
  
  # Define a global post-disturbance period (e.g. from first tiger event to last + 7 days)
  post_start <- T0_min
  post_end   <- T0_max + 7 * 86400
  
  prey_post <- prey_events %>%
    filter(DateTimeOriginal >= post_start,
           DateTimeOriginal <= post_end)
  
  activity_hourly_post <- prey_post %>%
    group_by(station, Species, hour) %>%
    summarise(n = n(), .groups = "drop")
  
  entropy_post <- activity_hourly_post %>%
    group_by(station, Species) %>%
    summarise(
      total = sum(n),
      p     = list(n / sum(n)),
      .groups = "drop"
    ) %>%
    rowwise() %>%
    mutate(
      H_post = ifelse(length(p) > 1,
                      entropy::entropy(unlist(p), unit = "log"),
                      0)
    ) %>%
    ungroup() %>%
    select(station, Species, H_post)
  
  entropy_shift <- entropy_baseline %>%
    full_join(entropy_post, by = c("station", "Species")) %>%
    mutate(
      H_baseline = replace_na(H_baseline, 0),
      H_post     = replace_na(H_post, 0),
      dH         = H_post - H_baseline
    )
} else {
  entropy_shift <- entropy_baseline %>%
    mutate(H_post = NA_real_, dH = NA_real_)
}

# ==========================================================
# 9. SPATIAL NETWORK CONSTRUCTION (STATIONS AS NODES)
# ==========================================================
stations_df <- events %>%
  group_by(station) %>%
  summarise(
    latitude  = first(latitude),
    longitude = first(longitude),
    .groups = "drop"
  )

# Convert to sf
stations_sf <- st_as_sf(stations_df,
                        coords = c("longitude", "latitude"),
                        crs = 4326)

# Project to a suitable projected CRS (UTM zone guess for Bhutan; adjust if needed)
# EPSG:32646 or 32645 are common in the region; you may adjust.
stations_sf <- st_transform(stations_sf, 32646)

# Distance matrix (meters)
dist_mat <- st_distance(stations_sf)
dist_mat <- as.numeric(dist_mat)
dim(dist_mat) <- c(nrow(stations_sf), nrow(stations_sf))
rownames(dist_mat) <- stations_sf$station
colnames(dist_mat) <- stations_sf$station

# Build igraph object with edges between all stations (you can threshold if needed)
edge_list <- which(upper.tri(dist_mat), arr.ind = TRUE)
edges <- tibble(
  from = rownames(dist_mat)[edge_list[, 1]],
  to   = colnames(dist_mat)[edge_list[, 2]],
  weight = dist_mat[edge_list]
)

g <- graph_from_data_frame(d = edges,
                           vertices = stations_df,
                           directed = FALSE)

# ==========================================================
# 10. SPATIAL EARLY-WARNING: FDI AND DPG
# ==========================================================

# 10.1 FDI per predator event
FDI_list <- list()

for (i in seq_len(nrow(tiger_events))) {
  te <- tiger_events[i, ]
  st_i <- te$station
  
  if (!st_i %in% V(g)$name) next
  
  # Network distances from this station to all others
  dists <- distances(g, v = st_i, to = V(g), weights = E(g)$weight)
  dists <- as.numeric(dists)
  names(dists) <- V(g)$name
  
  # Join with station-level PAI_mean
  tmp <- PAI_station %>%
    filter(station %in% names(dists)) %>%
    mutate(
      d_ij = dists[station],
      w    = exp(-d_ij / alpha_decay)
    )
  
  if (nrow(tmp) == 0) next
  
  FDI_i <- mean(tmp$PAI_mean * tmp$w, na.rm = TRUE)
  
  FDI_list[[i]] <- tibble(
    event_id_pred = te$event_id_pred,
    station       = st_i,
    FDI           = FDI_i
  )
}

FDI_events <- bind_rows(FDI_list)

FDI_station <- FDI_events %>%
  group_by(station) %>%
  summarise(FDI_mean = mean(FDI, na.rm = TRUE),
            .groups = "drop")

# 10.2 DPG per human event (analogous to FDI but using prey suppression near human events)

# For simplicity, re-use PAI_station as sensitivity metric, but you may define human-specific PAI.
DPG_list <- list()

for (i in seq_len(nrow(human_events))) {
  he <- human_events[i, ]
  st_i <- he$station
  
  if (!st_i %in% V(g)$name) next
  
  dists <- distances(g, v = st_i, to = V(g), weights = E(g)$weight)
  dists <- as.numeric(dists)
  names(dists) <- V(g)$name
  
  tmp <- PAI_station %>%
    filter(station %in% names(dists)) %>%
    mutate(
      d_ij = dists[station],
      w    = exp(-d_ij / alpha_decay)
    )
  
  if (nrow(tmp) == 0) next
  
  DPG_i <- mean(tmp$PAI_mean * tmp$w, na.rm = TRUE)
  
  DPG_list[[i]] <- tibble(
    event_id_human = he$event_id_human,
    station        = st_i,
    DPG            = DPG_i
  )
}

DPG_events <- bind_rows(DPG_list)

DPG_station <- DPG_events %>%
  group_by(station) %>%
  summarise(DPG_mean = mean(DPG, na.rm = TRUE),
            .groups = "drop")

# ==========================================================
# 11. MERGE INDICATORS AND COMPUTE BEWS
# ==========================================================

# Convert station-level metrics into a single table
metrics_station <- stations_df %>%
  left_join(PAI_station, by = "station") %>%
  left_join(FDI_station, by = "station") %>%
  left_join(DPG_station, by = "station")

# Join entropy shift (averaged across prey species per station)
entropy_station <- entropy_shift %>%
  filter(Species %in% prey_species) %>%
  group_by(station) %>%
  summarise(
    dH_mean = mean(dH, na.rm = TRUE),
    .groups = "drop"
  )

metrics_station <- metrics_station %>%
  left_join(entropy_station, by = "station")

# Add global RT50/RT90 (same for all stations in this simple implementation)
metrics_station <- metrics_station %>%
  mutate(
    RT50 = RT_summary$RT50[1],
    RT90 = RT_summary$RT90[1]
  )

# Scale metrics (z-scores) before combining.
# Returns 0 for constant vectors (sd=0) — a constant metric contributes zero
# discriminatory information, so every station is "at the mean" (z=0).
scale_na <- function(x) {
  if (all(is.na(x))) return(x)
  if (sd(x, na.rm = TRUE) == 0) return(rep(0, length(x)))
  as.numeric(scale(x))
}

metrics_station <- metrics_station %>%
  mutate(
    PAI_z  = scale_na(PAI_mean),
    RT50_z = scale_na(RT50),
    dH_z   = scale_na(dH_mean),
    FDI_z  = scale_na(FDI_mean),
    DPG_z  = scale_na(DPG_mean)
  )

# Apply weights — weighted mean of non-NA z-scores so stations with sparse data
# (e.g. no tiger events → PAI_z = NA) still receive a valid BEWS score from the
# metrics that are available.
metrics_station <- metrics_station %>%
  rowwise() %>%
  mutate(
    BEWS = {
      z_vals <- c(PAI = PAI_z, RT50 = RT50_z, dH = dH_z, FDI = FDI_z, DPG = DPG_z)
      w_vals <- bews_weights[names(z_vals)]
      ok <- !is.na(z_vals)
      if (sum(ok) == 0) NA_real_
      else sum(z_vals[ok] * w_vals[ok]) / sum(w_vals[ok])
    }
  ) %>%
  ungroup()

# ==========================================================
# 12. EXPORT RESULTS AND QUICK PLOTS
# ==========================================================

# 12.1 Save metrics table
write.csv(metrics_station, file.path(cfg$paths$results_dir, "behaviormap", "behaviormap_station_metrics.csv"), row.names = FALSE)

# 12.2 Simple BEWS map (quick ggplot using sf)
metrics_sf <- stations_sf %>%
  left_join(metrics_station, by = "station")

# Quick plot (you can refine later)
bews_plot <- ggplot() +
  geom_sf(data = metrics_sf, aes(color = BEWS), size = 2) +
  scale_color_viridis_c(option = "plasma", na.value = "grey70") +
  theme_minimal() +
  labs(color = "BEWS", title = "BehaviorMap Early-Warning Score by Station")

ggsave(file.path(cfg$paths$results_dir, "behaviormap", "behaviormap_bews_map.png"),
       bews_plot, width = 8, height = 6, dpi = 300)

# BEWS score bar chart: one bar per station, coloured by alert level
bews_bar <- metrics_station %>%
  filter(!is.na(BEWS)) %>%
  mutate(
    alert_level = case_when(
      BEWS >= 1  ~ "High",
      BEWS >= 0  ~ "Medium",
      TRUE       ~ "Low"
    ),
    alert_level = factor(alert_level, levels = c("Low", "Medium", "High"))
  ) %>%
  ggplot(aes(x = reorder(station, BEWS), y = BEWS, fill = alert_level)) +
  geom_col() +
  coord_flip() +
  scale_fill_manual(
    values = c("Low" = "#2ecc71", "Medium" = "#f39c12", "High" = "#e74c3c")
  ) +
  labs(
    title = "BehaviorMap Early-Warning Scores by Station",
    x = "Station", y = "BEWS Score", fill = "Alert Level"
  ) +
  theme(axis.text.y = element_text(size = 7))

ggsave(file.path(cfg$paths$results_dir, "behaviormap", "behaviormap_bews_scores.png"),
       bews_bar, width = 10, height = 14, dpi = 300)

############################################################
# END OF SCRIPT
############################################################
