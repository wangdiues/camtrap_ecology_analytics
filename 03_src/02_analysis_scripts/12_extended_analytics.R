# ==============================================================================
# PHASE 6: EXTENDED ANALYTICS
# ==============================================================================
# Purpose: Add advanced analyses on top of the existing camera-trap pipeline.
# Outputs: results/extended/*.csv and results/extended/*.txt
# ==============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(broom)
  library(readr)
  library(lubridate)
  library(tidyr)
})

# Reassert dplyr verbs — MASS::select (loaded by stage_phase5) masks dplyr::select
select    <- dplyr::select
filter    <- dplyr::filter
mutate    <- dplyr::mutate
arrange   <- dplyr::arrange
summarise <- dplyr::summarise
group_by  <- dplyr::group_by
ungroup   <- dplyr::ungroup
left_join <- dplyr::left_join

output_dir <- file.path(cfg$paths$results_dir, "extended")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

input_candidates <- c(
  cfg$paths$cleaned_data_file,
  file.path("data", "raw", "station_metadata", "camera_trap_data_cleaned.csv"),
  "camera_trap_data_cleaned.csv"
)

input_path <- input_candidates[file.exists(input_candidates)][1]
if (is.na(input_path) || !nzchar(input_path)) {
  stop("No input file found. Expected camera_trap_data_cleaned.csv in known locations.", call. = FALSE)
}

message(sprintf("Using input: %s", input_path))
dat <- read_csv(input_path, show_col_types = FALSE)

required_cols <- c("station", "Species", "DateTimeOriginal", "Date", "Time", "latitude", "longitude", "setup_date", "retrieval_date")
missing_required <- setdiff(required_cols, names(dat))
if (length(missing_required) > 0) {
  stop(sprintf("Missing required columns: %s", paste(missing_required, collapse = ", ")), call. = FALSE)
}

to_date_flexible <- function(x) {
  x_chr <- as.character(x)
  suppressWarnings({
    as_num <- as.numeric(x_chr)
  })

  out <- rep(as.Date(NA), length(x_chr))
  is_excel <- !is.na(as_num) & as_num > 1000 & as_num < 100000
  out[is_excel] <- as.Date(as_num[is_excel], origin = "1899-12-30")

  non_excel <- !is_excel
  if (any(non_excel)) {
    parsed <- suppressWarnings(ymd(x_chr[non_excel], quiet = TRUE))
    out[non_excel] <- as.Date(parsed)
  }
  out
}

to_posix <- function(x) {
  parsed <- suppressWarnings(ymd_hms(x, quiet = TRUE, tz = "UTC"))
  if (all(is.na(parsed))) {
    parsed <- suppressWarnings(as.POSIXct(x, tz = "UTC"))
  }
  parsed
}

jaccard_dissimilarity <- function(a, b) {
  inter <- sum(a & b)
  union <- sum(a | b)
  if (union == 0) return(NA_real_)
  1 - inter / union
}

zscore <- function(x) {
  if (all(is.na(x))) return(rep(NA_real_, length(x)))
  s <- sd(x, na.rm = TRUE)
  if (is.na(s) || s == 0) return(rep(0, length(x)))
  (x - mean(x, na.rm = TRUE)) / s
}

# ------------------------------------------------------------------------------
# 1) Data integrity and effort fixing
# ------------------------------------------------------------------------------
dat <- dat %>%
  mutate(
    dt = to_posix(DateTimeOriginal),
    date_clean = as.Date(Date),
    setup_date_fixed = to_date_flexible(setup_date),
    retrieval_date_fixed = to_date_flexible(retrieval_date),
    setup_after_retrieval = setup_date_fixed > retrieval_date_fixed
  ) %>%
  mutate(
    setup_final = if_else(setup_after_retrieval, retrieval_date_fixed, setup_date_fixed),
    retrieval_final = if_else(setup_after_retrieval, setup_date_fixed, retrieval_date_fixed)
  )

integrity_summary <- tibble(
  metric = c(
    "n_rows",
    "n_stations",
    "n_species",
    "n_missing_datetime",
    "n_setup_after_retrieval",
    "date_min",
    "date_max"
  ),
  value = c(
    as.character(nrow(dat)),
    as.character(n_distinct(dat$station)),
    as.character(n_distinct(dat$Species)),
    as.character(sum(is.na(dat$dt))),
    as.character(sum(dat$setup_after_retrieval, na.rm = TRUE)),
    as.character(min(dat$date_clean, na.rm = TRUE)),
    as.character(max(dat$date_clean, na.rm = TRUE))
  )
)

write_csv(integrity_summary, file.path(output_dir, "data_integrity_summary.csv"))

# ------------------------------------------------------------------------------
# 2) Station summaries and human-pressure gradients
# ------------------------------------------------------------------------------
events <- dat %>%
  arrange(station, Species, dt) %>%
  group_by(station, Species) %>%
  mutate(
    delta_mins_recalc = as.numeric(difftime(dt, lag(dt), units = "mins")),
    independent_20m = is.na(delta_mins_recalc) | delta_mins_recalc >= 20
  ) %>%
  ungroup() %>%
  filter(independent_20m)

human_labels <- c("Human", "Person", "People", "Vehicle", "Livestock", "Cattle")
tiger_label <- "Tiger"

station_summary <- events %>%
  mutate(
    is_human = Species %in% human_labels,
    is_tiger = Species == tiger_label
  ) %>%
  group_by(station) %>%
  summarise(
    lat = first(latitude),
    lon = first(longitude),
    first_day = min(as.Date(dt), na.rm = TRUE),
    last_day = max(as.Date(dt), na.rm = TRUE),
    trap_days = as.numeric(last_day - first_day) + 1,
    detections = n(),
    species_richness = n_distinct(Species),
    human_events = sum(is_human, na.rm = TRUE),
    tiger_events = sum(is_tiger, na.rm = TRUE),
    prey_events = sum(Species %in% c("Barking Deer", "Sambar Deer", "Wild Pig", "Gaur"), na.rm = TRUE),
    .groups = "drop"
  ) %>%
  mutate(
    trap_days = if_else(is.na(trap_days) | trap_days <= 0, 1, trap_days),
    human_rate_100d = 100 * human_events / trap_days,
    tiger_rate_100d = 100 * tiger_events / trap_days,
    prey_rate_100d = 100 * prey_events / trap_days
  )

write_csv(station_summary, file.path(output_dir, "station_summary_extended.csv"))

tiger_model <- glm(
  tiger_events ~ human_rate_100d + offset(log(trap_days)),
  data = station_summary,
  family = quasipoisson()
)

prey_model <- glm(
  prey_events ~ human_rate_100d + offset(log(trap_days)),
  data = station_summary,
  family = quasipoisson()
)

gradient_models <- bind_rows(
  broom::tidy(tiger_model) %>% mutate(model = "tiger_events_vs_human_rate"),
  broom::tidy(prey_model) %>% mutate(model = "prey_events_vs_human_rate")
) %>%
  select(model, term, estimate, std.error, statistic, p.value)

write_csv(gradient_models, file.path(output_dir, "human_gradient_models.csv"))

# ------------------------------------------------------------------------------
# 3) Detection-corrected richness (Chao1 by station)
# ------------------------------------------------------------------------------
station_chao1 <- events %>%
  count(station, Species, name = "abund") %>%
  group_by(station) %>%
  summarise(
    s_obs = n(),
    f1 = sum(abund == 1),
    f2 = sum(abund == 2),
    chao1 = if_else(f2 > 0, s_obs + (f1 * f1) / (2 * f2), s_obs + f1 * (f1 - 1) / 2),
    .groups = "drop"
  ) %>%
  left_join(station_summary %>% select(station, trap_days), by = "station")

write_csv(station_chao1, file.path(output_dir, "station_richness_chao1.csv"))

# ------------------------------------------------------------------------------
# 4) Temporal turnover (month-to-month Jaccard dissimilarity)
# ------------------------------------------------------------------------------
monthly_presence <- events %>%
  mutate(month_id = floor_date(as.Date(dt), "month")) %>%
  distinct(station, month_id, Species) %>%
  mutate(present = 1L) %>%
  tidyr::pivot_wider(names_from = Species, values_from = present, values_fill = 0L)

species_cols <- setdiff(names(monthly_presence), c("station", "month_id"))

turnover <- monthly_presence %>%
  arrange(station, month_id) %>%
  group_by(station) %>%
  group_modify(function(df, key) {
    if (nrow(df) < 2) {
      return(tibble(
        month_from = as.Date(character()),
        month_to = as.Date(character()),
        jaccard_dissimilarity = numeric()
      ))
    }
    out <- vector("list", nrow(df) - 1)
    for (i in seq_len(nrow(df) - 1)) {
      a <- as.logical(df[i, species_cols, drop = TRUE])
      b <- as.logical(df[i + 1, species_cols, drop = TRUE])
      out[[i]] <- tibble(
        month_from = as.Date(df$month_id[i]),
        month_to = as.Date(df$month_id[i + 1]),
        jaccard_dissimilarity = jaccard_dissimilarity(a, b)
      )
    }
    bind_rows(out)
  }) %>%
  ungroup()

write_csv(turnover, file.path(output_dir, "temporal_turnover_jaccard.csv"))

turnover_station <- turnover %>%
  group_by(station) %>%
  summarise(
    mean_turnover = mean(jaccard_dissimilarity, na.rm = TRUE),
    .groups = "drop"
  )

write_csv(turnover_station, file.path(output_dir, "station_turnover_summary.csv"))

# ------------------------------------------------------------------------------
# 5) Dynamic occupancy proxy (station-month transitions)
# ------------------------------------------------------------------------------
top_species_dyn <- events %>%
  count(Species, sort = TRUE) %>%
  filter(n >= 100) %>%
  pull(Species)

occ_month <- events %>%
  filter(Species %in% top_species_dyn) %>%
  mutate(month_id = floor_date(as.Date(dt), "month")) %>%
  distinct(station, Species, month_id) %>%
  mutate(present = 1L)

all_grid <- expand_grid(
  station = sort(unique(events$station)),
  Species = top_species_dyn,
  month_id = seq(
    floor_date(min(as.Date(events$dt), na.rm = TRUE), "month"),
    floor_date(max(as.Date(events$dt), na.rm = TRUE), "month"),
    by = "month"
  )
)

occ_full <- all_grid %>%
  left_join(occ_month, by = c("station", "Species", "month_id")) %>%
  mutate(present = if_else(is.na(present), 0L, present)) %>%
  arrange(Species, station, month_id)

dyn_summary <- occ_full %>%
  group_by(Species, station) %>%
  mutate(next_present = lead(present)) %>%
  filter(!is.na(next_present)) %>%
  summarise(
    n_0 = sum(present == 0),
    n_1 = sum(present == 1),
    n_01 = sum(present == 0 & next_present == 1),
    n_10 = sum(present == 1 & next_present == 0),
    .groups = "drop"
  ) %>%
  group_by(Species) %>%
  summarise(
    colonization = sum(n_01) / pmax(sum(n_0), 1),
    extinction = sum(n_10) / pmax(sum(n_1), 1),
    occupancy_stability = 1 - extinction,
    .groups = "drop"
  )

write_csv(dyn_summary, file.path(output_dir, "dynamic_occupancy_proxy.csv"))

# ------------------------------------------------------------------------------
# 6) Multi-species stacked response (binomial)
# ------------------------------------------------------------------------------
stack_species <- events %>%
  count(Species, sort = TRUE) %>%
  filter(n >= 50) %>%
  pull(Species)

species_station_presence <- events %>%
  filter(Species %in% stack_species) %>%
  distinct(station, Species) %>%
  mutate(presence = 1L)

stacked <- expand_grid(
  station = unique(events$station),
  Species = stack_species
) %>%
  left_join(species_station_presence, by = c("station", "Species")) %>%
  mutate(presence = if_else(is.na(presence), 0L, presence)) %>%
  left_join(station_summary %>% select(station, human_rate_100d), by = "station")

stacked_model <- glm(
  presence ~ Species + human_rate_100d,
  data = stacked,
  family = binomial()
)

write_csv(
  broom::tidy(stacked_model) %>% select(term, estimate, std.error, statistic, p.value),
  file.path(output_dir, "stacked_multispecies_response.csv")
)

# ------------------------------------------------------------------------------
# 7) Optional trait-linked response
# ------------------------------------------------------------------------------
trait_candidates <- c(
  file.path("data", "raw", "station_metadata", "species_traits.csv"),
  file.path("data", "raw", "species_traits.csv"),
  file.path("data", "interim", "species_traits.csv")
)
trait_path <- trait_candidates[file.exists(trait_candidates)][1]

occ_by_species <- species_station_presence %>%
  count(Species, name = "stations_occupied") %>%
  mutate(occupancy_fraction = stations_occupied / n_distinct(events$station))

if (!is.na(trait_path) && nzchar(trait_path)) {
  traits <- read_csv(trait_path, show_col_types = FALSE)
  trait_join <- occ_by_species %>% inner_join(traits, by = "Species")

  numeric_traits <- names(trait_join)[vapply(trait_join, is.numeric, logical(1))]
  numeric_traits <- setdiff(numeric_traits, c("stations_occupied", "occupancy_fraction"))

  if (length(numeric_traits) > 0 && nrow(trait_join) > 10) {
    f <- as.formula(sprintf("occupancy_fraction ~ %s", paste(numeric_traits, collapse = " + ")))
    trait_model <- lm(f, data = trait_join)
    write_csv(
      broom::tidy(trait_model) %>% select(term, estimate, std.error, statistic, p.value),
      file.path(output_dir, "trait_linked_response.csv")
    )
  } else {
    writeLines(
      "Trait file found, but not enough numeric trait columns/rows for modeling.",
      con = file.path(output_dir, "trait_linked_response_note.txt")
    )
  }
} else {
  writeLines(
    "Trait-linked modeling skipped: no species_traits.csv found in expected locations.",
    con = file.path(output_dir, "trait_linked_response_note.txt")
  )
}

# ------------------------------------------------------------------------------
# 8) Conservation priority ranking
# ------------------------------------------------------------------------------
priority <- station_summary %>%
  left_join(station_chao1 %>% select(station, chao1), by = "station") %>%
  left_join(turnover_station, by = "station") %>%
  mutate(
    score_richness = zscore(species_richness),
    score_chao1 = zscore(chao1),
    score_tiger = zscore(tiger_rate_100d),
    score_human_inverse = -zscore(human_rate_100d),
    score_stability = -zscore(mean_turnover),
    priority_score = rowMeans(
      cbind(score_richness, score_chao1, score_tiger, score_human_inverse, score_stability),
      na.rm = TRUE
    )
  ) %>%
  arrange(desc(priority_score)) %>%
  mutate(priority_rank = row_number())

write_csv(priority, file.path(output_dir, "conservation_priority_sites.csv"))

# ------------------------------------------------------------------------------
# 9) Analysis readiness matrix
# ------------------------------------------------------------------------------
n_species_ge_50 <- events %>% count(Species) %>% filter(n >= 50) %>% nrow()
n_species_ge_100 <- events %>% count(Species) %>% filter(n >= 100) %>% nrow()

readiness <- tibble(
  analysis = c(
    "Species richness and diversity",
    "Detection-corrected richness (Chao1)",
    "Tiger-human disturbance gradient",
    "Temporal turnover (Jaccard)",
    "Dynamic occupancy proxy",
    "Stacked multi-species response",
    "Trait-linked community response",
    "Conservation priority ranking"
  ),
  ready = c(
    TRUE,
    TRUE,
    n_distinct(events$station) >= 30,
    TRUE,
    n_species_ge_100 >= 5,
    n_species_ge_50 >= 10,
    file.exists(file.path(output_dir, "trait_linked_response.csv")),
    TRUE
  ),
  notes = c(
    "Sufficient stations and species counts.",
    "Independent-event abundance available.",
    "Human and tiger detections available with trap-day proxy.",
    "Monthly records span 2022.",
    "Species with >=100 detections used for stable transitions.",
    "Species with >=50 detections included.",
    "Requires external species_traits.csv with numeric trait columns.",
    "Composite index based on richness, tiger use, human pressure, stability."
  )
)

write_csv(readiness, file.path(output_dir, "analysis_readiness_matrix.csv"))

message("Phase 6 extended analytics completed.")
