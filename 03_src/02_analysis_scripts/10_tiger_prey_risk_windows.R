################################################################################
# SCRIPT 1: TIGER–PREY RISK WINDOWS, TIME-TO-RETURN, VULNERABILITY
# Author: Wangdi
# Data: camera_trap_data_cleaned.csv
################################################################################

# 0. PACKAGES ------------------------------------------------------------------
# install.packages(c("tidyverse", "lubridate", "janitor", "overlap", "patchwork"))
library(tidyverse)
library(lubridate)
library(janitor)
library(overlap)
library(patchwork)

set.seed(42)  # reproducibility: overlap bootstrap CI estimation

# Global publication theme (300 DPI outputs via ggsave)
theme_set(
  theme_bw(base_size = 12) +
    theme(panel.grid.minor = element_blank(),
          strip.background = element_blank())
)

output_dir <- file.path(cfg$paths$results_dir, "tiger_prey")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

################################################################################
# 1. LOAD AND CLEAN DATA -------------------------------------------------------
################################################################################

# Set working directory to folder containing your CSV
# setwd("F:/PATH/TO/YOUR/DATA")

dat_raw <- read.csv(cfg$paths$cleaned_data_file,
                    stringsAsFactors = FALSE, na.strings = c("", "NA"))

dat <- dat_raw %>%
  clean_names() %>%
  # Standardize key names
  rename(
    station  = station,              # adjust if different
    species  = species,              # "
    lat      = latitude,             # "
    lon      = longitude             # "
  )

# Check columns
glimpse(dat)

# Parse datetime (assuming ISO-like DateTimeOriginal)
# Adjust if your column name is different after clean_names()
if ("datetime_original" %in% names(dat)) {
  dat <- dat %>%
    mutate(datetime = ymd_hms(datetime_original, tz = "Asia/Thimphu"))
} else if ("date_time_original" %in% names(dat)) {
  dat <- dat %>%
    mutate(datetime = ymd_hms(date_time_original, tz = "Asia/Thimphu"))
} else {
  stop("Check datetime column name in the dataset.")
}

dat <- dat %>%
  filter(!is.na(station),
         !is.na(species),
         !is.na(datetime))

################################################################################
# 2. FILTER TO TIGERS AND UNGULATE PREY ---------------------------------------
################################################################################

tiger_name <- "Tiger"

prey_species <- c(
  "Barking Deer", "Barking deer", "Muntjac",
  "Sambar Deer", "Sambar deer", "Sambar",
  "Wild Pig", "Wild pig", "Wild Boar", "Wild boar",
  "Sus scrofa",
  "Gaur", "Bos gaurus",
  "Himalayan Serow", "Himalayan serow",
  "Serow", "Capricornis thar"
)

dat <- dat %>%
  mutate(
    is_tiger = species == tiger_name,
    is_prey  = species %in% prey_species
  )

################################################################################
# 3. INDEPENDENCE FILTER -------------------------------------------------------
################################################################################

# Independent events: ≥20 min apart for same species & station
dat_indep <- dat %>%
  arrange(station, species, datetime) %>%
  group_by(station, species) %>%
  mutate(
    dt_prev = as.numeric(difftime(datetime,
                                  lag(datetime),
                                  units = "mins")),
    independent = if_else(is.na(dt_prev) | dt_prev >= 20, TRUE, FALSE)
  ) %>%
  ungroup() %>%
  filter(independent)

################################################################################
# 4. TIGER → PREY SEQUENCES (LAG ANALYSIS) ------------------------------------
################################################################################

max_lag_hours <- 48
max_lag_mins  <- max_lag_hours * 60

dat_seq <- dat_indep %>%
  arrange(station, datetime) %>%
  group_by(station) %>%
  mutate(
    species_next    = lead(species),
    datetime_next   = lead(datetime),
    dt_mins_to_next = as.numeric(
      difftime(datetime_next, datetime, units = "mins")
    )
  ) %>%
  ungroup()

tiger_to_prey <- dat_seq %>%
  filter(
    species == tiger_name,
    species_next %in% prey_species,
    dt_mins_to_next > 0,
    dt_mins_to_next <= max_lag_mins
  )

# Save raw sequence data
write.csv(tiger_to_prey,
          file.path(output_dir, "tiger_prey_sequences_raw.csv"),
          row.names = FALSE)

################################################################################
# 5. RISK WINDOWS --------------------------------------------------------------
################################################################################

risk_breaks <- c(0, 3 * 60, 6 * 60, 12 * 60, 24 * 60, Inf)  # in minutes
risk_labels <- c("0–3h", "3–6h", "6–12h", "12–24h", ">24h")

tiger_to_prey <- tiger_to_prey %>%
  mutate(
    risk_window = cut(dt_mins_to_next,
                      breaks = risk_breaks,
                      labels = risk_labels,
                      include.lowest = TRUE)
  )

risk_summary <- tiger_to_prey %>%
  group_by(species_next, risk_window) %>%
  summarise(
    n_seq = n(),
    .groups = "drop"
  ) %>%
  group_by(species_next) %>%
  mutate(
    total_seq = sum(n_seq),
    prop      = n_seq / total_seq
  ) %>%
  ungroup() %>%
  arrange(species_next, risk_window)

write.csv(risk_summary,
          file.path(output_dir, "tiger_prey_risk_windows.csv"),
          row.names = FALSE)

# Plot risk window profiles
p_risk <- ggplot(risk_summary,
                 aes(x = risk_window, y = prop, fill = species_next)) +
  geom_col(position = "dodge") +
  labs(x = "Time after tiger detection (same station)",
       y = "Proportion of tiger→prey sequences",
       fill = "Prey species",
       title = "Risk-window patterns for tiger–prey sequences") +
  theme_bw(base_size = 12) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

ggsave(file.path(output_dir, "risk_windows.png"),
       p_risk, width = 9, height = 6, dpi = 300)

################################################################################
# 6. TIME-TO-RETURN METRICS ----------------------------------------------------
################################################################################

lag_summary_species <- tiger_to_prey %>%
  group_by(species_next) %>%
  summarise(
    n_seq         = n(),
    median_lag    = median(dt_mins_to_next),
    p10_lag       = quantile(dt_mins_to_next, 0.1),
    p90_lag       = quantile(dt_mins_to_next, 0.9),
    mean_lag      = mean(dt_mins_to_next),
    .groups = "drop"
  ) %>%
  arrange(median_lag)

write.csv(lag_summary_species,
          file.path(output_dir, "tiger_prey_time_to_return_species.csv"),
          row.names = FALSE)

# Station-level if enough sequences per station
min_seq_station <- 3

lag_summary_station <- tiger_to_prey %>%
  group_by(station, species_next) %>%
  summarise(
    n_seq      = n(),
    median_lag = median(dt_mins_to_next),
    .groups    = "drop"
  ) %>%
  filter(n_seq >= min_seq_station)

write.csv(lag_summary_station,
          file.path(output_dir, "tiger_prey_time_to_return_station.csv"),
          row.names = FALSE)

################################################################################
# 7. TEMPORAL ACTIVITY OVERLAP (TIGER vs PREY) --------------------------------
################################################################################

# Time-to-radians helper
time_to_rad <- function(dt) {
  sec <- hour(dt) * 3600 + minute(dt) * 60 + second(dt)
  (sec / 86400) * 2 * pi
}

dat_indep <- dat_indep %>%
  mutate(
    time_rad = time_to_rad(datetime)
  )

dat_tiger <- dat_indep %>% filter(species == tiger_name)
dat_prey  <- dat_indep %>% filter(species %in% prey_species)

# Run overlap for each prey separately
overlap_results <- map_dfr(prey_species, function(pr) {
  prey_df <- dat_prey %>% filter(species == pr)
  if (nrow(dat_tiger) < 20 | nrow(prey_df) < 20) {
    return(tibble(
      predator = tiger_name,
      prey     = pr,
      n_tiger  = nrow(dat_tiger),
      n_prey   = nrow(prey_df),
      estimator = NA_character_,
      overlap   = NA_real_,
      ci_lower  = NA_real_,
      ci_upper  = NA_real_
    ))
  }
  x <- dat_tiger$time_rad
  y <- prey_df$time_rad
  est_type <- ifelse(length(x) > 75 & length(y) > 75, "Dhat4", "Dhat1")
  ov <- overlapEst(x, y, type = est_type)
  ci <- bootstrap(x, y, nb = 999, type = est_type)
  tibble(
    predator  = tiger_name,
    prey      = pr,
    n_tiger   = length(x),
    n_prey    = length(y),
    estimator = est_type,
    overlap   = ov,
    ci_lower  = quantile(ci, 0.025),
    ci_upper  = quantile(ci, 0.975)
  )
})

write.csv(overlap_results,
          file.path(output_dir, "tiger_prey_overlap_results.csv"),
          row.names = FALSE)

################################################################################
# 8. PREY VULNERABILITY INDEX --------------------------------------------------
################################################################################

# Merge temporal overlap and lag
vuln_df <- overlap_results %>%
  rename(species_next = prey) %>%
  left_join(
    lag_summary_species %>% select(species_next, median_lag),
    by = "species_next"
  ) %>%
  left_join(
    risk_summary %>%
      filter(risk_window %in% c("0–3h", "3–6h")) %>%
      group_by(species_next) %>%
      summarise(
        prop_short = sum(prop),
        .groups = "drop"
      ),
    by = "species_next"
  ) %>%
  filter(!is.na(overlap), !is.na(median_lag), !is.na(prop_short))

# Standardize components
vuln_df <- vuln_df %>%
  mutate(
    overlap_z    = (overlap - min(overlap)) /
                   (max(overlap) - min(overlap) + 1e-9),
    inv_lag      = 1 / (median_lag + 1e-9),
    inv_lag_z    = (inv_lag - min(inv_lag)) /
                   (max(inv_lag) - min(inv_lag) + 1e-9),
    prop_short_z = (prop_short - min(prop_short)) /
                   (max(prop_short) - min(prop_short) + 1e-9)
  )

# Simple equal-weight index
vuln_df <- vuln_df %>%
  mutate(
    vulnerability_index = (overlap_z + inv_lag_z + prop_short_z) / 3
  ) %>%
  arrange(desc(vulnerability_index))

write.csv(vuln_df,
          file.path(output_dir, "tiger_prey_vulnerability_index.csv"),
          row.names = FALSE)

################################################################################
# END OF SCRIPT 1
################################################################################
