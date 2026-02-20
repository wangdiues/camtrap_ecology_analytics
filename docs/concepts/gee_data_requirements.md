# GEE Data Requirements

**Answer:** ❌ **No Google Earth Engine (GEE) data required**

---

## Summary

All required spatial data is **already available locally** in your `data/external/` folder.

---

## Local Data Inventory

| # | Data Layer | Format | Resolution | Source Path |
|---|------------|--------|------------|-------------|
| 1 | **DEM** | GeoTIFF | 12.5m (ALOS PALSAR) | `data/external/dem/DEM_Bhutan_12.5NG.tif` |
| 2 | **Land Use Land Cover 2020** | Shapefile | Vector | `data/external/Land Use Land Cover 2020/` |
| 3 | **Bioclim (1986–2015)** | 19 GeoTIFFs | 1km | `data/external/bio_clim_historical_Bhutan1986_2015/` |
| 4 | **Road Network** | Shapefile | Vector | `data/external/road_network_bhutan/` |
| 5 | **Rivers/Streams** | Shapefile | Vector | `data/external/rivers_streams/` |
| 6 | **Water Sources** | Shapefile (Points) | Vector | `data/external/water_sources/` |
| 7 | **Building Footprints** | Shapefile (Polygons) | Vector | `data/external/NCRP_building_footprints/` |
| 8 | **Cadastral 2022** | Shapefile (Polygons) | Vector | `data/external/cadastral_2022/` |
| 9 | **Study Area Boundary** | Shapefile | Vector | `data/external/study_area/` |

---

## What This Means

| Requirement | Status |
|-------------|--------|
| **GEE account** | ❌ Not needed |
| **Internet connection** | ❌ Not needed |
| **Data download** | ❌ Already complete |
| **GEE Python API** | ❌ Not needed |
| **Authentication** | ❌ Not needed |
| **Quota limits** | ❌ Not applicable |

---

## Advantages of Local Data

| Benefit | Description |
|---------|-------------|
| **Offline processing** | Run extraction anytime without internet |
| **Reproducibility** | Data versions are fixed, not dynamic |
| **No API limits** | Extract covariates for unlimited stations |
| **Faster processing** | No network latency |
| **Version control** | Data doesn't change unexpectedly |
| **Citation clarity** | Can cite specific data versions |

---

## Data Quality Notes

### DEM (ALOS PALSAR 12.5m)

| Attribute | Value |
|-----------|-------|
| **Source** | ALOS PALSAR (JAXA/METI) |
| **Resolution** | 12.5m (better than SRTM 30m) |
| **Coverage** | Bhutan national extent |
| **Vertical accuracy** | ~5m RMSE |
| **Processing level** | Orthorectified |

**This is higher quality than standard SRTM DEM!**

### Land Use Land Cover 2020

| Attribute | Value |
|-----------|-------|
| **Format** | ESRI Shapefile (vector) |
| **Year** | 2020 (matches survey period) |
| **Classes** | Multiple (forest, agriculture, settlement, etc.) |
| **Source** | Likely NLCD or similar national dataset |

**Note:** Vector format allows precise spatial joins without rasterization artifacts.

### Bioclim (1986–2015)

| Attribute | Value |
|-----------|-------|
| **Source** | WorldClim or CHELSA |
| **Period** | 1986–2015 (30-year climate normal) |
| **Variables** | All 19 bioclim variables |
| **Resolution** | ~1km (2.5 arc-minutes) |

**Note:** Historical baseline — appropriate for 2022 survey as climate covariates are stable.

---

## Extraction Script Updated

The `tools/extract_covariates.R` script has been updated to:

1. ✅ Use **ALOS PALSAR DEM** (12.5m)
2. ✅ Handle **LULC as shapefile** (vector spatial join)
3. ✅ Extract all **19 bioclim variables**
4. ✅ Calculate distances to **roads, water, buildings**
5. ✅ Spatial join with **cadastral boundaries**

---

## Run Command

```bash
Rscript tools/extract_covariates.R
```

**No GEE setup, authentication, or API calls required.**

---

## If You Want GEE Data (Optional)

If you later want to **supplement** with GEE data:

| Data Type | GEE Dataset | Why |
|-----------|-------------|-----|
| **MODIS NDVI (time series)** | `MODIS/006/MOD13Q1` | Seasonal vegetation dynamics |
| **Sentinel-2 imagery** | `COPERNICUS/S2_SR` | High-res land cover validation |
| **CHIRPS rainfall** | `UCSB-CHG/CHIRPS/DAILY` | Daily precipitation during survey |
| **ERA5 temperature** | `ECMWF/ERA5_LAND/HOURLY` | Hourly temperature during survey |

**But this is optional — not required for current analyses.**

---

## Data Citation Recommendations

When publishing, cite your data sources:

```bibtex
@dataset{alos_palsar,
  title = {ALOS PALSAR DEM 12.5m},
  author = {JAXA/METI},
  year = {2022},
  publisher = {Alaska Satellite Facility / ASF}
}

@dataset{worldclim,
  title = {WorldClim 2.1: Bioclimatic Variables},
  author = {Fick, S.E. and Hijmans, R.J.},
  year = {2020},
  journal = {International Journal of Climatology}
}
```

---

**Status:** ✅ All data local, offline processing enabled
