# ================================================================================
# PHASE 5: SPATIAL ANALYSIS & SPECIES DISTRIBUTION MODELING
# ================================================================================
# Purpose: Advanced spatial analysis, distribution modeling, and corridor identification
# Analysis: Spatial autocorrelation, spatial occupancy, SDMs, and connectivity
# ================================================================================

# Load required packages
# Helper: load if available, otherwise skip with a message
.try_lib <- function(pkg) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    message(sprintf("[skip] Package '%s' unavailable — dependent analyses will be skipped.", pkg))
    return(invisible(FALSE))
  }
  suppressMessages(library(pkg, character.only = TRUE))
  invisible(TRUE)
}

library(sp)              # Spatial data handling
library(sf)              # Simple features for spatial data
library(raster)          # Raster data handling
library(terra)           # Modern raster package
library(spdep)           # Spatial dependence analysis
.gstat_avail   <- .try_lib("gstat")         # Geostatistics
library(spOccupancy)     # Spatial occupancy models
.sdm_avail     <- .try_lib("sdm")           # Species distribution modeling
.biomod2_avail <- .try_lib("biomod2")       # Ensemble SDM
.dismo_avail   <- .try_lib("dismo")         # Species distribution modeling
.rjava_avail   <- .try_lib("rJava")         # For MaxEnt — requires Java JDK
library(randomForest)    # Random Forest models
library(gbm)             # Boosted regression trees
library(mgcv)            # GAMs with spatial smooths
.inla_avail    <- .try_lib("INLA")          # Requires special R-INLA installation
library(igraph)          # Network analysis
library(gdistance)       # Landscape connectivity
library(dplyr)
library(ggplot2)
library(readr)
library(viridis)
library(corrplot)
library(gridExtra)
library(patchwork)
library(RColorBrewer)
.maptools_avail <- .try_lib("maptools")     # Deprecated — skip if unavailable
.rgeos_avail    <- .try_lib("rgeos")        # Deprecated — skip if unavailable

# Set up parallel processing
library(parallel)
library(foreach)
library(doParallel)
n_cores <- max(1, detectCores() - 1)
registerDoParallel(cores = n_cores)

# ── Reassert dplyr verbs after terra/sdm/raster may have masked them ──────────
select  <- dplyr::select
filter  <- dplyr::filter
mutate  <- dplyr::mutate
arrange <- dplyr::arrange
summarise <- dplyr::summarise
group_by  <- dplyr::group_by
ungroup   <- dplyr::ungroup
left_join <- dplyr::left_join

# ── Output directories ─────────────────────────────────────────────────────────
fig_dir <- file.path(cfg$paths$results_dir, "spatial_analysis", "figures")
tbl_dir <- file.path(cfg$paths$results_dir, "spatial_analysis", "tables")
mod_dir <- file.path(cfg$paths$results_dir, "spatial_analysis", "models")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(mod_dir, recursive = TRUE, showWarnings = FALSE)

# ── Publication-quality theme ──────────────────────────────────────────────────
theme_set(
  theme_bw(base_size = 12) +
    theme(
      plot.title       = element_text(size = 14, face = "bold"),
      plot.subtitle    = element_text(size = 11, color = "grey40"),
      axis.title       = element_text(size = 12, face = "bold"),
      axis.text        = element_text(size = 10, color = "black"),
      legend.title     = element_text(size = 11, face = "bold"),
      legend.text      = element_text(size = 10),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(color = "grey85", linewidth = 0.4),
      strip.background = element_rect(fill = "grey95", color = "grey70"),
      strip.text       = element_text(size = 10, face = "bold"),
      plot.margin      = ggplot2::margin(8, 8, 8, 8)
    )
)

cat("=== PHASE 5: SPATIAL ANALYSIS & SPECIES DISTRIBUTION MODELING ===\n")
cat("Using", n_cores, "cores for parallel processing\n")

# ================================================================================
# 1. LOAD DATA AND SPATIAL SETUP
# ================================================================================

# Load previous results and data
data <- read_csv(cfg$paths$cleaned_data_file)
selected_species <- read_csv(file.path(cfg$paths$results_dir, "community_models", "tables", "selected_community_species.csv"))$Species

# Create spatial points from camera trap locations
create_spatial_data <- function() {
  
  # Site coordinates and data
  site_data <- data %>%
    group_by(station) %>%
    summarise(
      longitude = first(longitude),
      latitude = first(latitude),
      total_detections = n(),
      species_richness = n_distinct(Species),
      elevation_proxy = first(latitude) * 100,  # Elevation proxy
      .groups = 'drop'
    ) %>%
    filter(!is.na(longitude), !is.na(latitude))
  
  # Create spatial points (WGS84)
  coordinates(site_data) <- c("longitude", "latitude")
  proj4string(site_data) <- CRS("+proj=longlat +datum=WGS84")
  
  # Convert to UTM for distance calculations (approximate UTM zone for Bhutan)
  utm_crs <- CRS("+proj=utm +zone=46 +datum=WGS84 +units=m")
  site_data_utm <- spTransform(site_data, utm_crs)
  
  return(list(
    sites_lonlat = site_data,
    sites_utm = site_data_utm,
    utm_crs = utm_crs,
    lonlat_crs = CRS("+proj=longlat +datum=WGS84")
  ))
}

spatial_data <- create_spatial_data()

cat("Spatial data created:", length(spatial_data$sites_lonlat), "sites\n")

# ================================================================================
# STEP 9.1: SPATIAL AUTOCORRELATION TESTING
# ================================================================================

cat("\n=== STEP 9.1: SPATIAL AUTOCORRELATION TESTING ===\n")

# Function to test spatial autocorrelation for each species
test_spatial_autocorrelation <- function(species_name) {
  
  cat("Testing spatial autocorrelation for", species_name, "...\n")
  
  # Get species presence/absence data
  species_presence <- data %>%
    filter(Species == species_name) %>%
    distinct(station) %>%
    pull(station)
  
  # Create presence/absence vector
  site_coords <- spatial_data$sites_lonlat@data
  site_coords$station <- rownames(spatial_data$sites_lonlat@data)
  
  # Match with station names from coordinates
  station_names <- sapply(1:length(spatial_data$sites_lonlat), function(i) {
    coords <- spatial_data$sites_lonlat@coords[i, ]
    matching_station <- data %>%
      filter(abs(longitude - coords[1]) < 0.001, abs(latitude - coords[2]) < 0.001) %>%
      slice(1) %>%
      pull(station)
    return(ifelse(length(matching_station) > 0, matching_station, paste0("site_", i)))
  })
  
  presence_vector <- as.numeric(station_names %in% species_presence)
  
  # Create spatial weights matrix
  # Use distance-based neighbors (within 50 km)
  coords_utm <- spatial_data$sites_utm@coords
  distances <- as.matrix(dist(coords_utm))
  
  # Create neighbor list (sites within 50 km)
  neighbors <- dnearneigh(coords_utm, d1 = 0, d2 = 50000)  # 50 km
  
  # Convert to spatial weights
  if(any(card(neighbors) > 0)) {
    spatial_weights <- nb2listw(neighbors, style = "W", zero.policy = TRUE)
    
    # Moran's I test
    moran_test <- tryCatch({
      moran.test(presence_vector, spatial_weights, zero.policy = TRUE)
    }, error = function(e) NULL)
    
    # Geary's C test
    geary_test <- tryCatch({
      geary.test(presence_vector, spatial_weights, zero.policy = TRUE)
    }, error = function(e) NULL)
    
    # Join count test for binary data
    joincount_test <- tryCatch({
      joincount.test(as.factor(presence_vector), spatial_weights, zero.policy = TRUE)
    }, error = function(e) NULL)
    
    return(list(
      species = species_name,
      n_sites = length(presence_vector),
      n_presences = sum(presence_vector),
      naive_occupancy = mean(presence_vector),
      moran_i = ifelse(!is.null(moran_test), moran_test$estimate[1], NA),
      moran_p = ifelse(!is.null(moran_test), moran_test$p.value, NA),
      geary_c = ifelse(!is.null(geary_test), geary_test$estimate[1], NA),
      geary_p = ifelse(!is.null(geary_test), geary_test$p.value, NA),
      spatial_pattern = ifelse(!is.null(moran_test), 
                              ifelse(moran_test$p.value < 0.05, 
                                    ifelse(moran_test$estimate[1] > 0, "Clustered", "Dispersed"), 
                                    "Random"), "Unknown")
    ))
  } else {
    return(list(
      species = species_name,
      n_sites = length(presence_vector),
      n_presences = sum(presence_vector),
      naive_occupancy = mean(presence_vector),
      moran_i = NA,
      moran_p = NA,
      geary_c = NA,
      geary_p = NA,
      spatial_pattern = "Insufficient neighbors"
    ))
  }
}

# Test spatial autocorrelation for all selected species
autocorr_results <- lapply(selected_species, test_spatial_autocorrelation)
names(autocorr_results) <- selected_species

# Create summary table
autocorr_summary <- data.frame(
  Species = sapply(autocorr_results, function(x) x$species),
  N_Sites = sapply(autocorr_results, function(x) x$n_sites),
  N_Presences = sapply(autocorr_results, function(x) x$n_presences),
  Naive_Occupancy = round(sapply(autocorr_results, function(x) x$naive_occupancy), 3),
  Moran_I = round(sapply(autocorr_results, function(x) x$moran_i), 4),
  Moran_p_value = round(sapply(autocorr_results, function(x) x$moran_p), 4),
  Geary_C = round(sapply(autocorr_results, function(x) x$geary_c), 4),
  Geary_p_value = round(sapply(autocorr_results, function(x) x$geary_p), 4),
  Spatial_Pattern = sapply(autocorr_results, function(x) x$spatial_pattern),
  stringsAsFactors = FALSE
)

cat("SPATIAL AUTOCORRELATION RESULTS:\n")
print(autocorr_summary)

# Export results
write_csv(autocorr_summary, file.path(tbl_dir, "spatial_autocorrelation_results.csv"))

# ================================================================================
# STEP 9.2: SPATIAL OCCUPANCY MODELS WITH RANDOM EFFECTS
# ================================================================================

cat("\n=== STEP 9.2: SPATIAL OCCUPANCY MODELS ===\n")

# Prepare data for spatial occupancy modeling
prepare_spatial_occupancy_data <- function(species_name) {
  
  cat("Preparing spatial occupancy data for", species_name, "...\n")
  
  # Get species detection data
  species_data <- data %>%
    filter(Species == species_name)
  
  # Create weekly detection history
  min_date <- min(data$Date)
  max_date <- max(data$Date)
  date_breaks <- seq(min_date, max_date, by = 7)
  n_occasions <- length(date_breaks) - 1
  
  # All stations
  all_stations <- rownames(spatial_data$sites_lonlat@data)
  station_names <- sapply(1:length(spatial_data$sites_lonlat), function(i) {
    coords <- spatial_data$sites_lonlat@coords[i, ]
    matching_station <- data %>%
      filter(abs(longitude - coords[1]) < 0.001, abs(latitude - coords[2]) < 0.001) %>%
      slice(1) %>%
      pull(station)
    return(ifelse(length(matching_station) > 0, matching_station, paste0("site_", i)))
  })
  
  n_sites <- length(station_names)
  
  # Initialize detection history
  det_history <- matrix(0, nrow = n_sites, ncol = n_occasions)
  
  # Fill detection history
  for(i in 1:n_occasions) {
    period_start <- date_breaks[i]
    period_end <- date_breaks[i + 1] - 1
    
    detections_in_period <- species_data %>%
      filter(Date >= period_start & Date <= period_end) %>%
      distinct(station) %>%
      pull(station)
    
    if(length(detections_in_period) > 0) {
      site_indices <- match(detections_in_period, station_names)
      site_indices <- site_indices[!is.na(site_indices)]
      if(length(site_indices) > 0) {
        det_history[site_indices, i] <- 1
      }
    }
  }
  
  # Site covariates: coords removed from @data by coordinates(), so re-attach
  site_covs <- cbind(
    spatial_data$sites_lonlat@data,
    as.data.frame(spatial_data$sites_lonlat@coords)
  ) %>%
    mutate(
      lat_std  = scale(latitude)[,1],
      lon_std  = scale(longitude)[,1],
      elev_std = scale(elevation_proxy)[,1],
      rich_std = scale(species_richness)[,1]
    )
  
  # Spatial coordinates (UTM)
  coords <- spatial_data$sites_utm@coords
  
  return(list(
    y = det_history,
    occ_covs = site_covs,
    coords = coords,
    species = species_name
  ))
}

# Fit spatial occupancy model for a species
fit_spatial_occupancy_model <- function(species_name) {
  
  cat("Fitting spatial occupancy model for", species_name, "...\n")
  
  # Prepare data
  sp_data <- prepare_spatial_occupancy_data(species_name)
  
  tryCatch({
    # Prepare data for spOccupancy
    occ_data <- list(
      y = sp_data$y,
      occ.covs = sp_data$occ_covs %>% select(lat_std, lon_std, elev_std, rich_std),
      coords = sp_data$coords
    )
    
    # Prior specifications
    priors <- list(
      beta.normal = list(mean = 0, var = 2.72),
      alpha.normal = list(mean = 0, var = 2.72),
      sigma.sq.ig = list(a = 2, b = 1),
      phi.unif = list(a = 3/max(dist(sp_data$coords)), b = 3/min(dist(sp_data$coords)[dist(sp_data$coords) > 0]))
    )
    
    # Initial values
    inits <- list(
      beta = 0,
      alpha = 0,
      sigma.sq = 1,
      phi = 3/mean(dist(sp_data$coords)),
      z = apply(sp_data$y, 1, max, na.rm = TRUE)
    )
    
    # Fit spatial occupancy model
    spatial_occ_model <- spPGOcc(
      occ.formula = ~ lat_std + elev_std + rich_std,
      det.formula = ~ 1,
      data = occ_data,
      priors = priors,
      inits = inits,
      n.batch = 200,
      batch.length = 25,
      accept.rate = 0.43,
      cov.model = "exponential",
      n.omp.threads = 1,
      verbose = FALSE,
      n.report = 50,
      n.burn = 2500,
      n.thin = 2,
      n.chains = 2
    )
    
    cat("✓ Spatial occupancy model fitted for", species_name, "\n")
    return(spatial_occ_model)
    
  }, error = function(e) {
    cat("❌ Spatial occupancy model failed for", species_name, ":", e$message, "\n")
    return(NULL)
  })
}

# Fit spatial occupancy models for top species (computationally intensive)
top_spatial_species <- head(selected_species, 4)  # Focus on top 4 for efficiency

spatial_occ_models <- list()
for(species in top_spatial_species) {
  model <- fit_spatial_occupancy_model(species)
  if(!is.null(model)) {
    spatial_occ_models[[species]] <- model
    # Save individual model
    saveRDS(model, file.path(mod_dir, paste0("spatial_occupancy_", gsub(" ", "_", species), ".rds")))
  }
}

cat("Spatial occupancy models fitted for", length(spatial_occ_models), "species\n")

# ================================================================================
# STEP 9.3: SPECIES DISTRIBUTION MODELING WITH ENVIRONMENTAL LAYERS
# ================================================================================

cat("\n=== STEP 9.3: SPECIES DISTRIBUTION MODELING ===\n")

# Create environmental layers for SDM
create_environmental_layers <- function() {
  
  cat("Creating environmental raster layers...\n")
  
  # Get extent from camera trap locations
  coords_lonlat <- spatial_data$sites_lonlat@coords
  extent_buffer <- 0.1  # Degrees buffer around sites
  
  xmin <- min(coords_lonlat[, 1]) - extent_buffer
  xmax <- max(coords_lonlat[, 1]) + extent_buffer
  ymin <- min(coords_lonlat[, 2]) - extent_buffer
  ymax <- max(coords_lonlat[, 2]) + extent_buffer
  
  # Create raster template
  resolution <- 0.01  # ~1 km resolution
  ncols <- round((xmax - xmin) / resolution)
  nrows <- round((ymax - ymin) / resolution)
  
  # Environmental variables (proxies - in practice would use real environmental data)
  
  # 1. Elevation (proxy from latitude)
  elevation_raster <- raster(xmn = xmin, xmx = xmax, ymn = ymin, ymx = ymax, 
                            ncols = ncols, nrows = nrows)
  elevation_values <- matrix(
    rep(seq(ymin, ymax, length.out = nrows), ncols) * 100,  # Elevation proxy
    nrow = nrows, ncol = ncols
  )
  values(elevation_raster) <- as.vector(elevation_values)
  names(elevation_raster) <- "elevation"
  
  # 2. Temperature (proxy from elevation and latitude)
  temperature_raster <- elevation_raster
  temp_values <- 25 - (values(elevation_raster) - min(values(elevation_raster), na.rm = TRUE)) / 100
  values(temperature_raster) <- temp_values
  names(temperature_raster) <- "temperature"
  
  # 3. Distance to water (proxy - random with spatial autocorrelation)
  set.seed(123)
  water_distance_raster <- elevation_raster
  water_values <- abs(rnorm(ncell(water_distance_raster), mean = 5, sd = 2))
  values(water_distance_raster) <- water_values
  water_distance_raster <- focal(water_distance_raster, w = matrix(1, 3, 3), fun = mean, na.rm = TRUE)
  names(water_distance_raster) <- "water_distance"
  
  # 4. Forest cover (proxy from elevation and distance to water)
  forest_cover_raster <- elevation_raster
  forest_values <- pmax(0, pmin(100, 
                               80 - (values(elevation_raster) - 2000) / 50 - values(water_distance_raster) * 5))
  values(forest_cover_raster) <- forest_values
  names(forest_cover_raster) <- "forest_cover"
  
  # 5. Human disturbance (proxy - higher near lower elevations)
  disturbance_raster <- elevation_raster
  disturb_values <- pmax(0, 50 - (values(elevation_raster) - min(values(elevation_raster), na.rm = TRUE)) / 100)
  values(disturbance_raster) <- disturb_values
  names(disturbance_raster) <- "human_disturbance"
  
  # Stack all layers
  env_stack <- stack(elevation_raster, temperature_raster, water_distance_raster, 
                    forest_cover_raster, disturbance_raster)
  
  return(env_stack)
}

# Create environmental layers
env_layers <- create_environmental_layers()

cat("Environmental layers created:", nlayers(env_layers), "variables\n")
cat("Raster resolution:", res(env_layers)[1], "degrees\n")
cat("Extent: Lon", extent(env_layers)[1], "to", extent(env_layers)[2], 
    "Lat", extent(env_layers)[3], "to", extent(env_layers)[4], "\n")

# Plot environmental layers
png(file.path(fig_dir, "environmental_layers.png"), width = 16, height = 12, units = "in", res = 300)
plot(env_layers, nc = 3, nr = 2)
dev.off()

# Fit species distribution models
fit_species_distribution_model <- function(species_name) {
  
  cat("Fitting SDM for", species_name, "...\n")
  
  # Get species presence points
  species_data <- data %>%
    filter(Species == species_name) %>%
    distinct(station, longitude, latitude)
  
  if(nrow(species_data) < 10) {
    cat("Insufficient data for", species_name, "\n")
    return(NULL)
  }
  
  # Create presence points
  presence_points <- species_data[, c("longitude", "latitude")]
  coordinates(presence_points) <- c("longitude", "latitude")
  proj4string(presence_points) <- CRS("+proj=longlat +datum=WGS84")
  
  # Generate background points (pseudo-absences)
  n_background <- min(1000, nrow(species_data) * 5)
  background_points <- randomPoints(env_layers, n = n_background)
  
  tryCatch({
    # Prepare data for biomod2
    species_occ <- rep(1, nrow(species_data))
    species_coords <- coordinates(presence_points)
    
    # Combine presence and background
    all_coords <- rbind(species_coords, background_points)
    all_occ <- c(species_occ, rep(0, nrow(background_points)))
    
    # Extract environmental values
    env_values <- extract(env_layers, all_coords)
    
    # Remove rows with NA values
    complete_rows <- complete.cases(env_values)
    final_coords <- all_coords[complete_rows, ]
    final_occ <- all_occ[complete_rows]
    final_env <- env_values[complete_rows, ]
    
    if(sum(final_occ) < 5) {
      cat("Insufficient valid presence points for", species_name, "\n")
      return(NULL)
    }
    
    # Fit ensemble of models using biomod2
    
    # Prepare biomod data
    species_data_biomod <- BIOMOD_FormatingData(
      resp.var = final_occ,
      expl.var = final_env,
      resp.xy = final_coords,
      resp.name = gsub(" ", "_", species_name),
      PA.nb.rep = 3,
      PA.nb.absences = sum(final_occ == 0),
      PA.strategy = "random"
    )
    
    # Model options
    model_options <- BIOMOD_ModelingOptions(
      GLM = list(type = 'quadratic', interaction.level = 0),
      GBM = list(n.trees = 1000, interaction.depth = 3, shrinkage = 0.001),
      RF = list(ntree = 500, mtry = 2),
      MAXENT.Phillips = list(maximumiterations = 200, visible = FALSE)
    )
    
    # Fit models
    species_models <- BIOMOD_Modeling(
      species_data_biomod,
      models = c('GLM', 'GBM', 'RF'),  # Remove MAXENT if not available
      models.options = model_options,
      NbRunEval = 3,
      DataSplit = 80,
      VarImport = 3,
      models.eval.meth = c('TSS', 'ROC'),
      SaveObj = FALSE,
      rescal.all.models = TRUE
    )
    
    # Create ensemble model
    ensemble_models <- BIOMOD_EnsembleModeling(
      modeling.output = species_models,
      chosen.models = 'all',
      em.by = 'all',
      eval.metric = c('TSS'),
      eval.metric.quality.threshold = c(0.4),
      prob.mean = TRUE,
      prob.cv = FALSE,
      committee.averaging = TRUE,
      prob.mean.weight = TRUE,
      VarImport = 0
    )
    
    # Project to study area
    species_projection <- BIOMOD_Projection(
      modeling.output = species_models,
      new.env = env_layers,
      proj.name = paste0(gsub(" ", "_", species_name), "_current"),
      selected.models = 'all',
      binary.meth = 'TSS',
      compress = FALSE,
      build.clamping.mask = FALSE
    )
    
    # Ensemble projection
    ensemble_projection <- BIOMOD_EnsembleForecasting(
      EM.output = ensemble_models,
      projection.output = species_projection,
      selected.models = 'all',
      proj.name = paste0(gsub(" ", "_", species_name), "_ensemble"),
      binary.meth = 'TSS'
    )
    
    cat("✓ SDM fitted for", species_name, "\n")
    
    return(list(
      species = species_name,
      models = species_models,
      ensemble = ensemble_models,
      projection = species_projection,
      ensemble_projection = ensemble_projection,
      evaluation = get_evaluations(species_models)
    ))
    
  }, error = function(e) {
    cat("❌ SDM failed for", species_name, ":", e$message, "\n")
    
    # Fallback: simple GLM
    tryCatch({
      env_df <- data.frame(final_env)
      env_df$presence <- final_occ
      
      glm_model <- glm(presence ~ ., data = env_df, family = "binomial")
      
      # Predict to study area
      env_values_all <- values(env_layers)
      complete_pixels <- complete.cases(env_values_all)
      env_df_pred <- data.frame(env_values_all[complete_pixels, ])
      
      predictions <- predict(glm_model, env_df_pred, type = "response")
      
      # Create prediction raster
      pred_raster <- env_layers[[1]]
      pred_values <- rep(NA, ncell(pred_raster))
      pred_values[complete_pixels] <- predictions
      values(pred_raster) <- pred_values
      
      cat("✓ Fallback GLM fitted for", species_name, "\n")
      
      return(list(
        species = species_name,
        model_type = "GLM_fallback",
        model = glm_model,
        prediction_raster = pred_raster,
        auc = NA
      ))
      
    }, error = function(e2) {
      cat("❌ Fallback model also failed for", species_name, "\n")
      return(NULL)
    })
  })
}

# Fit SDMs for selected species
sdm_results <- list()
for(species in top_spatial_species) {
  result <- fit_species_distribution_model(species)
  if(!is.null(result)) {
    sdm_results[[species]] <- result
  }
}

cat("SDMs fitted for", length(sdm_results), "species\n")

# Save SDM results
if(length(sdm_results) > 0) {
  saveRDS(sdm_results, file.path(mod_dir, "species_distribution_models.rds"))
}

# ================================================================================
# STEP 9.4: HOTSPOT IDENTIFICATION AND CORRIDOR ANALYSIS
# ================================================================================

cat("\n=== STEP 9.4: HOTSPOT IDENTIFICATION AND CORRIDOR ANALYSIS ===\n")

# Identify biodiversity hotspots
identify_biodiversity_hotspots <- function() {
  
  cat("Identifying biodiversity hotspots...\n")
  
  # Calculate species richness at each site
  site_richness <- data %>%
    group_by(station, longitude, latitude) %>%
    summarise(
      species_richness = n_distinct(Species),
      total_detections = n(),
      shannon_diversity = vegan::diversity(table(Species), index = "shannon"),
      .groups = 'drop'
    ) %>%
    filter(!is.na(longitude), !is.na(latitude))
  
  # Create spatial points
  coordinates(site_richness) <- c("longitude", "latitude")
  proj4string(site_richness) <- CRS("+proj=longlat +datum=WGS84")
  
  # Identify hotspots using quantile approach
  richness_quantiles <- quantile(site_richness$species_richness, c(0.75, 0.90, 0.95))
  
  site_richness$hotspot_level <- cut(
    site_richness$species_richness,
    breaks = c(-Inf, richness_quantiles[1], richness_quantiles[2], richness_quantiles[3], Inf),
    labels = c("Low", "Medium", "High", "Very High"),
    include.lowest = TRUE
  )
  
  # Spatial clustering of hotspots
  hotspot_sites <- site_richness[site_richness$hotspot_level %in% c("High", "Very High"), ]
  
  if(length(hotspot_sites) > 3) {
    # Calculate distances between hotspot sites
    hotspot_coords <- coordinates(hotspot_sites)
    hotspot_dist <- dist(hotspot_coords)
    
    # Hierarchical clustering
    hotspot_clusters <- hclust(hotspot_dist, method = "ward.D2")
    
    # Identify clusters (cut tree at reasonable height)
    n_clusters <- min(5, max(2, round(length(hotspot_sites) / 3)))
    cluster_assignments <- cutree(hotspot_clusters, k = n_clusters)
    hotspot_sites$cluster <- cluster_assignments
    
    return(list(
      all_sites = site_richness,
      hotspot_sites = hotspot_sites,
      clusters = hotspot_clusters,
      n_clusters = n_clusters
    ))
  } else {
    return(list(
      all_sites = site_richness,
      hotspot_sites = hotspot_sites,
      clusters = NULL,
      n_clusters = 0
    ))
  }
}

hotspot_analysis <- identify_biodiversity_hotspots()

# Corridor analysis using landscape connectivity
perform_corridor_analysis <- function() {
  
  cat("Performing corridor analysis...\n")
  
  if(length(hotspot_analysis$hotspot_sites) < 2) {
    cat("Insufficient hotspots for corridor analysis\n")
    return(NULL)
  }
  
  tryCatch({
    # Create resistance surface based on habitat suitability
    # Use forest cover as proxy for habitat quality
    forest_layer <- env_layers[["forest_cover"]]
    
    # Convert forest cover to resistance (inverse relationship)
    resistance_surface <- forest_layer
    resistance_values <- 101 - values(forest_layer)  # Higher forest = lower resistance
    resistance_values[is.na(resistance_values)] <- 100
    values(resistance_surface) <- resistance_values
    
    # Create transition matrix
    transition_matrix <- transition(resistance_surface, transitionFunction = mean, directions = 8)
    
    # Correct for diagonal movement
    transition_matrix <- geoCorrection(transition_matrix, type = "c")
    
    # Calculate least-cost paths between hotspots
    hotspot_coords <- coordinates(hotspot_analysis$hotspot_sites)
    n_hotspots <- nrow(hotspot_coords)
    
    corridor_results <- list()
    
    if(n_hotspots >= 2) {
      # Calculate cost distances between all hotspot pairs
      cost_matrix <- costDistance(transition_matrix, hotspot_coords)
      
      # Find shortest paths
      shortest_paths <- list()
      
      for(i in 1:(n_hotspots - 1)) {
        for(j in (i + 1):n_hotspots) {
          path <- shortestPath(transition_matrix, hotspot_coords[i, ], hotspot_coords[j, ], output = "SpatialLines")
          
          if(!is.null(path)) {
            shortest_paths[[paste0("path_", i, "_", j)]] <- list(
              path = path,
              from_hotspot = i,
              to_hotspot = j,
              cost = cost_matrix[i, j]
            )
          }
        }
      }
      
      corridor_results <- list(
        resistance_surface = resistance_surface,
        transition_matrix = transition_matrix,
        cost_matrix = cost_matrix,
        shortest_paths = shortest_paths,
        hotspot_coords = hotspot_coords
      )
    }
    
    return(corridor_results)
    
  }, error = function(e) {
    cat("❌ Corridor analysis failed:", e$message, "\n")
    return(NULL)
  })
}

corridor_analysis <- perform_corridor_analysis()

# Create comprehensive spatial visualizations
create_spatial_visualizations <- function() {
  
  cat("Creating spatial visualizations...\n")
  
  # Plot 1: Biodiversity hotspots
  if(!is.null(hotspot_analysis)) {
    
    hotspot_df <- data.frame(
      longitude = coordinates(hotspot_analysis$all_sites)[, 1],
      latitude = coordinates(hotspot_analysis$all_sites)[, 2],
      species_richness = hotspot_analysis$all_sites$species_richness,
      hotspot_level = hotspot_analysis$all_sites$hotspot_level,
      total_detections = hotspot_analysis$all_sites$total_detections
    )
    
    p1 <- ggplot(hotspot_df, aes(x = longitude, y = latitude)) +
      geom_point(aes(size = species_richness, color = hotspot_level), alpha = 0.8) +
      scale_size_continuous(name = "Species\nRichness", range = c(2, 10)) +
      scale_color_viridis_d(name = "Hotspot\nLevel") +
      labs(title = "Biodiversity Hotspots",
           subtitle = "Species richness patterns across camera trap sites",
           x = "Longitude", y = "Latitude") +
      coord_fixed(ratio = 1)

    ggsave(file.path(fig_dir, "biodiversity_hotspots_map.png"), p1, width = 12, height = 10, dpi = 300)
  }
  
  # Plot 2: Spatial autocorrelation results
  if(exists("autocorr_summary")) {
    
    p2 <- ggplot(autocorr_summary, aes(x = reorder(Species, Moran_I), y = Moran_I)) +
      geom_col(aes(fill = Spatial_Pattern), alpha = 0.8) +
      geom_hline(yintercept = 0, linetype = "dashed") +
      coord_flip() +
      scale_fill_viridis_d(name = "Spatial\nPattern") +
      labs(title = "Spatial Autocorrelation by Species",
           subtitle = "Moran's I statistic (positive = clustered, negative = dispersed)",
           x = "Species", y = "Moran's I")

    ggsave(file.path(fig_dir, "spatial_autocorrelation_by_species.png"), p2, width = 12, height = 8, dpi = 300)
  }
  
  # Plot 3: Environmental layers summary
  if(exists("env_layers")) {
    
    # Extract environmental values at camera sites
    site_coords <- spatial_data$sites_lonlat@coords
    env_values_sites <- extract(env_layers, site_coords)
    
    env_df <- data.frame(env_values_sites) %>%
      mutate(
        longitude = site_coords[, 1],
        latitude = site_coords[, 2]
      ) %>%
      filter(complete.cases(.))
    
    # Correlation plot of environmental variables
    env_cor <- cor(env_df %>% select(-longitude, -latitude), use = "complete.obs")
    
    png(file.path(fig_dir, "environmental_correlation_matrix.png"), width = 10, height = 10, units = "in", res = 300)
    corrplot(env_cor, method = "color", type = "upper", order = "hclust",
             tl.cex = 1.2, tl.col = "black", addCoef.col = "black", number.cex = 1)
    title("Environmental Variable Correlations", cex.main = 1.5)
    dev.off()
  }
  
  cat("Spatial visualizations created\n")
}

create_spatial_visualizations()

# Export hotspot analysis results
if(!is.null(hotspot_analysis)) {
  hotspot_summary <- data.frame(
    station = hotspot_analysis$all_sites$station,
    longitude = coordinates(hotspot_analysis$all_sites)[, 1],
    latitude = coordinates(hotspot_analysis$all_sites)[, 2],
    species_richness = hotspot_analysis$all_sites$species_richness,
    total_detections = hotspot_analysis$all_sites$total_detections,
    shannon_diversity = hotspot_analysis$all_sites$shannon_diversity,
    hotspot_level = hotspot_analysis$all_sites$hotspot_level
  )
  
  write_csv(hotspot_summary, file.path(tbl_dir, "biodiversity_hotspots_analysis.csv"))
}

# Export corridor analysis results
if(!is.null(corridor_analysis) && length(corridor_analysis$shortest_paths) > 0) {
  corridor_summary <- data.frame(
    corridor_id = names(corridor_analysis$shortest_paths),
    cost = sapply(corridor_analysis$shortest_paths, function(x) x$cost),
    from_hotspot = sapply(corridor_analysis$shortest_paths, function(x) x$from_hotspot),
    to_hotspot = sapply(corridor_analysis$shortest_paths, function(x) x$to_hotspot)
  )
  
  write_csv(corridor_summary, file.path(tbl_dir, "corridor_analysis_results.csv"))
}

# ================================================================================
# SUMMARY OF SPATIAL ANALYSIS
# ================================================================================

cat("\n=== PHASE 5 STEP 9 SUMMARY ===\n")

spatial_summary <- list(
  n_sites_analyzed = length(spatial_data$sites_lonlat),
  n_species_autocorr = nrow(autocorr_summary),
  n_clustered_species = sum(autocorr_summary$Spatial_Pattern == "Clustered", na.rm = TRUE),
  n_dispersed_species = sum(autocorr_summary$Spatial_Pattern == "Dispersed", na.rm = TRUE),
  n_spatial_occ_models = length(spatial_occ_models),
  n_sdm_models = length(sdm_results),
  n_env_layers = nlayers(env_layers),
  n_hotspots = ifelse(!is.null(hotspot_analysis), 
                     sum(hotspot_analysis$all_sites$hotspot_level %in% c("High", "Very High")), 0),
  corridor_analysis_completed = !is.null(corridor_analysis)
)

cat("SPATIAL ANALYSIS RESULTS:\n")
cat("- Sites analyzed:", spatial_summary$n_sites_analyzed, "\n")
cat("- Species with spatial autocorrelation testing:", spatial_summary$n_species_autocorr, "\n")
cat("- Spatially clustered species:", spatial_summary$n_clustered_species, "\n")
cat("- Spatially dispersed species:", spatial_summary$n_dispersed_species, "\n")
cat("- Spatial occupancy models fitted:", spatial_summary$n_spatial_occ_models, "\n")
cat("- Species distribution models fitted:", spatial_summary$n_sdm_models, "\n")
cat("- Environmental layers created:", spatial_summary$n_env_layers, "\n")
cat("- Biodiversity hotspots identified:", spatial_summary$n_hotspots, "\n")
cat("- Corridor analysis completed:", spatial_summary$corridor_analysis_completed, "\n")

cat("\n📁 SPATIAL ANALYSIS FILES CREATED:\n")
cat("- spatial_autocorrelation_results.csv\n")
cat("- environmental_layers.png\n")
cat("- biodiversity_hotspots_map.png\n")
cat("- spatial_autocorrelation_by_species.png\n")
cat("- environmental_correlation_matrix.png\n")
cat("- biodiversity_hotspots_analysis.csv\n")
if(!is.null(corridor_analysis)) {
  cat("- corridor_analysis_results.csv\n")
}
cat("- spatial_occupancy_[species].rds (individual models)\n")
cat("- species_distribution_models.rds\n")

cat("\n🎉 PHASE 5 STEP 9: SPATIAL ANALYSIS COMPLETED! 🎉\n")
cat("📊 READY FOR STEP 10: INTEGRATED ANALYSIS 📊\n")