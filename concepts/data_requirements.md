# Data Requirements

**Project:** camtrap_ecology_analytics  
**Study Area:** South-Central Bhutan  
**Data Period:** January – December 2022  
**Last Updated:** 2026-02-19

---

## Current Data Status

| Metric | Value | Status |
|--------|-------|--------|
| **Total Detections** | 18,350 | ✅ Sufficient |
| **Camera Stations** | 149 | ✅ Excellent |
| **Survey Duration** | ~350 days (full year) | ✅ Complete |
| **Species Taxa** | 150+ categories | ✅ Rich |
| **Tiger Detections** | 183 | ⚠️ Low (but analyzable) |
| **Key Prey (Sambar)** | 2,932 | ✅ Excellent |
| **Key Prey (Barking Deer)** | 3,168 | ✅ Excellent |
| **Key Prey (Gaur)** | 2,549 | ✅ Excellent |
| **Human Detections** | 1,356 | ✅ Sufficient |

---

## Input Data Requirements by Analysis

### Stage 1: Clean & Validate

| Requirement | Minimum | Current | Status |
|-------------|---------|---------|--------|
| Raw records CSV | ≥1,000 rows | 18,350 | ✅ |
| Station metadata (lat/lon) | 100% complete | ~100% | ✅ |
| DateTimeOriginal field | ≥95% parseable | ~100% | ✅ |
| Species names | Standardizable | Yes | ✅ |

**Input Files:**
- `data/raw/station_metadata/combined_station_records.csv` (raw)
- `data/raw/station_metadata/station_metadata.xlsx` (station coords)

**Output:**
- `data/raw/station_metadata/camera_trap_data_cleaned.csv`

---

### Stage 2: Exploratory Analysis

| Requirement | Minimum | Current | Status |
|-------------|---------|---------|--------|
| Species with ≥20 detections | 10+ species | 50+ species | ✅ |
| Stations with ≥10 detections | 20+ stations | 149 stations | ✅ |
| Temporal coverage | ≥3 months | 12 months | ✅ |

**No additional data needed** — uses cleaned dataset.

---

### Stage 3: Occupancy Models (Paper 1)

| Requirement | Minimum | Current | Status |
|-------------|---------|---------|--------|
| **Target species detections** | ≥500 (ideal), ≥100 (minimum) | | |
| Tiger | 500 | 183 | ⚠️ **Low** |
| Barking Deer | 500 | 3,168 | ✅ |
| Sambar Deer | 500 | 2,932 | ✅ |
| Gaur | 500 | 2,549 | ✅ |
| Wild Pig | 500 | 833 | ✅ |
| Elephant | 500 | 1,583 | ✅ |
| **Stations** | ≥30 | 149 | ✅ |
| **Occasions (weekly)** | ≥8 | ~52 | ✅ |

**Recommendation for Tiger:**
- Use **bi-weekly** or **monthly** occasions instead of weekly to increase detection probability per occasion
- Consider **multi-season occupancy** if data spans multiple years
- Alternative: Use **Bayesian occupancy** (Stage 9) which handles sparse data better

---

### Stage 3: Temporal/Activity Analysis

| Requirement | Minimum | Current | Status |
|-------------|---------|---------|--------|
| Species with ≥100 detections | 5+ species | 10+ species | ✅ |
| Time-of-day coverage | 24-hour | Yes | ✅ |

**Suitable Species:**
- Tiger (183) ✅
- All major prey species ✅
- Human (1,356) ✅

---

### Stage 4: Community Models (JSDM)

| Requirement | Minimum | Current | Status |
|-------------|---------|---------|--------|
| Species with ≥50 detections | 15+ species | 25+ species | ✅ |
| Stations | ≥50 | 149 | ✅ |
| Environmental covariates | 3+ variables | lat, lon, elevation proxy | ⚠️ **Limited** |

**Data Gap:**
- Need **elevation** (meters) for each station
- Need **habitat type** (forest, grassland, mixed)
- Need **distance to water** or **distance to settlement**

**Recommendation:**
```r
# Add to station_metadata.xlsx:
# - elevation_m
# - habitat_type (categorical)
# - dist_water_km
# - dist_settlement_km
```

---

### Stage 5: Spatial Analysis & SDMs

| Requirement | Minimum | Current | Status |
|-------------|---------|---------|--------|
| Station coordinates | ±10m accuracy | GPS coords | ✅ |
| Stations for spatial model | ≥50 | 149 | ✅ |
| **Raster covariates** | See below | ❓ **Missing** |

**Required Raster Layers (for SDMs):**
| Layer | Resolution | Source |
|-------|------------|--------|
| Elevation (DEM) | 30m | SRTM / ASTER |
| Slope | 30m | Derived from DEM |
| Aspect | 30m | Derived from DEM |
| Land Cover | 10–30m | ESA WorldCover / Sentinel-2 |
| NDVI | 250m | MODIS |
| Distance to Water | 30m | Derived (HydroSHEDS) |
| Distance to Roads | 30m | Derived (OpenStreetMap) |
| Distance to Settlements | 30m | Derived (OpenStreetMap) |
| Bioclim variables | 1km | WorldClim 2.1 |

**Action Required:**
- Download rasters for study area extent
- Extract values to each camera station
- Add as covariates in `station_metadata.xlsx`

---

### Stage 6: BehaviorMap Early-Warning (Paper 2)

| Requirement | Minimum | Current | Status |
|-------------|---------|---------|--------|
| Predator detections | ≥50 | Tiger: 183, Leopard: 205 | ✅ |
| Prey detections | ≥200 per species | 3 species >2000 | ✅ |
| Elephant detections | ≥50 (optional) | 1,583 | ✅ |
| Human detections | ≥100 | 1,356 | ✅ |
| Temporal resolution | Hourly | Yes | ✅ |

**Status:** ✅ **All requirements met**

---

### Stage 7: Tiger-Prey Risk Windows (Paper 3)

| Requirement | Minimum | Current | Status |
|-------------|---------|---------|--------|
| Tiger detections | ≥100 | 183 | ✅ |
| Prey species (≥200 detections each) | 2+ species | 4 species | ✅ |
| Temporal precision | Hour:Min:Sec | Yes | ✅ |

**Prey Species Available:**
| Species | Detections | Status |
|---------|------------|--------|
| Barking Deer | 3,168 | ✅ |
| Sambar Deer | 2,932 | ✅ |
| Gaur | 2,549 | ✅ |
| Wild Pig | 833 | ✅ |
| Elephant | 1,583 | ✅ |

**Status:** ✅ **All requirements met**

---

### Stage 8: Tiger-Human Overlap (Paper 4)

| Requirement | Minimum | Current | Status |
|-------------|---------|---------|--------|
| Tiger detections | ≥100 | 183 | ✅ |
| Human detections | ≥200 | 1,356 | ✅ |
| Temporal precision | Hour:Min:Sec | Yes | ✅ |

**Human Categories Available:**
- Human (1,356)
- Vehicle (110)
- Cattle (310)
- Dog (14)

**Status:** ✅ **All requirements met**

---

### Stage 9: Bayesian Workbench

| Requirement | Minimum | Current | Status |
|-------------|---------|---------|--------|
| Species for analysis | 5+ | 6+ target species | ✅ |
| Monthly coverage | ≥6 months | 12 months | ✅ |
| Stations | ≥20 | 149 | ✅ |

**Status:** ✅ **All requirements met**

---

### Stage 10: Operational Analytics

| Requirement | Minimum | Current | Status |
|-------------|---------|---------|--------|
| Total detections | ≥5,000 | 18,350 | ✅ |
| Species with ≥100 detections | 5+ | 10+ | ✅ |
| Valid coordinates | ≥95% | ~100% | ✅ |

**Status:** ✅ **All requirements met**

---

## Data Quality Issues Identified

### 1. Species Name Inconsistencies

**Issue:** 150+ species categories with many spelling variations

**Examples:**
```
"Barking Deer" vs "Barking deer" vs "BARKING DEER"
"Sambar Deer" vs "Sambar" vs "Samber Deer"
"Wild Pig" vs "Wild pig" vs "Wild Boar"
"Tiger" (consistent) ✅
```

**Current Fix:** `ct_standardize_species()` function maps ~20 common variants

**Recommendation:** Expand mapping to cover all 150+ variants before final run

---

### 2. Tiger Detection Count (Low for Occupancy)

**Issue:** 183 tiger detections may be insufficient for weekly-occasion occupancy

**Solutions:**
1. Use **monthly occasions** instead of weekly (increases p per occasion)
2. Use **Bayesian occupancy** (Stage 9) with informative priors
3. Combine with **spatial occupancy** (Stage 5) which borrows strength across space
4. Report as **pilot study** with power analysis

---

### 3. Missing Environmental Covariates

**Issue:** Only lat/lon available; no elevation, habitat, or anthropogenic covariates

**Required Additions:**
| Covariate | Priority | Source |
|-----------|----------|--------|
| Elevation (m) | High | SRTM 30m |
| Habitat type | High | Field data / land cover |
| Distance to water | Medium | HydroSHEDS |
| Distance to roads | Medium | OpenStreetMap |
| Distance to settlements | Medium | OpenStreetMap |
| NDVI | Low | MODIS |

---

### 4. Station Metadata Gaps

**Current Files:**
- `station_metadata.xlsx` — primary coords
- `station_metadata_refined.xlsx` — possibly updated version

**Action:**
- Verify which file is canonical
- Ensure all 149 stations have complete metadata
- Add `setup_date` and `retrieval_date` for effort calculation

---

## Data Sufficiency Summary

| Analysis | Status | Notes |
|----------|--------|-------|
| **Occupancy (Paper 1)** | ⚠️ Conditional | Tiger detections low; use monthly occasions |
| **BehaviorMap (Paper 2)** | ✅ Ready | All requirements met |
| **Tiger-Prey (Paper 3)** | ✅ Ready | All requirements met |
| **Tiger-Human (Paper 4)** | ✅ Ready | All requirements met |
| **Community JSDM** | ✅ Ready | External covariates available — run `tools/extract_covariates.R` |
| **Spatial SDM** | ✅ Ready | External covariates available — run `tools/extract_covariates.R` |
| **Bayesian** | ✅ Ready | All requirements met |
| **Operational** | ✅ Ready | All requirements met |

---

## Immediate Actions Required

### Before Full Pipeline Run

- [ ] **Verify station metadata**: Confirm canonical file (`station_metadata_refined.xlsx`)
- [ ] **Expand species mapping**: Cover all 150+ name variants
- [ ] **Extract covariates**: Run `Rscript tools/extract_covariates.R`
- [ ] **Decide tiger occupancy strategy**: Monthly vs. Bayesian

### For Spatial Analyses (Paper 6)

- [x] **DEM available** — `data/external/dem/`
- [x] **Land cover available** — `data/external/Land Use Land Cover 2020/`
- [x] **Road network available** — `data/external/road_network_bhutan/`
- [x] **Rivers/streams available** — `data/external/rivers_streams/`
- [x] **Water sources available** — `data/external/water_sources/`
- [x] **Building footprints available** — `data/external/NCRP_building_footprints/`
- [ ] **Run extraction script**: `Rscript tools/extract_covariates.R`
- [ ] **Verify covariate output**: Check `data/interim/station_covariates.csv`

### For Community Models (Paper 5)

- [x] **Elevation** — Extract from DEM
- [x] **Land cover** — Extract from LULC 2020
- [ ] **Run extraction script**: `Rscript tools/extract_covariates.R`

---

## Data Archive Structure

```
data/
├── raw/
│   ├── images/                    # Original camera trap images (not in repo)
│   └── station_metadata/
│       ├── combined_station_records.csv   # Raw detection records (18,350 rows)
│       ├── station_metadata.xlsx          # Station coordinates
│       ├── station_metadata_refined.xlsx  # Updated version?
│       └── camera_trap_data_cleaned.csv   # Cleaned output
├── interim/                       # Intermediate processing outputs
└── processed/                     # Final analysis-ready datasets
```

---

## Data Access Notes

- **Images not stored in repo** — references via `Directory` and `FileName` columns
- **Cleaned data is portable** — all analyses run from `camera_trap_data_cleaned.csv`
- **Station metadata is critical** — ensure version control for `.xlsx` files

---

**Document Maintained By:** Pipeline Development Team  
**Next Review:** After environmental covariate extraction
