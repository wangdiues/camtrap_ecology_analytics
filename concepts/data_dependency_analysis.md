# Data Dependency Analysis

**Generated:** 2026-02-19  
**Scope:** All analysis scripts in `src/analysis_scripts/` and `src/R/`

---

## Executive Summary

After reviewing all code, here's what I found:

### ✅ Data You HAVE (Complete)

| Data Type | Status | Used By |
|-----------|--------|---------|
| `camera_trap_data_cleaned.csv` | ✅ Complete | **ALL scripts** |
| Station coordinates (lat/lon) | ✅ Complete | Phase 2–8 |
| Temporal data (DateTimeOriginal) | ✅ Complete | **ALL scripts** |
| Species names | ✅ Present (needs cleaning) | **ALL scripts** |
| External spatial layers | ✅ Available | Phase 4, 5 |

### ⚠️ Data Issues (Must Fix)

| Issue | Impact | Scripts Affected |
|-------|--------|------------------|
| **Species name inflation** (214 → ~50) | Biased richness, wrong community metrics | All |
| **Elevation proxy used** (`latitude * 100`) | Wrong ecological inference | Phase 3, 4, 5 |
| **No habitat/land cover data** | Cannot model habitat selection | Phase 4, 5 |
| **No distance to roads/water** | Cannot model anthropogenic effects | Phase 4, 5 |
| **Bioclim rasters not extracted** | Missing climate covariates | Phase 5 |

### 🔴 Critical Finding

**All scripts currently use `latitude * 100` as a PROXY for elevation.** This is scientifically invalid and must be replaced with actual DEM-derived elevation.

---

## Detailed Data Requirements by Script

### Phase 2: Exploratory Analysis

**File:** `phase2_exploratory_analysis.R`

| Data Required | Current Status | Source |
|---------------|----------------|--------|
| `camera_trap_data_cleaned.csv` | ✅ Available | `data/raw/station_metadata/` |
| Columns: station, Species, DateTimeOriginal, latitude, longitude | ✅ All present | — |

**Additional Data Needed:** ❌ **None**

**Status:** ✅ **Ready to run**

---

### Phase 3: Occupancy Models

**File:** `phase3_occupancy_models.R`

| Data Required | Current Status | Source | Issue |
|---------------|----------------|--------|-------|
| `camera_trap_data_cleaned.csv` | ✅ Available | — | — |
| **Elevation** | ⚠️ **Proxy used** | `latitude * 100` | ❌ **Must use actual DEM** |
| Detection covariates | ⚠️ Synthetic | `temperature`, `moon_phase` (calculated) | Acceptable for now |

**Code currently uses:**
```r
site_covs <- data %>%
  group_by(station) %>%
  summarise(
    elevation = first(latitude) * 100,  # ❌ WRONG!
    ...
  )
```

**Additional Data Needed:**
| Covariate | Priority | Source |
|-----------|----------|--------|
| **Elevation (m)** | 🔴 Critical | `data/external/dem/` — extract via `tools/extract_covariates.R` |

**Status:** ⚠️ **Blocked** — needs real elevation data

---

### Phase 3: Activity Temporal Models

**File:** `phase3_activity_temporal_models.R`

| Data Required | Current Status | Source |
|---------------|----------------|--------|
| `camera_trap_data_cleaned.csv` | ✅ Available | — |
| Temporal columns (hour, month, julian_day) | ✅ Calculated in-script | — |

**Additional Data Needed:** ❌ **None**

**Status:** ✅ **Ready to run**

---

### Phase 4: Multi-Species Occupancy

**File:** `phase4_multi_species_occupancy.r`

| Data Required | Current Status | Source | Issue |
|---------------|----------------|--------|-------|
| `camera_trap_data_cleaned.csv` | ✅ Available | — | — |
| **Elevation** | ⚠️ **Proxy used** | `latitude * 100` | ❌ Must use DEM |
| **Habitat type** | ❌ Missing | — | ❌ Must extract from LULC |

**Code currently uses:**
```r
data <- data %>%
  mutate(
    elevation = latitude * 100,  # ❌ WRONG!
    elev_std = scale(elevation)[,1]
  )
```

**Additional Data Needed:**
| Covariate | Priority | Source |
|-----------|----------|--------|
| **Elevation (m)** | 🔴 Critical | `data/external/dem/` |
| **Habitat type** | 🔴 Critical | `data/external/Land Use Land Cover 2020/` |
| **Distance to road** | 🟡 Important | `data/external/road_network_bhutan/` |
| **Distance to water** | 🟡 Important | `data/external/rivers_streams/` |

**Status:** 🔴 **Blocked** — needs elevation + habitat covariates

---

### Phase 4: Advanced Community Models (JSDM)

**File:** `phase4_advanced_community_models.r`

| Data Required | Current Status | Source | Issue |
|---------------|----------------|--------|-------|
| `camera_trap_data_cleaned.csv` | ✅ Available | — | — |
| **Elevation** | ⚠️ **Proxy used** | `latitude * 100` | ❌ Must use DEM |
| **Habitat type** | ❌ Missing | — | ❌ Must extract from LULC |
| **Bioclim variables** | ❌ Missing | — | ❌ Must extract from bioclim rasters |

**Code expects:**
```r
# JSDM covariates
colnames(XData) <- c("latitude", "longitude", "elevation", "habitat")
# ❌ habitat is missing!
```

**Additional Data Needed:**
| Covariate | Priority | Source |
|-----------|----------|--------|
| **Elevation (m)** | 🔴 Critical | `data/external/dem/` |
| **Land cover class** | 🔴 Critical | `data/external/Land Use Land Cover 2020/` |
| **BIO1 (Annual mean temp)** | 🟡 Important | `data/external/bio_clim_historical_Bhutan1986_2015/` |
| **BIO12 (Annual precipitation)** | 🟡 Important | Same as above |

**Status:** 🔴 **Blocked** — needs full covariate extraction

---

### Phase 5: Spatial Analysis & SDM

**File:** `phase5_spatial_analysis.r`

| Data Required | Current Status | Source | Issue |
|---------------|----------------|--------|-------|
| `camera_trap_data_cleaned.csv` | ✅ Available | — | — |
| **DEM raster** | ❌ Not loaded | `data/external/dem/` | ❌ Must load and extract |
| **Land cover raster** | ❌ Not loaded | `data/external/Land Use Land Cover 2020/` | ❌ Must load |
| **Distance to water raster** | ❌ Synthetic | Created in-script | ❌ Must use real data |
| **Road network** | ❌ Not loaded | `data/external/road_network_bhutan/` | ❌ Must load |

**Code currently creates synthetic rasters:**
```r
# ❌ This is FAKE data!
elevation_raster <- raster(xmn = xmin, xmx = xmax, ymn = ymin, ymx = ymax, ...)
elevation_values <- matrix(
  rep(seq(ymin, ymax, length.out = nrows), ncols) * 100,  # ❌ WRONG!
  ...
)

# ❌ Also fake:
temperature_raster <- elevation_raster
temp_values <- 25 - (values(elevation_raster) - min(...)) / 100

forest_cover_raster <- elevation_raster
forest_values <- pmax(0, 80 - (values(elevation_raster) - 2000) / 50 - ...)
```

**Additional Data Needed:**
| Data Type | Priority | Source |
|-----------|----------|--------|
| **DEM (30m)** | 🔴 Critical | `data/external/dem/` |
| **Land Cover (10-30m)** | 🔴 Critical | `data/external/Land Use Land Cover 2020/` |
| **Road network (vector)** | 🔴 Critical | `data/external/road_network_bhutan/` |
| **Rivers/streams (vector)** | 🟡 Important | `data/external/rivers_streams/` |
| **Bioclim rasters** | 🟡 Important | `data/external/bio_clim_historical_Bhutan1986_2015/` |

**Status:** 🔴 **Blocked** — needs all spatial layers extracted

---

### Phase 5: Integrated Analysis

**File:** `phase5_integrated_analysis.r`

| Data Required | Current Status | Source |
|---------------|----------------|--------|
| Outputs from Phase 2–4 | ⚠️ Depends on previous stages | `results/phase*/` |
| `camera_trap_data_cleaned.csv` | ✅ Available | — |

**Additional Data Needed:** Depends on upstream fixes

**Status:** ⚠️ **Blocked** — depends on Phase 3, 4 fixes

---

### Phase 6: Extended Analytics

**File:** `phase6_extended_analytics.R`

| Data Required | Current Status | Source |
|---------------|----------------|--------|
| `camera_trap_data_cleaned.csv` | ✅ Available | — |
| Optional: trait data | ❓ Optional | External trait database |

**Additional Data Needed:** ❌ **None** (trait data is optional)

**Status:** ✅ **Ready to run**

---

### Phase 7: Bayesian Workbench

**File:** `phase7_bayesian_workbench.R`

| Data Required | Current Status | Source |
|---------------|----------------|--------|
| `camera_trap_data_cleaned.csv` | ✅ Available | — |
| Columns: station, Species, DateTimeOriginal | ✅ All present | — |

**Additional Data Needed:** ❌ **None**

**Status:** ✅ **Ready to run**

---

### Phase 8: Operational Analytics

**File:** `phase8_operational_analytics.R`

| Data Required | Current Status | Source |
|---------------|----------------|--------|
| `camera_trap_data_cleaned.csv` | ✅ Available | — |
| Columns: station, Species, DateTimeOriginal, latitude, longitude | ✅ All present | — |

**Additional Data Needed:** ❌ **None**

**Status:** ✅ **Ready to run**

---

### BehaviorMap Early-Warning System

**File:** `BehaviorMap-Early-Warning System from Camera-Trap Data.R`

| Data Required | Current Status | Source |
|---------------|----------------|--------|
| `camera_trap_data_cleaned.csv` | ✅ Available | — |
| Columns: station, Species, DateTimeOriginal, latitude, longitude, delta.time.mins | ✅ All present | — |

**Additional Data Needed:** ❌ **None**

**Status:** ✅ **Ready to run**

---

### Tiger-Prey Risk Analysis

**File:** `TIGER–PREY RISK WINDOWS, TIME-TO-RETURN, VULNERABILITY.R`

| Data Required | Current Status | Source |
|---------------|----------------|--------|
| `camera_trap_data_cleaned.csv` | ✅ Available | — |
| Columns: station, species, DateTimeOriginal, latitude, longitude | ✅ All present | — |

**Additional Data Needed:** ❌ **None**

**Status:** ✅ **Ready to run**

---

### Tiger-Human Overlap Analysis

**File:** `TIGER–HUMAN OVERLAP AND NOCTURNALITY.R`

| Data Required | Current Status | Source |
|---------------|----------------|--------|
| `camera_trap_data_cleaned.csv` | ✅ Available | — |
| Columns: station, species, DateTimeOriginal, latitude, longitude | ✅ All present | — |

**Note:** Script has commented-out code for environmental covariates:
```r
# env_data <- read.csv("station_environment_covariates.csv")
# ^ This line is commented out — not currently used
```

**Additional Data Needed:** ❌ **None** (for basic analysis)

**Status:** ✅ **Ready to run**

---

## Summary: Data Blocking Status

### ✅ Ready to Run (No Additional Data)

| Script | Paper | Status |
|--------|-------|--------|
| Phase 2: Exploratory Analysis | — | ✅ |
| Phase 3: Activity Temporal Models | Paper 2 (partial) | ✅ |
| Phase 6: Extended Analytics | — | ✅ |
| Phase 7: Bayesian Workbench | Paper 9 | ✅ |
| Phase 8: Operational Analytics | Paper 8 | ✅ |
| BehaviorMap Early-Warning | Paper 2 | ✅ |
| Tiger-Prey Risk Analysis | Paper 3 | ✅ |
| Tiger-Human Overlap | Paper 4 | ✅ |

**Total:** 8 of 13 scripts ready (62%)

---

### 🔴 Blocked (Need Covariate Extraction)

| Script | Missing Data | Blocks Paper |
|--------|--------------|--------------|
| Phase 3: Occupancy Models | Elevation from DEM | Paper 1 |
| Phase 4: Multi-Species Occupancy | Elevation + Habitat | Paper 5 |
| Phase 4: Advanced Community (JSDM) | Elevation + Land Cover + Bioclim | Paper 5 |
| Phase 5: Spatial Analysis | DEM + LULC + Roads + Water | Paper 6 |
| Phase 5: Integrated Analysis | Depends on Phase 3–4 | Paper 6 |

**Total:** 5 of 13 scripts blocked (38%)

---

## Critical Code Changes Required

### 1. Replace Elevation Proxy (All Phase 3–5 Scripts)

**Current (WRONG):**
```r
data %>%
  mutate(elevation = first(latitude) * 100)  # ❌
```

**After covariate extraction:**
```r
# Load covariates
covariates <- read.csv("data/interim/station_covariates.csv")

# Merge with detection data
data <- data %>%
  left_join(covariates, by = "station") %>%
  mutate(elev_std = scale(elevation_m)[,1])  # ✅ Real elevation
```

### 2. Add Habitat/Land Cover (Phase 4, 5)

**After covariate extraction:**
```r
data <- data %>%
  left_join(covariates, by = "station") %>%
  mutate(
    forest_binary = ifelse(land_cover_class %in% c(1,2,3,4,5), 1, 0),
    land_cover_factor = factor(land_cover_class)
  )
```

### 3. Load Real Rasters (Phase 5)

**Current (FAKE):**
```r
elevation_raster <- raster(...)  # ❌ Synthetic
values(elevation_raster) <- ...  # ❌ Made-up values
```

**After covariate extraction:**
```r
library(terra)

# Load real DEM
dem <- rast("data/external/dem/your_dem_file.tif")

# Load real land cover
lulc <- rast("data/external/Land Use Land Cover 2020/your_lulc_file.tif")

# Extract to stations
stations_sf <- st_as_sf(data, coords = c("longitude", "latitude"), crs = 4326)
data$elevation_m <- terra::extract(dem, vect(stations_sf))[,2]
data$land_cover_class <- terra::extract(lulc, vect(stations_sf))[,2]
```

---

## Action Plan

### Step 1: Run Covariate Extraction (CRITICAL)

```bash
Rscript tools/extract_covariates.R
```

**This will create:**
- `data/interim/station_covariates.csv` — All environmental covariates
- Elevation, slope, aspect, TRI, TPI
- Land cover class
- Distance to roads, water, buildings
- Bioclim variables (19 layers)

### Step 2. Update Analysis Scripts

**Files to modify:**
1. `phase3_occupancy_models.R` — Replace elevation proxy
2. `phase4_multi_species_occupancy.r` — Add elevation + habitat
3. `phase4_advanced_community_models.r` — Add full covariate set
4. `phase5_spatial_analysis.r` — Load real rasters

**Change pattern:**
```r
# OLD (remove):
elevation = latitude * 100

# NEW (add):
covariates <- read.csv("data/interim/station_covariates.csv")
data <- left_join(data, covariates, by = "station")
```

### Step 3. Run Full Pipeline

```bash
Rscript run_all.R
```

---

## Data Dependency Graph

```
camera_trap_data_cleaned.csv (✅ Available)
│
├─► Phase 2: EDA (✅ Ready)
│
├─► Phase 3: Occupancy (⚠️ Needs elevation)
│   └─► Paper 1: Occupancy (⚠️ Conditional)
│
├─► Phase 3: Activity (✅ Ready)
│   └─► Paper 2: BehaviorMap (✅ Ready)
│
├─► Phase 4: Multi-Species (⚠️ Needs elevation + habitat)
│   └─► Paper 5: JSDM (⚠️ Blocked)
│
├─► Phase 4: Community (⚠️ Needs full covariates)
│   └─► Paper 5: Community (⚠️ Blocked)
│
├─► Phase 5: Spatial (⚠️ Needs DEM + LULC rasters)
│   └─► Paper 6: SDM (⚠️ Blocked)
│
├─► Phase 6: Extended (✅ Ready)
│
├─► Phase 7: Bayesian (✅ Ready)
│   └─► Paper 9: Bayesian (✅ Ready)
│
├─► Phase 8: Operational (✅ Ready)
│   └─► Paper 8: Operational (✅ Ready)
│
├─► BehaviorMap (✅ Ready)
│   └─► Paper 2: BEWS (✅ Ready)
│
├─► Tiger-Prey (✅ Ready)
│   └─► Paper 3: Tiger-Prey (✅ Ready)
│
└─► Tiger-Human (✅ Ready)
    └─► Paper 4: Tiger-Human (✅ Ready)
```

---

## Final Verdict

### What's Missing

| Data Type | Scripts Affected | Fix |
|-----------|------------------|-----|
| **Real elevation** (from DEM) | Phase 3, 4, 5 | Run `tools/extract_covariates.R` |
| **Land cover class** | Phase 4, 5 | Run `tools/extract_covariates.R` |
| **Distance to roads/water** | Phase 4, 5 | Run `tools/extract_covariates.R` |
| **Bioclim variables** | Phase 5 | Run `tools/extract_covariates.R` |

### What's NOT Missing

- ✅ Core detection data (18,350 rows)
- ✅ Station coordinates (149 stations)
- ✅ Temporal coverage (350 days)
- ✅ Species identifications
- ✅ External spatial layers (all 9 available)

### One Command to Fix Most Issues

```bash
Rscript tools/extract_covariates.R
```

**After running this, 4 of 5 blocked scripts become ready.**

---

**Recommendation:** Run covariate extraction FIRST, then update the 4 affected scripts to use real covariates instead of proxies.
