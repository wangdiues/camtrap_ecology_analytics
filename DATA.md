# Data Overview

Raw data and pipeline outputs are **not included in this repository**. They are archived
separately (see `RELEASE.md` for the Zenodo deposit workflow).

## Data Types Used

### Camera-trap detections (`02_data/04_raw/`)
- **Camera trap records**: ~400,726 images across 149 stations, South-Central Bhutan (2022 survey)
- **Station metadata**: GPS coordinates, trap-nights, elevation, deployment dates (CSV)
- **Species lookup table**: normalised species name mapping, 237 entries (CSV)

### Spatial / Environmental (`02_data/01_external/`)
| Layer | Format | Description |
|-------|--------|-------------|
| `spatial_data.gpkg` | GeoPackage | Consolidated spatial layers (all 8 shapefiles below) |
| `building_footprints` | Shapefile | Human settlement footprints |
| `cadastral_2022` | Shapefile | Land cadastral boundaries (2022) |
| `lulc_2020` | Shapefile | Land-use / land-cover classification (2020) |
| `major_rivers` | Shapefile | Major river network |
| `streams` | Shapefile | Stream network |
| `road_network` | Shapefile | Road network |
| `study_area` | Shapefile | AOI boundary — South-Central Bhutan |
| `water_sources` | Shapefile | Water source points |
| `dem_bhutan.tif` | GeoTIFF | Digital Elevation Model (DEM), 30 m resolution |
| WorldClim bioclim | Raster (19 bands) | Bio1/Bio12/Bio15 climate variables, 250 m (DRUKREF 03) |

### Interim / Processed (`02_data/02_interim/`)
| File | Description |
|------|-------------|
| `camera_trap_data_canonical.csv` | Cleaned, deduplicated detection records |
| `station_elevation.csv` | DEM-extracted elevation for 149 stations (64–2552 m) |
| `station_bioclim.csv` | WorldClim bio-variables per station (147/149; 2 imputed) |
| `covariates/camera_trap_with_covariates.csv` | Station-level covariate table |
| `detection_histories/` | Per-species occupancy detection matrices (RDS) |
| `species_lookup.csv` | Normalised species name mapping |

### Pipeline Outputs (`08_results/`)
Pipeline outputs (PNGs, CSVs, RDS) are fully reproducible by running `make pipeline`
or `run_all.R`. See `07_reports/output_inventory.md` for the complete file inventory
(263 files across 15 stages).

## Access

Raw spatial data and camera-trap images are available from the corresponding author
on reasonable request. Processed outputs are archived on Zenodo
(see `06_docs/archival_plan.md` and `06_docs/data_availability_statement.md`).

## Reproduce All Outputs

```bash
# Install R dependencies
Rscript -e "renv::restore()"

# Run full pipeline (~20 min on 8 cores)
make pipeline
# or
Rscript run_all.R
```

See `README.md` for full setup instructions.
