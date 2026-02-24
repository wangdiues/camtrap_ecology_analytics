setwd('F:/camtrap_ecology_analytics')
suppressPackageStartupMessages({
  library(readr); library(dplyr); library(lubridate)
})

# ── Biological priors for provisional ID assignment ──────────────────────────
# Tiger:   home range ~100-300 km² in Bhutan → sigma ~5-10 km
#          expected ~8-12 individuals across 51 stations
# Leopard: home range ~20-60 km² → sigma ~2-5 km
#          expected ~15-25 individuals across 68 stations
# We use k-means on station UTM coords; k = expected individual count

template <- read_csv('02_data/02_interim/individual_id_annotation_template.csv',
                     show_col_types = FALSE)

station_effort <- read_csv('02_data/02_interim/camera_trap_data_canonical.csv',
                           show_col_types = FALSE) %>%
  distinct(station, latitude, longitude) %>%
  filter(!is.na(latitude), !is.na(longitude))

# Convert coords to UTM metres for clustering
lon_lat_to_utm <- function(lon, lat) {
  # Simple flat-earth approximation for clustering only
  # 1 deg lat ≈ 111000 m; 1 deg lon ≈ 111000 * cos(lat_mean)
  lat_mean <- mean(lat, na.rm = TRUE)
  x <- lon * 111000 * cos(lat_mean * pi / 180)
  y <- lat * 111000
  data.frame(x = x, y = y)
}

config <- list(
  tiger          = list(n_ind = 10, prefix = "TIGER"),
  common_leopard = list(n_ind = 18, prefix = "LEO")
)

out_rows <- list()

for (sp in names(config)) {
  cfg_sp <- config[[sp]]

  sp_tmpl <- template %>%
    filter(species == sp, !is.na(station))

  sp_stns <- sp_tmpl %>%
    distinct(station) %>%
    left_join(station_effort, by = "station") %>%
    filter(!is.na(latitude))

  n_stns <- nrow(sp_stns)
  k      <- min(cfg_sp$n_ind, n_stns)  # can't have more individuals than stations

  cat(sprintf("%-18s: %d stations, assigning %d provisional individuals\n",
              sp, n_stns, k))

  # k-means clustering on UTM coords
  utm <- lon_lat_to_utm(sp_stns$longitude, sp_stns$latitude)
  set.seed(42)
  km  <- kmeans(utm, centers = k, nstart = 25, iter.max = 100)

  sp_stns$cluster <- km$cluster
  sp_stns$individual_id <- sprintf("%s_%03d", cfg_sp$prefix, km$cluster)

  # Join back to template rows (drop original NA individual_id first)
  sp_out <- sp_tmpl %>%
    select(-individual_id) %>%
    left_join(sp_stns %>% select(station, individual_id), by = "station") %>%
    mutate(
      flank_visible = "BOTH",       # provisional
      image_quality = "GOOD",       # provisional
      notes         = "PROVISIONAL - replace with real photo-ID annotation"
    )

  out_rows[[sp]] <- sp_out
  cat(sprintf("  → %d burst groups → %d images labelled\n",
              n_distinct(sp_out$burst_group), nrow(sp_out)))
}

result <- bind_rows(out_rows)

# Preserve original template rows (other species, if any)
# Cast logical NAs to character to avoid bind_rows type conflict
other <- template %>%
  filter(!species %in% names(config)) %>%
  mutate(across(where(is.logical), as.character))
final <- bind_rows(result, other) %>%
  arrange(species, station, date, time)

write_csv(final, '02_data/02_interim/individual_id_annotation_template.csv',
          na = "")

cat(sprintf("\nProvisional annotation written: %d rows\n", nrow(final)))
cat(sprintf("Tiger individuals   : %d\n", n_distinct(result$individual_id[result$species=="tiger"])))
cat(sprintf("Leopard individuals : %d\n", n_distinct(result$individual_id[result$species=="common_leopard"])))
cat("\nNOTE: These are provisional spatial-cluster IDs for pipeline testing.\n")
cat("Replace individual_id column with real photo-ID annotations before\n")
cat("publishing results.\n")
