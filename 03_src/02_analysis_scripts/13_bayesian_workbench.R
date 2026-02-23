# ==============================================================================
# PHASE 7: BAYESIAN WORKBENCH
# ==============================================================================
# Purpose: practical Bayesian outputs from camera-trap detections.
# Outputs: results/bayesian/*.csv and results/bayesian/*.txt
# ==============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(lubridate)
})

output_dir <- file.path(cfg$paths$results_dir, "bayesian")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

input_candidates <- c(
  cfg$paths$cleaned_data_file,
  file.path("data", "raw", "station_metadata", "camera_trap_data_cleaned.csv"),
  "camera_trap_data_cleaned.csv"
)
input_path <- input_candidates[file.exists(input_candidates)][1]
if (is.na(input_path) || !nzchar(input_path)) {
  stop("No input CSV found for Bayesian workbench.", call. = FALSE)
}

message(sprintf("Using input: %s", input_path))
dat <- read_csv(input_path, show_col_types = FALSE)

req <- c("station", "Species", "DateTimeOriginal")
missing_req <- setdiff(req, names(dat))
if (length(missing_req) > 0) {
  stop(sprintf("Missing required columns: %s", paste(missing_req, collapse = ", ")), call. = FALSE)
}

dat <- dat %>%
  mutate(
    dt = suppressWarnings(ymd_hms(DateTimeOriginal, quiet = TRUE, tz = "UTC")),
    month_id = floor_date(as.Date(dt), "month")
  )

all_stations <- sort(unique(dat$station))
n_stations <- length(all_stations)

beta_binom_summary <- function(successes, trials, a = 1, b = 1) {
  post_a <- a + successes
  post_b <- b + (trials - successes)
  tibble(
    prior_a = a,
    prior_b = b,
    trials = trials,
    successes = successes,
    post_a = post_a,
    post_b = post_b,
    post_mean = post_a / (post_a + post_b),
    ci_2_5 = qbeta(0.025, post_a, post_b),
    ci_50 = qbeta(0.50, post_a, post_b),
    ci_97_5 = qbeta(0.975, post_a, post_b)
  )
}

# ------------------------------------------------------------------------------
# 1) Beta-Binomial occupancy posteriors (monthly station occupancy)
# ------------------------------------------------------------------------------
target_species <- c("Tiger", "Human", "Barking Deer", "Sambar Deer", "Gaur", "Wild Pig")

occ_month <- dat %>%
  filter(Species %in% target_species) %>%
  distinct(station, Species, month_id) %>%
  mutate(present = 1L)

month_grid <- expand.grid(
  station = all_stations,
  Species = target_species,
  month_id = seq(
    floor_date(min(as.Date(dat$dt), na.rm = TRUE), "month"),
    floor_date(max(as.Date(dat$dt), na.rm = TRUE), "month"),
    by = "month"
  ),
  stringsAsFactors = FALSE
)

occ_full <- month_grid %>%
  left_join(occ_month, by = c("station", "Species", "month_id")) %>%
  mutate(present = if_else(is.na(present), 0L, present))

occ_summary <- occ_full %>%
  group_by(Species) %>%
  summarise(
    trials    = n(),
    successes = sum(present),
    .groups   = "drop"
  )

posterior_occ <- bind_rows(lapply(seq_len(nrow(occ_summary)), function(i) {
  bind_cols(
    tibble(Species = occ_summary$Species[i]),
    beta_binom_summary(occ_summary$successes[i], occ_summary$trials[i])
  )
}))

write_csv(posterior_occ, file.path(output_dir, "beta_binomial_occupancy_posteriors.csv"))

# ------------------------------------------------------------------------------
# 2) Gamma-Poisson rate posteriors (independent events per station-day)
# ------------------------------------------------------------------------------
events <- dat %>%
  arrange(station, Species, dt) %>%
  group_by(station, Species) %>%
  mutate(delta_mins = as.numeric(difftime(dt, lag(dt), units = "mins"))) %>%
  ungroup() %>%
  mutate(independent_20m = is.na(delta_mins) | delta_mins >= 20) %>%
  filter(independent_20m)

counts <- events %>%
  filter(Species %in% target_species) %>%
  group_by(Species, station) %>%
  summarise(
    n_events = n(),
    first_day = min(as.Date(dt), na.rm = TRUE),
    last_day = max(as.Date(dt), na.rm = TRUE),
    effort_days = as.numeric(last_day - first_day) + 1,
    .groups = "drop"
  ) %>%
  mutate(effort_days = if_else(is.na(effort_days) | effort_days <= 0, 1, effort_days))

gamma_poisson <- counts %>%
  group_by(Species) %>%
  summarise(
    y = sum(n_events),
    exposure = sum(effort_days),
    .groups = "drop"
  ) %>%
  mutate(
    prior_shape = 1,
    prior_rate = 1,
    post_shape = prior_shape + y,
    post_rate = prior_rate + exposure,
    post_mean_rate = post_shape / post_rate,
    ci_2_5 = qgamma(0.025, shape = post_shape, rate = post_rate),
    ci_50 = qgamma(0.50, shape = post_shape, rate = post_rate),
    ci_97_5 = qgamma(0.975, shape = post_shape, rate = post_rate)
  )

write_csv(gamma_poisson, file.path(output_dir, "gamma_poisson_event_rates.csv"))

# ------------------------------------------------------------------------------
# 3) Prior sensitivity (weak vs moderate vs informative)
# ------------------------------------------------------------------------------
sens_input <- posterior_occ %>% select(Species, trials, successes)

sensitivity <- bind_rows(lapply(seq_len(nrow(sens_input)), function(i) {
  sp <- sens_input$Species[i]
  s  <- sens_input$successes[i]
  n  <- sens_input$trials[i]
  bind_rows(
    beta_binom_summary(s, n, 1, 1) %>% mutate(prior_name = "uniform_beta_1_1"),
    beta_binom_summary(s, n, 2, 2) %>% mutate(prior_name = "moderate_beta_2_2"),
    beta_binom_summary(s, n, 5, 2) %>% mutate(prior_name = "informative_beta_5_2")
  ) %>% mutate(Species = sp)
})) %>%
  select(Species, prior_name, post_mean, ci_2_5, ci_50, ci_97_5)

write_csv(sensitivity, file.path(output_dir, "prior_sensitivity_occupancy.csv"))

# ------------------------------------------------------------------------------
# 4) Optional JAGS demonstration
# ------------------------------------------------------------------------------
if (requireNamespace("rjags", quietly = TRUE) && requireNamespace("coda", quietly = TRUE)) {
  jags_summary <- "rjags detected. You can extend this stage with custom JAGS models."
  writeLines(jags_summary, con = file.path(output_dir, "jags_status.txt"))
} else {
  writeLines(
    "rjags/coda not installed. Conjugate Bayesian outputs were generated without MCMC.",
    con = file.path(output_dir, "jags_status.txt")
  )
}

# ------------------------------------------------------------------------------
# 5) Capability matrix mapped to your course modules
# ------------------------------------------------------------------------------
capability <- tibble(
  module = c(
    "Module 1 Bayesian foundations",
    "Module 2 MCMC + rjags intro",
    "Module 3 Bayesian linear models",
    "Module 4 Bayesian GLMs",
    "Module 5 Hierarchical observation-process",
    "Module 6 Spatio-temporal Bayes",
    "Module 7 Model checking and selection",
    "Module 8 Tool integration",
    "Module 9 Synthesis and communication"
  ),
  current_status = c(
    "implemented",
    ifelse(file.exists(file.path(output_dir, "jags_status.txt")), "partially_implemented", "not_implemented"),
    "planned",
    "partially_implemented",
    "planned",
    "planned",
    "partially_implemented",
    "partially_implemented",
    "planned"
  ),
  notes = c(
    "Beta-Binomial and Gamma-Poisson posteriors included.",
    "Optional dependency check added for rjags/coda.",
    "Can be added via brms/rstanarm templates.",
    "Event-rate posteriors and occupancy posteriors produced.",
    "Needs full occupancy/N-mixture Bayesian implementation.",
    "Needs spatial random effects and time process models.",
    "Prior sensitivity matrix implemented.",
    "Integrated into targets stage and artifact registry.",
    "Use outputs for reporting and capstone narratives."
  )
)

write_csv(capability, file.path(output_dir, "bayesian_capability_matrix.csv"))

message("Phase 7 Bayesian workbench completed.")
