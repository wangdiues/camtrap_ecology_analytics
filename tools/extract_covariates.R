# Spatial Covariate Extraction Plan

**Goal:** Extract environmental and anthropogenic covariates from external data layers to all 149 camera stations.

**Study Area:** South-Central Bhutan (PWS + RMNP + SFD blocks)

**Date:** 2026-02-19

---

## 1. Available External Data Layers

| # | Layer | Path | Format | Resolution | Priority |
|---|-------|------|--------|------------|----------|
| 1 | **DEM** | `data/external/dem/` | Raster (TIF) | 30m (SRTM) | 🔴 Critical |
| 2 | **Land Use Land Cover 2020** | `data/external/Land Use Land Cover 2020/` | Raster (TIF) | 10–30m | 🔴 Critical |
| 3 | **Bioclim Historical (1986–2015)** | `data/external/bio_clim_historical_Bhutan1986_2015/` | Raster (TIF) | 1km | 🟡 Important |
| 4 | **Road Network** | `data/external/road_network_bhutan/` | Vector (SHP/GPKG) | — | 🔴 Critical |
| 5 | **Rivers/Streams** | `data/external/rivers_streams/` | Vector (SHP/GPKG) | — | 🟡 Important |
| 6 | **Water Sources** | `data/external/water_sources/` | Vector (Point) | — | 🟡 Important |
| 7 | **Study Area Boundary** | `data/external/study_area/` | Vector (SHP/GPKG) | — | 🟢 Reference |
| 8 | **Cadastral 2022** | `data/external/cadastral_2022/` | Vector (Polygon) | — | 🟢 Optional |
| 9 | **Building Footprints** | `data/external/NCRP_building_footprints/` | Vector (Polygon) | — | 🟢 Optional |

---

## 2. Covariates to Extract

### 2.1 From DEM (Digital Elevation Model)

| Covariate | Type | Units | Analysis Use |
|-----------|------|-------|--------------|
| **Elevation** | Continuous | meters (m) | Occupancy, SDM, JSDM |
| **Slope** | Continuous | degrees (°) | SDM, habitat suitability |
| **Aspect** | Categorical | cardinal directions | Microhabitat preferences |
| **Terrain Ruggedness (TRI)** | Continuous | index | Habitat complexity |
| **Topographic Position Index (TPI)** | Continuous | index | Valley/ridge classification |

### 2.2 From Land Use Land Cover 2020

| Covariate | Type | Analysis Use |
|-----------|------|--------------|
| **Land Cover Class** | Categorical | Habitat preferences, SDM |
| **Forest/Non-Forest** | Binary | Occupancy models |
| **Distance to Forest Edge** | Continuous (m) | Edge effects |

**LULC Classes Expected:**
- Broadleaf forest
- Conifer forest
- Mixed forest
- Scrland
- Grassland
- Agriculture
- Water body
- Built-up
- Rock outcrop
- Snow/glacier

### 2.3 From Bioclim (19 Variables)

| Variable | Code | Description | Units |
|----------|------|-------------|-------|
| BIO1 | Annual Mean Temperature | °C |
| BIO2 | Mean Diurnal Range | °C |
| BIO3 | Isothermality | — |
| BIO4 | Temperature Seasonality | — |
| BIO5 | Max Temperature of Warmest Month | °C |
| BIO6 | Min Temperature of Coldest Month | °C |
| BIO7 | Temperature Annual Range | °C |
| BIO8 | Mean Temperature of Wettest Quarter | °C |
| BIO9 | Mean Temperature of Driest Quarter | °C |
| BIO10 | Mean Temperature of Warmest Quarter | °C |
| BIO11 | Mean Temperature of Coldest Quarter | °C |
| BIO12 | Annual Precipitation | mm |
| BIO13 | Precipitation of Wettest Month | mm |
| BIO14 | Precipitation of Driest Month | mm |
| BIO15 | Precipitation Seasonality | — |
| BIO16 | Precipitation of Wettest Quarter | mm |
| BIO17 | Precipitation of Driest Quarter | mm |
| BIO18 | Precipitation of Warmest Quarter | mm |
| BIO19 | Precipitation of Coldest Quarter | mm |

**Note:** Bioclim is coarse (1km) — may have limited variation across study area.

### 2.4 From Road Network

| Covariate | Type | Units | Analysis Use |
|-----------|------|-------|--------------|
| **Distance to Nearest Road** | Continuous | km or m | Human disturbance, SDM |
| **Road Density (500m buffer)** | Continuous | km/km² | Anthropogenic pressure |

### 2.5 From Rivers/Streams + Water Sources

| Covariate | Type | Units | Analysis Use |
|-----------|------|-------|--------------|
| **Distance to Nearest Water** | Continuous | km or m | Tiger-prey, occupancy |
| **Stream Density (1km buffer)** | Continuous | km/km² | Habitat quality |

### 2.6 From Building Footprints

| Covariate | Type | Units | Analysis Use |
|-----------|------|-------|--------------|
| **Distance to Nearest Building** | Continuous | m | Human disturbance |
| **Building Density (500m buffer)** | Continuous | count/km² | Settlement pressure |

### 2.7 From Cadastral 2022

| Covariate | Type | Analysis Use |
|-----------|------|--------------|
| **Land Ownership Type** | Categorical | Conservation vs. community land |
| **Distance to Settlement Boundary** | Continuous | Human-wildlife conflict |

---

## 3. Extraction Script

### 3.1 R Script: `tools/extract_covariates.R`

```r
# ==============================================================================
# SPATIAL COVARIATE EXTRACTION
# ==============================================================================
# Purpose: Extract environmental covariates to camera station locations
# Input: station_metadata_refined.xlsx + external raster/vector layers
# Output: station_covariates.csv (ready for analysis)
# ==============================================================================

suppressPackageStartupMessages({
  library(readxl)
  library(sf)
  library(terra)
  library(dplyr)
  library(tidyr)
  library(units)
})

# ==============================================================================
# 1. LOAD STATION DATA
# ==============================================================================

cat("Loading station metadata...\n")

stations <- read_excel("data/raw/station_metadata/station_metadata_refined.xlsx")

# Convert to sf object (WGS84)
stations_sf <- st_as_sf(stations, coords = c("longitude", "latitude"), crs = 4326)

cat("Loaded", nrow(stations_sf), "stations\n")

# ==============================================================================
# 2. LOAD DEM AND DERIVE TOPOGRAPHIC COVARIATES
# ==============================================================================

cat("\nProcessing DEM...\n")

# Find DEM file
dem_files <- list.files("data/external/dem", pattern = "\\.tif$", 
                        full.names = TRUE, recursive = TRUE)
if (length(dem_files) == 0) {
  stop("No DEM raster found in data/external/dem/")
}

dem <- rast(dem_files[1])

# Extract elevation
stations_sf$elevation_m <- terra::extract(dem, vect(stations_sf))[,2]

# Calculate slope (in degrees)
slope <- terrain(dem, v = "slope", unit = "degrees")
stations_sf$slope_deg <- terra::extract(slope, vect(stations_sf))[,2]

# Calculate aspect (in degrees, 0-360)
aspect <- terrain(dem, v = "aspect", unit = "degrees")
stations_sf$aspect_deg <- terra::extract(aspect, vect(stations_sf))[,2]

# Convert aspect to categorical (N, NE, E, SE, S, SW, W, NW)
stations_sf$aspect_cat <- cut(stations_sf$aspect_deg,
  breaks = c(-22.5, 22.5, 67.5, 112.5, 157.5, 202.5, 247.5, 292.5, 337.5, 382.5),
  labels = c("N", "NE", "E", "SE", "S", "SW", "W", "NW", "N")
)

# Calculate Terrain Ruggedness Index (TRI)
tri <- terrain(dem, v = "TRI")
stations_sf$tri <- terra::extract(tri, vect(stations_sf))[,2]

# Calculate Topographic Position Index (TPI)
tpi <- terrain(dem, v = "TPI")
stations_sf$tpi <- terra::extract(tpi, vect(stations_sf))[,2]

cat("  - Elevation: min =", round(min(stations_sf$elevation_m, na.rm=TRUE)), 
    "m, max =", round(max(stations_sf$elevation_m, na.rm=TRUE)), "m\n")
cat("  - Slope: min =", round(min(stations_sf$slope_deg, na.rm=TRUE)), 
    "°, max =", round(max(stations_sf$slope_deg, na.rm=TRUE)), "°\n")

# ==============================================================================
# 3. LOAD AND PROCESS LAND USE LAND COVER
# ==============================================================================

cat("\nProcessing Land Use Land Cover...\n")

# Find LULC file (shapefile format)
lulc_shp <- file.path("data/external/Land Use Land Cover 2020", 
                      "Land Use Land Cover 2020.shp")
if (!file.exists(lulc_shp)) {
  warning("No LULC shapefile found - skipping land cover extraction")
  stations_sf$land_cover_class <- NA
  stations_sf$forest_binary <- NA
} else {
  lulc <- st_read(lulc_shp, quiet = TRUE)
  lulc <- st_transform(lulc, st_crs(stations_sf))
  
  # Spatial join to extract land cover class at stations
  stations_sf <- st_join(stations_sf, lulc, left = TRUE)
  
  # Rename the land cover column (adjust based on actual column name)
  # Check column names first
  lulc_cols <- setdiff(names(lulc), c("geometry"))
  if (length(lulc_cols) > 0) {
    # Assume first non-geometry column is the land cover class
    names(stations_sf)[names(stations_sf) == lulc_cols[1]] <- "land_cover_class"
    
    # Recode to forest/non-forest (adjust codes based on your LULC legend)
    # Common codes: 1=Broadleaf forest, 2=Conifer, 3=Mixed, 4=Scrub, 5=Grassland
    forest_classes <- c("Broadleaf forest", "Conifer forest", "Mixed forest", 
                        "Scrubland", "Grassland")
    stations_sf$forest_binary <- ifelse(stations_sf$land_cover_class %in% forest_classes, 1, 0)
    
    cat("  - Land cover classes:", length(unique(stations_sf$land_cover_class)), "\n")
  }
}

# ==============================================================================
# 4. EXTRACT BIOCLIM VARIABLES
# ==============================================================================

cat("\nProcessing Bioclim variables...\n")

bio_dir <- "data/external/bio_clim_historical_Bhutan1986_2015"
bio_files <- list.files(bio_dir, pattern = "\\.tif$", full.names = TRUE)

if (length(bio_files) == 0) {
  warning("No Bioclim rasters found")
} else {
  # Extract all 19 bioclim variables
  bio_stack <- rast(bio_files)
  bio_values <- terra::extract(bio_stack, vect(stations_sf))
  
  # Rename columns (bio1, bio2, ..., bio19)
  colnames(bio_values) <- c("ID", paste0("bio", 1:ncol(bio_values)-1))
  
  # Bind to stations
  stations_sf <- cbind(stations_sf, bio_values[,-1])
  
  cat("  - Extracted", ncol(bio_files), "bioclim variables\n")
}

# ==============================================================================
# 5. LOAD VECTOR LAYERS AND CALCULATE DISTANCES
# ==============================================================================

cat("\nProcessing vector layers...\n")

# ----- 5.1 Road Network -----
road_files <- list.files("data/external/road_network_bhutan", 
                         pattern = "\\.(shp|gpkg)$", full.names = TRUE, recursive = TRUE)
if (length(road_files) > 0) {
  roads <- st_read(road_files[1], quiet = TRUE)
  roads <- st_transform(roads, st_crs(stations_sf))
  
  # Calculate distance to nearest road (in meters)
  stations_sf$dist_road_m <- st_distance(stations_sf, roads) %>% 
    apply(1, min) %>% as.numeric()
  
  cat("  - Distance to road: min =", round(min(stations_sf$dist_road_m)/1000, 2), 
      "km, max =", round(max(stations_sf$dist_road_m)/1000, 2), "km\n")
} else {
  warning("No road network found")
  stations_sf$dist_road_m <- NA
}

# ----- 5.2 Rivers/Streams -----
river_files <- list.files("data/external/rivers_streams", 
                          pattern = "\\.(shp|gpkg)$", full.names = TRUE, recursive = TRUE)
if (length(river_files) > 0) {
  rivers <- st_read(river_files[1], quiet = TRUE)
  rivers <- st_transform(rivers, st_crs(stations_sf))
  
  stations_sf$dist_water_m <- st_distance(stations_sf, rivers) %>% 
    apply(1, min) %>% as.numeric()
  
  cat("  - Distance to water: min =", round(min(stations_sf$dist_water_m), 0), 
      "m, max =", round(max(stations_sf$dist_water_m), 0), "m\n")
} else {
  stations_sf$dist_water_m <- NA
}

# ----- 5.3 Water Sources (Points) -----
water_files <- list.files("data/external/water_sources", 
                          pattern = "\\.(shp|gpkg)$", full.names = TRUE, recursive = TRUE)
if (length(water_files) > 0 && length(river_files) > 0) {
  water_pts <- st_read(water_files[1], quiet = TRUE)
  water_pts <- st_transform(water_pts, st_crs(stations_sf))
  
  # Combine with rivers for comprehensive water distance
  all_water <- rbind(rivers, water_pts)
  stations_sf$dist_water_all_m <- st_distance(stations_sf, all_water) %>% 
    apply(1, min) %>% as.numeric()
} else if (length(water_files) > 0) {
  water_pts <- st_read(water_files[1], quiet = TRUE)
  water_pts <- st_transform(water_pts, st_crs(stations_sf))
  stations_sf$dist_water_all_m <- st_distance(stations_sf, water_pts) %>% 
    apply(1, min) %>% as.numeric()
} else {
  stations_sf$dist_water_all_m <- NA
}

# ----- 5.4 Building Footprints -----
building_files <- list.files("data/external/NCRP_building_footprints", 
                             pattern = "\\.(shp|gpkg)$", full.names = TRUE, recursive = TRUE)
if (length(building_files) > 0) {
  buildings <- st_read(building_files[1], quiet = TRUE)
  buildings <- st_transform(buildings, st_crs(stations_sf))
  
  stations_sf$dist_building_m <- st_distance(stations_sf, buildings) %>% 
    apply(1, min) %>% as.numeric()
  
  cat("  - Distance to building: min =", round(min(stations_sf$dist_building_m), 0), 
      "m, max =", round(max(stations_sf$dist_building_m), 0), "m\n")
} else {
  stations_sf$dist_building_m <- NA
}

# ----- 5.5 Cadastral Boundaries -----
cadastral_files <- list.files("data/external/cadastral_2022", 
                              pattern = "\\.(shp|gpkg)$", full.names = TRUE, recursive = TRUE)
if (length(cadastral_files) > 0) {
  cadastral <- st_read(cadastral_files[1], quiet = TRUE)
  cadastral <- st_transform(cadastral, st_crs(stations_sf))
  
  # Spatial join to get land type
  stations_sf <- st_join(stations_sf, cadastral["land_type"], left = TRUE)
  
  # Distance to settlement boundary (if available)
  settlements <- cadastral %>% filter(land_type == "Settlement" | grepl("settlement", tolower(land_type)))
  if (nrow(settlements) > 0) {
    stations_sf$dist_settlement_m <- st_distance(stations_sf, settlements) %>% 
      apply(1, min) %>% as.numeric()
  }
} else {
  stations_sf$dist_settlement_m <- NA
}

# ==============================================================================
# 6. SAVE COVARIATE TABLE
# ==============================================================================

cat("\nSaving covariate table...\n")

# Convert back to data.frame
covariates_df <- as.data.frame(stations_sf) %>%
  select(station, longitude = geom.X, latitude = geom.Y,
         elevation_m, slope_deg, aspect_deg, aspect_cat, tri, tpi,
         land_cover_class, forest_binary,
         starts_with("bio"),
         dist_road_m, dist_water_m, dist_water_all_m, 
         dist_building_m, dist_settlement_m)

# Save to CSV
write.csv(covariates_df, 
          "data/interim/station_covariates.csv", 
          row.names = FALSE)

cat("\n✅ Covariate extraction complete!\n")
cat("Output: data/interim/station_covariates.csv\n")
cat("Stations:", nrow(covariates_df), "\n")
cat("Covariates:", ncol(covariates_df), "\n")

# ==============================================================================
# 7. SUMMARY STATISTICS
# ==============================================================================

cat("\n=== SUMMARY STATISTICS ===\n")
summary_stats <- data.frame(
  Covariate = c("Elevation (m)", "Slope (°)", "TRI", "TPI", 
                "Dist. to Road (km)", "Dist. to Water (m)", 
                "Dist. to Building (m)"),
  Min = c(
    round(min(covariates_df$elevation_m, na.rm = TRUE), 1),
    round(min(covariates_df$slope_deg, na.rm = TRUE), 1),
    round(min(covariates_df$tri, na.rm = TRUE), 2),
    round(min(covariates_df$tpi, na.rm = TRUE), 2),
    round(min(covariates_df$dist_road_m, na.rm = TRUE)/1000, 2),
    round(min(covariates_df$dist_water_m, na.rm = TRUE), 0),
    round(min(covariates_df$dist_building_m, na.rm = TRUE), 0)
  ),
  Max = c(
    round(max(covariates_df$elevation_m, na.rm = TRUE), 1),
    round(max(covariates_df$slope_deg, na.rm = TRUE), 1),
    round(max(covariates_df$tri, na.rm = TRUE), 2),
    round(max(covariates_df$tpi, na.rm = TRUE), 2),
    round(max(covariates_df$dist_road_m, na.rm = TRUE)/1000, 2),
    round(max(covariates_df$dist_water_m, na.rm = TRUE), 0),
    round(max(covariates_df$dist_building_m, na.rm = TRUE), 0)
  ),
  Mean = c(
    round(mean(covariates_df$elevation_m, na.rm = TRUE), 1),
    round(mean(covariates_df$slope_deg, na.rm = TRUE), 1),
    round(mean(covariates_df$tri, na.rm = TRUE), 2),
    round(mean(covariates_df$tpi, na.rm = TRUE), 2),
    round(mean(covariates_df$dist_road_m, na.rm = TRUE)/1000, 2),
    round(mean(covariates_df$dist_water_m, na.rm = TRUE), 0),
    round(mean(covariates_df$dist_building_m, na.rm = TRUE), 0)
  )
)

print(summary_stats)

```

---

## 4. Post-Extraction Steps

### 4.1 Merge Covariates with Cleaned Detection Data

After running the extraction script, merge covariates into your main dataset:

```r
# In clean_validate.R or a new merge script

# Load covariates
covariates <- read.csv("data/interim/station_covariates.csv")

# Load cleaned detection data
detections <- read_csv("data/raw/station_metadata/camera_trap_data_cleaned.csv")

# Merge by station
detections_enhanced <- detections %>%
  left_join(covariates, by = "station")

# Save enhanced dataset
write_csv(detections_enhanced, 
          "data/processed/camera_trap_data_enhanced.csv")
```

### 4.2 Update Pipeline Configuration

Update `config/config.yml`:

```yaml
paths:
  data_dir: data
  raw_dir: data/raw
  interim_dir: data/interim
  processed_dir: data/processed
  results_dir: results
  scripts_dir: src/analysis_scripts
  raw_records_file: data/raw/station_metadata/combined_station_records.csv
  station_metadata_file: data/raw/station_metadata/station_metadata_refined.xlsx
  cleaned_data_file: data/raw/station_metadata/camera_trap_data_cleaned.csv
  covariates_file: data/interim/station_covariates.csv      # ← Add this
  enhanced_data_file: data/processed/camera_trap_data_enhanced.csv  # ← Add this
```

---

## 5. Quality Control Checks

After extraction, verify:

```r
covariates <- read.csv("data/interim/station_covariates.csv")

# Check for NAs
cat("Missing values:\n")
print(colSums(is.na(covariates)))

# Check elevation range (should be 100–5000m for Bhutan)
cat("\nElevation range:", range(covariates$elevation_m, na.rm = TRUE), "m\n")

# Check slope (should be 0–90°)
cat("Slope range:", range(covariates$slope_deg, na.rm = TRUE), "°\n")

# Check distances (should be positive)
cat("Distance to road range:", range(covariates$dist_road_m, na.rm = TRUE), "m\n")
```

---

## 6. Analysis-Ready Covariate Set

### For Occupancy Models (Paper 1)

```r
occupancy_covariates <- c(
  "elevation_m",      # Primary habitat gradient
  "slope_deg",        # Terrain effect
  "forest_binary",    # Habitat type
  "dist_road_m",      # Human disturbance
  "dist_water_m"      # Water availability
)
```

### For Community JSDM (Paper 5)

```r
jsdm_covariates <- c(
  "elevation_m",
  "slope_deg",
  "land_cover_class",
  "forest_binary",
  "bio1",   # Annual mean temperature
  "bio12",  # Annual precipitation
  "dist_road_m",
  "dist_water_m"
)
```

### For Spatial SDM (Paper 6)

```r
sdm_covariates <- c(
  "elevation_m",
  "slope_deg",
  "aspect_cat",
  "tri",          # Terrain ruggedness
  "land_cover_class",
  "bio1",
  "bio12",
  "dist_road_m",
  "dist_water_m",
  "dist_building_m"
)
```

---

## 7. File Structure After Extraction

```
data/
├── external/
│   ├── dem/
│   ├── Land Use Land Cover 2020/
│   ├── bio_clim_historical_Bhutan1986_2015/
│   ├── road_network_bhutan/
│   ├── rivers_streams/
│   ├── water_sources/
│   ├── NCRP_building_footprints/
│   ├── cadastral_2022/
│   └── study_area/
├── interim/
│   └── station_covariates.csv          ← NEW: Extracted covariates
├── processed/
│   └── camera_trap_data_enhanced.csv   ← NEW: Detections + covariates
└── raw/
    └── station_metadata/
        ├── station_metadata_refined.xlsx
        ├── combined_station_records.csv
        └── camera_trap_data_cleaned.csv
```

---

## 8. Run Order

1. **Run extraction script:**
   ```bash
   Rscript tools/extract_covariates.R
   ```

2. **Verify output:**
   ```r
   covariates <- read.csv("data/interim/station_covariates.csv")
   str(covariates)
   ```

3. **Run full pipeline:**
   ```bash
   Rscript run_all.R
   ```

---

## 9. Expected Outputs by Paper

| Paper | New Covariates Enabled |
|-------|------------------------|
| **Paper 1** (Occupancy) | Elevation, slope, forest, distance to road |
| **Paper 5** (JSDM) | All topographic + land cover + bioclim |
| **Paper 6** (Spatial SDM) | Full covariate suite for MaxEnt/RF |
| **Paper 6** (Corridors) | Resistance surface from land cover + roads |

---

**Status:** ✅ **All spatial data available — Papers 5 & 6 unblocked!**
