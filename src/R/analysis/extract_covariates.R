suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
})

ct_load_project_config <- function(path = "config/config.yml") {
  if (!requireNamespace("yaml", quietly = TRUE)) {
    stop("Package 'yaml' is required. Install with install.packages('yaml').", call. = FALSE)
  }
  if (!file.exists(path)) {
    stop(sprintf("Config file not found: %s", path), call. = FALSE)
  }
  yaml::read_yaml(path)
}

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
  candidates <- c(
    cfg$paths$cleaned_data_file,
    "camera_trap_data_cleaned.csv"
  )
  existing <- candidates[file.exists(candidates)]
  if (length(existing) == 0) {
    stop(
      sprintf(
        "No cleaned input found. Checked: %s",
        paste(candidates, collapse = ", ")
      ),
      call. = FALSE
    )
  }
  existing[[1]]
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

ct_extract_min_distance_m <- function(points_sf, vector_path, out_name) {
  if (!file.exists(vector_path)) {
    return(tibble::tibble(station = character(0), !!out_name := numeric(0)))
  }
  vec <- sf::st_read(vector_path, quiet = TRUE)
  pts <- sf::st_transform(points_sf, sf::st_crs(vec))
  d <- sf::st_distance(pts, vec)
  min_d <- apply(as.matrix(d), 1, min, na.rm = TRUE)
  tibble::tibble(
    station = points_sf$station,
    !!out_name := as.numeric(min_d)
  )
}

ct_extract_polygon_class <- function(points_sf, polygon_path, out_name = "lulc_class") {
  if (!file.exists(polygon_path)) {
    return(tibble::tibble(station = character(0), !!out_name := character(0)))
  }
  poly <- sf::st_read(polygon_path, quiet = TRUE)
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

ct_extract_cadastral_flag <- function(points_sf, cadastral_path, out_name = "in_cadastral") {
  if (!file.exists(cadastral_path)) {
    return(tibble::tibble(station = character(0), !!out_name := logical(0)))
  }
  cad <- sf::st_read(cadastral_path, quiet = TRUE)
  pts <- sf::st_transform(points_sf, sf::st_crs(cad))
  inside <- lengths(sf::st_intersects(pts, cad)) > 0
  tibble::tibble(station = points_sf$station, !!out_name := inside)
}

run_covariate_extraction_module <- function(cfg = NULL) {
  if (is.null(cfg)) {
    cfg <- ct_load_project_config("config/config.yml")
  }
  ct_require_spatial_packages()

  cleaned_path <- ct_get_cleaned_input(cfg)
  pts_obj <- ct_station_points(cleaned_path)
  points_sf <- pts_obj$sf
  station_base <- pts_obj$data %>% select(station, latitude, longitude)

  ext_root <- file.path(cfg$paths$data_dir, "external")
  out_dir <- file.path(cfg$paths$interim_dir, "covariates")
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

  # Bioclim long-term climatology covariates.
  bio1 <- ct_extract_raster(points_sf, file.path(ext_root, "bio_clim_historical_Bhutan1986_2015", "Historical_1986-2015_bio1.tif"), "bio1_ann_temp")
  bio12 <- ct_extract_raster(points_sf, file.path(ext_root, "bio_clim_historical_Bhutan1986_2015", "Historical_1986-2015_bio12.tif"), "bio12_ann_precip")
  bio4 <- ct_extract_raster(points_sf, file.path(ext_root, "bio_clim_historical_Bhutan1986_2015", "Historical_1986-2015_bio4.tif"), "bio4_temp_seasonality")
  bio15 <- ct_extract_raster(points_sf, file.path(ext_root, "bio_clim_historical_Bhutan1986_2015", "Historical_1986-2015_bio15.tif"), "bio15_precip_seasonality")
  dem <- ct_extract_raster(points_sf, file.path(ext_root, "dem", "DEM_Bhutan_12.5NG.tif"), "elevation_m")

  dist_water <- ct_extract_min_distance_m(points_sf, file.path(ext_root, "water_sources", "watershed_water_source.shp"), "dist_water_source_m")
  dist_river <- ct_extract_min_distance_m(points_sf, file.path(ext_root, "rivers_streams", "Major_Rivers.shp"), "dist_major_river_m")
  dist_stream <- ct_extract_min_distance_m(points_sf, file.path(ext_root, "rivers_streams", "Stream_above3.shp"), "dist_stream_m")
  dist_road <- ct_extract_min_distance_m(points_sf, file.path(ext_root, "road_network_bhutan", "Road Network of Bhutan.shp"), "dist_road_m")
  dist_building <- ct_extract_min_distance_m(points_sf, file.path(ext_root, "NCRP_building_footprints", "NCRP Building Footprints.shp"), "dist_building_m")

  lulc <- ct_extract_polygon_class(points_sf, file.path(ext_root, "Land Use Land Cover 2020", "Land Use Land Cover 2020.shp"), "lulc_class")
  cadastral <- ct_extract_cadastral_flag(points_sf, file.path(ext_root, "cadastral_2022", "cadastral_2022", "2022_07_01_cadastral_fixed.shp"), "in_cadastral")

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
