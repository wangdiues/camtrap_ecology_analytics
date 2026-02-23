# ==============================================================================
# PHASE 8: OPERATIONAL ANALYTICS
# ==============================================================================
# Purpose: incorporate additional project analytics for operational use.
# Outputs: results/operational/*.csv and .graphml
# ==============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(lubridate)
  library(tidyr)
})

# Reassert dplyr verbs — MASS::select (loaded by earlier stages) masks dplyr::select
select    <- dplyr::select
filter    <- dplyr::filter
mutate    <- dplyr::mutate
arrange   <- dplyr::arrange
summarise <- dplyr::summarise
group_by  <- dplyr::group_by
ungroup   <- dplyr::ungroup
left_join <- dplyr::left_join

output_dir <- file.path(cfg$paths$results_dir, "operational")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

input_candidates <- c(
  cfg$paths$cleaned_data_file,
  file.path("data", "raw", "station_metadata", "camera_trap_data_cleaned.csv"),
  "camera_trap_data_cleaned.csv"
)
input_path <- input_candidates[file.exists(input_candidates)][1]
if (is.na(input_path) || !nzchar(input_path)) {
  stop("No input CSV found for operational analytics.", call. = FALSE)
}

dat <- read_csv(input_path, show_col_types = FALSE)
req <- c("station", "Species", "DateTimeOriginal", "latitude", "longitude")
missing_req <- setdiff(req, names(dat))
if (length(missing_req) > 0) {
  stop(sprintf("Missing required columns: %s", paste(missing_req, collapse = ", ")), call. = FALSE)
}

dat <- dat %>%
  mutate(
    dt = suppressWarnings(ymd_hms(DateTimeOriginal, quiet = TRUE, tz = "UTC")),
    date_clean = as.Date(dt)
  )

# ------------------------------------------------------------------------------
# 1) Data quality and readiness checks
# ------------------------------------------------------------------------------
n_rows <- nrow(dat)
n_stations <- n_distinct(dat$station)
n_species <- n_distinct(dat$Species)

species_counts <- dat %>% count(Species, sort = TRUE)
n_species_ge_20 <- sum(species_counts$n >= 20)
n_species_ge_100 <- sum(species_counts$n >= 100)

coord_invalid <- dat %>%
  filter(is.na(latitude) | is.na(longitude) | latitude <= 0 | longitude <= 0) %>%
  nrow()

quality <- tibble(
  check_name = c(
    "min_rows_1000",
    "min_sites_20",
    "optimal_sites_50",
    "species_ge20_for_rare_models",
    "species_ge100_for_common_models",
    "datetime_parseable",
    "coordinates_valid"
  ),
  pass = c(
    n_rows >= 1000,
    n_stations >= 20,
    n_stations >= 50,
    n_species_ge_20 >= 10,
    n_species_ge_100 >= 5,
    sum(is.na(dat$dt)) == 0,
    coord_invalid == 0
  ),
  value = c(
    n_rows,
    n_stations,
    n_stations,
    n_species_ge_20,
    n_species_ge_100,
    sum(is.na(dat$dt)),
    coord_invalid
  )
)
write_csv(quality, file.path(output_dir, "data_quality_gates.csv"))

# ------------------------------------------------------------------------------
# 2) Species coverage classes
# ------------------------------------------------------------------------------
species_classes <- species_counts %>%
  mutate(
    class = case_when(
      n >= 500 ~ "very_common",
      n >= 100 ~ "common",
      n >= 50 ~ "moderate",
      n >= 20 ~ "rare_usable",
      TRUE ~ "too_sparse"
    )
  )
write_csv(species_classes, file.path(output_dir, "species_coverage_classes.csv"))

# ------------------------------------------------------------------------------
# 3) Co-occurrence matrix and network metrics
# ------------------------------------------------------------------------------
presence <- dat %>%
  distinct(station, Species) %>%
  mutate(present = 1L) %>%
  pivot_wider(names_from = Species, values_from = present, values_fill = 0L)

sp_cols <- setdiff(names(presence), "station")
m <- as.matrix(presence[, sp_cols, drop = FALSE])

jaccard_similarity <- function(a, b) {
  inter <- sum(a == 1 & b == 1)
  union <- sum(a == 1 | b == 1)
  if (union == 0) return(NA_real_)
  inter / union
}

n_sp <- ncol(m)
edges <- list()
edge_idx <- 1
for (i in seq_len(n_sp - 1)) {
  for (j in (i + 1):n_sp) {
    js <- jaccard_similarity(m[, i], m[, j])
    if (!is.na(js)) {
      edges[[edge_idx]] <- tibble(
        species1 = colnames(m)[i],
        species2 = colnames(m)[j],
        jaccard = js
      )
      edge_idx <- edge_idx + 1
    }
  }
}
edge_df <- bind_rows(edges)
write_csv(edge_df, file.path(output_dir, "species_cooccurrence_jaccard.csv"))

if (requireNamespace("igraph", quietly = TRUE)) {
  thr <- quantile(edge_df$jaccard, probs = 0.9, na.rm = TRUE)
  net_edges <- edge_df %>% filter(jaccard >= thr, jaccard > 0)
  g <- igraph::graph_from_data_frame(net_edges, directed = FALSE)
  node_metrics <- tibble(
    species = igraph::V(g)$name,
    degree = igraph::degree(g),
    betweenness = igraph::betweenness(g),
    closeness = igraph::closeness(g),
    eigenvector = igraph::eigen_centrality(g)$vector
  ) %>% arrange(desc(degree))
  write_csv(node_metrics, file.path(output_dir, "species_network_metrics.csv"))
  igraph::write_graph(g, file.path(output_dir, "species_interaction_network.graphml"), format = "graphml")
} else {
  writeLines("igraph not installed; network metrics skipped.", con = file.path(output_dir, "network_note.txt"))
}

# ------------------------------------------------------------------------------
# 4) Uncertainty rollup from existing outputs (if available)
# ------------------------------------------------------------------------------
uncertainty_files <- c(
  file.path(cfg$paths$results_dir, "extended", "human_gradient_models.csv"),
  file.path(cfg$paths$results_dir, "bayesian", "beta_binomial_occupancy_posteriors.csv"),
  file.path(cfg$paths$results_dir, "bayesian", "gamma_poisson_event_rates.csv")
)

uncertainty_rows <- list()
u <- 1
for (f in uncertainty_files) {
  if (file.exists(f)) {
    x <- read_csv(f, show_col_types = FALSE)
    uncertainty_rows[[u]] <- tibble(
      source_file = f,
      n_rows = nrow(x),
      n_cols = ncol(x),
      has_interval = any(grepl("ci_|std.error|se|sd", names(x)))
    )
    u <- u + 1
  }
}
if (length(uncertainty_rows) > 0) {
  write_csv(bind_rows(uncertainty_rows), file.path(output_dir, "uncertainty_inventory.csv"))
}

# ------------------------------------------------------------------------------
# 5) Monitoring alert table
# ------------------------------------------------------------------------------
priority_species <- c("Tiger", "Elephant", "Common leopard", "Human")
threshold_days <- c(Tiger = 30, Elephant = 14, `Common leopard` = 45, Human = 10)
threshold_stations <- c(Tiger = 3, Elephant = 5, `Common leopard` = 3, Human = 8)

max_date <- max(dat$date_clean, na.rm = TRUE)

monitor <- lapply(priority_species, function(sp) {
  d <- dat %>% filter(Species == sp)
  if (nrow(d) == 0) {
    return(tibble(
      Species = sp,
      last_detection = as.Date(NA),
      days_since_last = NA_real_,
      active_stations = 0L,
      threshold_days = threshold_days[[sp]],
      threshold_stations = threshold_stations[[sp]],
      status = "ALERT_NO_DATA"
    ))
  }
  last_det <- max(d$date_clean, na.rm = TRUE)
  days_since <- as.numeric(max_date - last_det)
  active_st <- n_distinct(d$station)
  alert <- days_since > threshold_days[[sp]] || active_st < threshold_stations[[sp]]
  tibble(
    Species = sp,
    last_detection = last_det,
    days_since_last = days_since,
    active_stations = active_st,
    threshold_days = threshold_days[[sp]],
    threshold_stations = threshold_stations[[sp]],
    status = if_else(alert, "ALERT", "OK")
  )
})

monitor_df <- bind_rows(monitor)
write_csv(monitor_df, file.path(output_dir, "monitoring_alert_status.csv"))

message("Phase 8 operational analytics completed.")
