suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
})

# Note: load_project_config() is provided by pipeline_runtime.R
# This file assumes it has been sourced (as done by run_covariates.R).

ct_require_spatial_packages <- function() {
  pkgs <- c("sf", "terra")
  missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing) > 0) {
    stop(
      sprintf(
        "Missing required spatial packages: %s. Install them first.",
        paste(missing, collapse = ", ")
      ),
      call. = FALSE
    )
  }
}

ct_get_cleaned_input <- function(cfg) {
  p <- cfg$paths$cleaned_data_file
  if (!file.exists(p)) {
    stop(sprintf("Cleaned data not found: %s", p), call. = FALSE)
  }
  p
}

ct_station_points <- function(cleaned_path) {
  ct_require_spatial_packages()

  dat <- readr::read_csv(cleaned_path, show_col_types = FALSE) %>%
    distinct(station, latitude, longitude) %>%
    mutate(
      latitude = as.numeric(latitude),
      longitude = as.numeric(longitude)
    ) %>%
    filter(!is.na(latitude), !is.na(longitude)) %>%
    distinct(station, .keep_all = TRUE)

  pts <- sf::st_as_sf(dat, coords = c("longitude", "latitude"), crs = 4326, remove = FALSE)
  list(data = dat, sf = pts)
}

ct_extract_raster <- function(points_sf, raster_path, out_name) {
  if (!file.exists(raster_path)) {
    return(tibble::tibble(station = character(0), !!out_name := numeric(0)))
  }
  r <- terra::rast(raster_path)
  pts_r <- sf::st_transform(points_sf, terra::crs(r))
  vals <- terra::extract(r, terra::vect(pts_r))
  tibble::tibble(
    station = points_sf$station,
    !!out_name := as.numeric(vals[[2]])
  )
}

ct_extract_min_distance_m <- function(points_sf, gpkg_path, layer, out_name) {
  if (!file.exists(gpkg_path)) {
    return(tibble::tibble(station = character(0), !!out_name := numeric(0)))
  }
  vec <- sf::st_zm(sf::st_read(gpkg_path, layer = layer, quiet = TRUE))
  pts <- sf::st_transform(points_sf, sf::st_crs(vec))
  d <- sf::st_distance(pts, vec)
  min_d <- apply(as.matrix(d), 1, min, na.rm = TRUE)
  tibble::tibble(
    station = points_sf$station,
    !!out_name := as.numeric(min_d)
  )
}

ct_extract_polygon_class <- function(points_sf, gpkg_path, layer, out_name = "lulc_class") {
  if (!file.exists(gpkg_path)) {
    return(tibble::tibble(station = character(0), !!out_name := character(0)))
  }
  poly <- sf::st_zm(sf::st_read(gpkg_path, layer = layer, quiet = TRUE))
  pts <- sf::st_transform(points_sf, sf::st_crs(poly))

  attrs <- names(poly)[names(poly) != attr(poly, "sf_column")]
  if (length(attrs) == 0) {
    return(tibble::tibble(station = points_sf$station, !!out_name := NA_character_))
  }
  attr_col <- attrs[[1]]

  joined <- suppressWarnings(sf::st_join(pts, poly[, attr_col, drop = FALSE], join = sf::st_intersects, left = TRUE))

  missing_idx <- which(is.na(joined[[attr_col]]))
  if (length(missing_idx) > 0) {
    nearest_idx <- sf::st_nearest_feature(pts[missing_idx, ], poly)
    joined[[attr_col]][missing_idx] <- poly[[attr_col]][nearest_idx]
  }

  tibble::tibble(
    station = points_sf$station,
    !!out_name := as.character(joined[[attr_col]])
  )
}

ct_extract_cadastral_flag <- function(points_sf, gpkg_path, layer, out_name = "in_cadastral") {
  if (!file.exists(gpkg_path)) {
    return(tibble::tibble(station = character(0), !!out_name := logical(0)))
  }
  cad <- sf::st_zm(sf::st_read(gpkg_path, layer = layer, quiet = TRUE))
  pts <- sf::st_transform(points_sf, sf::st_crs(cad))
  inside <- lengths(sf::st_intersects(pts, cad)) > 0
  tibble::tibble(station = points_sf$station, !!out_name := inside)
}

run_covariate_extraction_module <- function(cfg = NULL) {
  if (is.null(cfg)) {
    cfg <- load_project_config("01_config/config.yml")
  }
  ct_require_spatial_packages()

  cleaned_path <- ct_get_cleaned_input(cfg)
  pts_obj <- ct_station_points(cleaned_path)
  points_sf <- pts_obj$sf
  station_base <- pts_obj$data %>% select(station, latitude, longitude)

  ext_root <- file.path(cfg$paths$data_dir, "01_external")
  out_dir <- file.path(cfg$paths$interim_dir, "covariates")
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

  # All vector layers are read from the consolidated GeoPackage (built by
  # 05_tools/00_permanent/07_migrate_to_geopackage.R).
  gpkg <- file.path(ext_root, "spatial_data.gpkg")

  # Bioclim long-term climatology covariates.
  bio1 <- ct_extract_raster(points_sf, file.path(ext_root, "bioclim_1986_2015", "bio1.tif"), "bio1_ann_temp")
  bio12 <- ct_extract_raster(points_sf, file.path(ext_root, "bioclim_1986_2015", "bio12.tif"), "bio12_ann_precip")
  bio4 <- ct_extract_raster(points_sf, file.path(ext_root, "bioclim_1986_2015", "bio4.tif"), "bio4_temp_seasonality")
  bio15 <- ct_extract_raster(points_sf, file.path(ext_root, "bioclim_1986_2015", "bio15.tif"), "bio15_precip_seasonality")
  dem <- ct_extract_raster(points_sf, file.path(ext_root, "dem", "dem_bhutan.tif"), "elevation_m")

  dist_water    <- ct_extract_min_distance_m(points_sf, gpkg, "water_sources",       "dist_water_source_m")
  dist_river    <- ct_extract_min_distance_m(points_sf, gpkg, "major_rivers",        "dist_major_river_m")
  dist_stream   <- ct_extract_min_distance_m(points_sf, gpkg, "streams",             "dist_stream_m")
  dist_road     <- ct_extract_min_distance_m(points_sf, gpkg, "road_network",        "dist_road_m")
  dist_building <- ct_extract_min_distance_m(points_sf, gpkg, "building_footprints", "dist_building_m")

  lulc      <- ct_extract_polygon_class(  points_sf, gpkg, "lulc_2020",       "lulc_class")
  cadastral <- ct_extract_cadastral_flag(points_sf, gpkg, "cadastral_2022",   "in_cadastral")

  covs <- station_base %>%
    left_join(bio1, by = "station") %>%
    left_join(bio12, by = "station") %>%
    left_join(bio4, by = "station") %>%
    left_join(bio15, by = "station") %>%
    left_join(dem, by = "station") %>%
    left_join(dist_water, by = "station") %>%
    left_join(dist_river, by = "station") %>%
    left_join(dist_stream, by = "station") %>%
    left_join(dist_road, by = "station") %>%
    left_join(dist_building, by = "station") %>%
    left_join(lulc, by = "station") %>%
    left_join(cadastral, by = "station") %>%
    mutate(
      covariates_note = "bio* are historical climatology (1986-2015), not event-time weather."
    )

  out_station <- file.path(out_dir, "station_covariates_extracted.csv")
  readr::write_csv(covs, out_station)

  cleaned <- readr::read_csv(cleaned_path, show_col_types = FALSE)
  out_event <- file.path(out_dir, "camera_trap_with_covariates.csv")
  readr::write_csv(cleaned %>% left_join(covs, by = "station"), out_event)

  coverage <- tibble::tibble(
    covariate = setdiff(names(covs), c("station", "latitude", "longitude", "covariates_note")),
    non_missing = vapply(covs[setdiff(names(covs), c("station", "latitude", "longitude", "covariates_note"))], function(x) sum(!is.na(x)), integer(1)),
    total_stations = nrow(covs)
  )
  out_cov <- file.path(out_dir, "covariate_coverage_summary.csv")
  readr::write_csv(coverage, out_cov)

  list(
    station_covariates = out_station,
    event_covariates = out_event,
    coverage_summary = out_cov,
    n_stations = nrow(covs),
    cleaned_input = cleaned_path
  )
}
