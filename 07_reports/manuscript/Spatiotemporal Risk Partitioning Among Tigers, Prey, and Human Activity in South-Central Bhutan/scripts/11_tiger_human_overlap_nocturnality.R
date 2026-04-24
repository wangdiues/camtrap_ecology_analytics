################################################################################
# SCRIPT 3: TIGER–HUMAN OVERLAP AND NOCTURNALITY
################################################################################

# 0. PACKAGES ------------------------------------------------------------------
# install.packages(c("tidyverse", "lubridate", "janitor", "overlap", "betareg", "sf"))
library(tidyverse)
library(lubridate)
library(janitor)
library(overlap)
library(betareg)
library(sf)

set.seed(42)  # reproducibility: overlap bootstrap CI estimation

# Global publication theme (300 DPI outputs via ggsave)
theme_set(
  theme_bw(base_size = 12) +
    theme(panel.grid.minor = element_blank(),
          strip.background = element_blank())
)

output_dir <- file.path(cfg$paths$results_dir, "tiger_human")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

################################################################################
# 1. LOAD DATA -----------------------------------------------------------------
################################################################################

# setwd("F:/PATH/TO/YOUR/DATA")

dat_raw <- read.csv(cfg$paths$cleaned_data_file,
                    stringsAsFactors = FALSE, na.strings = c("", "NA"))

dat <- dat_raw %>%
  clean_names() %>%
  rename(
    station = station,
    species = species,
    lat     = latitude,
    lon     = longitude
  )

# Parse datetime
if ("datetime_original" %in% names(dat)) {
  dat <- dat %>%
    mutate(datetime = ymd_hms(datetime_original, tz = "Asia/Thimphu"))
} else if ("date_time_original" %in% names(dat)) {
  dat <- dat %>%
    mutate(datetime = ymd_hms(date_time_original, tz = "Asia/Thimphu"))
}

dat <- dat %>%
  filter(!is.na(station), !is.na(species), !is.na(datetime))

################################################################################
# 2. DEFINE TIGER AND HUMAN-USE CATEGORIES ------------------------------------
################################################################################

tiger_name <- "Tiger"

human_categories <- c(
  "Human", "Person", "People", "Villager", "Forest staff",
  "Vehicle", "Car", "Jeep", "Motorbike", "Truck",
  "Herdsman", "Cowherd", "Shepherd"
)

dat <- dat %>%
  mutate(
    is_tiger = species == tiger_name,
    is_human = species %in% human_categories
  )

################################################################################
# 3. INDEPENDENT EVENTS --------------------------------------------------------
################################################################################

dat_indep <- dat %>%
  arrange(station, species, datetime) %>%
  group_by(station, species) %>%
  mutate(
    dt_prev = as.numeric(difftime(datetime, lag(datetime), units = "mins")),
    independent = if_else(is.na(dt_prev) | dt_prev >= 20, TRUE, FALSE)
  ) %>%
  ungroup() %>%
  filter(independent)

################################################################################
# 4. HUMAN-USE INTENSITY PER STATION ------------------------------------------
################################################################################

# Trap effort per station
effort_station <- dat_indep %>%
  group_by(station) %>%
  summarise(
    first_day = as.Date(min(datetime)),
    last_day  = as.Date(max(datetime)),
    trap_days = as.numeric(last_day - first_day) + 1,
    .groups   = "drop"
  )

human_counts <- dat_indep %>%
  group_by(station) %>%
  summarise(
    human_events = sum(is_human),
    tiger_events = sum(is_tiger),
    .groups = "drop"
  )

station_human <- human_counts %>%
  left_join(effort_station, by = "station") %>%
  mutate(
    trap_days = if_else(trap_days <= 0 | is.na(trap_days), 1, trap_days),
    human_rate = human_events / trap_days * 100,
    tiger_rate = tiger_events / trap_days * 100
  )

################################################################################
# 5. ACTIVITY PATTERNS AND TIGER–HUMAN OVERLAP --------------------------------
################################################################################

time_to_rad <- function(dt) {
  sec <- hour(dt) * 3600 + minute(dt) * 60 + second(dt)
  (sec / 86400) * 2 * pi
}

dat_indep <- dat_indep %>%
  mutate(
    time_rad = time_to_rad(datetime)
  )

dat_tiger <- dat_indep %>% filter(is_tiger)
dat_human <- dat_indep %>% filter(is_human)

# Ridout & Linkie (2009) recommend >= 75 detections for reliable overlap
if (nrow(dat_tiger) < 75) {
  warning(sprintf("Tiger has %d detections (<75) -- overlap estimate may be unreliable", nrow(dat_tiger)))
}
if (nrow(dat_human) < 75) {
  warning(sprintf("Human has %d detections (<75) -- overlap estimate may be unreliable", nrow(dat_human)))
}
if (nrow(dat_tiger) < 20 | nrow(dat_human) < 20) {
  warning("Low number of tiger or human events for robust overlap analysis.")
}

x <- dat_tiger$time_rad
y <- dat_human$time_rad

est_type <- ifelse(length(x) > 75 & length(y) > 75, "Dhat4", "Dhat1")
overlap_val <- overlap::overlapEst(x, y, type = est_type)
ci <- overlap::bootstrap(x, y, nb = 999, type = est_type)

overlap_results <- tibble(
  species1   = "Tiger",
  species2   = "Human-use",
  n_tiger    = length(x),
  n_human    = length(y),
  estimator  = est_type,
  overlap    = overlap_val,
  ci_lower   = quantile(ci, 0.025),
  ci_upper   = quantile(ci, 0.975)
)

write.csv(overlap_results,
          file.path(output_dir, "tiger_human_overlap_results.csv"),
          row.names = FALSE)

# Activity overlap plot — ggplot at 300 DPI
xgrid     <- seq(0, 2 * pi, length.out = 512)
bw_tiger  <- overlap::getBandWidth(x)
bw_human  <- overlap::getBandWidth(y)
kd_tiger  <- overlap::densityFit(x, xgrid, bw_tiger)
kd_human  <- overlap::densityFit(y, xgrid, bw_human)

hours <- xgrid / (2 * pi) * 24

df_kd <- tibble(
  hour     = rep(hours, 2),
  density  = c(kd_tiger, kd_human),
  Category = rep(c("Tiger", "Human-use"), each = 512)
)
df_ribbon <- tibble(
  hour = hours,
  ymax = pmin(kd_tiger, kd_human)
)

p_overlap <- ggplot() +
  geom_ribbon(data = df_ribbon,
              aes(x = hour, ymin = 0, ymax = ymax),
              fill = "grey70", alpha = 0.6) +
  geom_line(data = df_kd,
            aes(x = hour, y = density, colour = Category), linewidth = 1.2) +
  scale_colour_manual(values = c("Tiger" = "black", "Human-use" = "#c0392b")) +
  scale_x_continuous(breaks = seq(0, 24, 4), limits = c(0, 24),
                     labels = paste0(seq(0, 24, 4), "h")) +
  labs(x = "Hour of day", y = "Activity density",
       title = "Daily activity overlap: Tiger vs Human-use",
       colour = NULL) +
  theme(legend.position = "top")

ggsave(file.path(output_dir, "tiger_human_activity_overlap.png"),
       p_overlap, width = 8, height = 5, dpi = 300)

################################################################################
# 6. NOCTURNALITY INDEX PER STATION -------------------------------------------
################################################################################

dat_tiger_indep <- dat_indep %>%
  filter(is_tiger) %>%
  mutate(hour = hour(datetime),
         night = if_else(hour >= 18 | hour < 6, 1L, 0L))

noct_station <- dat_tiger_indep %>%
  group_by(station) %>%
  summarise(
    tiger_events = n(),
    night_events = sum(night),
    nocturnality_raw = night_events / tiger_events,
    .groups = "drop"
  ) %>%
  filter(tiger_events >= 5)  # >= 5 tiger events minimum for stable nocturnality ratio

# Join with human station metrics
noct_station <- noct_station %>%
  left_join(station_human, by = "station",
            suffix = c("_noct", "_human")) %>%
  filter(!is.na(human_rate))

################################################################################
# 7. ADD BASIC ENVIRONMENTAL COVARIATES (OPTIONAL PLACEHOLDERS) ---------------
################################################################################

# If you already have a station-level covariate table, join it here.
# Example placeholder:
# env_data <- read.csv("station_environment_covariates.csv")
# noct_station <- noct_station %>% left_join(env_data, by = "station")

# For now, we will fit a model with human_rate only.

################################################################################
# 8. BETA REGRESSION: NOCTURNALITY ~ HUMAN RATE -------------------------------
################################################################################

# Adjust boundaries (0,1) to (0,1) open interval
epsilon <- 1e-4
noct_station <- noct_station %>%
  mutate(
    nocturnality = pmin(pmax(nocturnality_raw, epsilon), 1 - epsilon)
  )

# Basic beta regression
m1 <- betareg(
  nocturnality ~ human_rate,
  data = noct_station
)

summary(m1)

capture.output(summary(m1),
               file = file.path(output_dir, "beta_reg_nocturnality_human.txt"))

################################################################################
# 9. SPATIAL EXPORT / MAPPING --------------------------------------------------
################################################################################

# Extract coordinates for mapping
coords_station <- dat %>%
  group_by(station) %>%
  summarise(
    lat = first(lat),
    lon = first(lon),
    .groups = "drop"
  )

noct_station <- noct_station %>%
  left_join(coords_station, by = "station") %>%
  filter(!is.na(lat), !is.na(lon))

write.csv(noct_station,
          file.path(output_dir, "station_nocturnality_human.csv"),
          row.names = FALSE)

# Quick map of nocturnality as points (if you use GIS or R mapping later)
stations_sf <- st_as_sf(noct_station,
                        coords = c("lon", "lat"),
                        crs = 4326)

# Nocturnality vs human-use scatter — ggplot at 300 DPI
p_noct <- ggplot(noct_station,
                 aes(x = human_rate, y = nocturnality_raw)) +
  geom_point(colour = "steelblue", size = 3, alpha = 0.8) +
  geom_smooth(method = "lm", se = TRUE,
              colour = "#c0392b", fill = "#c0392b", alpha = 0.15) +
  coord_cartesian(ylim = c(0, 1)) +
  labs(x = "Human-use rate (events per 100 trap-days)",
       y = "Tiger nocturnality (raw proportion)",
       title = "Tiger nocturnality vs human disturbance")

ggsave(file.path(output_dir, "nocturnality_vs_human_rate.png"),
       p_noct, width = 7, height = 5, dpi = 300)

################################################################################
# END OF SCRIPT 3
################################################################################
