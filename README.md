# camtrap_ecology_analytics

[![CI](https://github.com/wangdiues/camtrap_ecology_analytics/actions/workflows/ci.yml/badge.svg)](https://github.com/wangdiues/camtrap_ecology_analytics/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

Camera-trap ecology analytics workflow for South-Central Bhutan.

This repository processes camera-trap detections into cleaned datasets, runs phased ecological analyses, and generates outputs for BehaviorMap and tiger-focused studies.

## Current Workflow

The canonical pipeline is orchestrated with `targets`:

1. Clean and validate records
2. Exploratory analysis and summaries
3. Occupancy and temporal models
4. Community analyses
5. Spatial and integrated analyses
6. BehaviorMap indicators
7. Tiger-prey and tiger-human analyses
8. Extended analytics and priority ranking
9. Bayesian workbench and capability mapping
10. Operational analytics (quality gates, network, uncertainty inventory, alerts)

## Repository Layout

- `01_config/`: project configuration
- `02_data/`: raw and intermediate data
- `03_src/`: source code
  - `01_R/`: modular stage runners
  - `02_analysis_scripts/`: stage analysis scripts executed by the stage runner
  - `03_pipelines/`: `targets` pipeline entrypoint
- `04_tests/`: validation and smoke tests
- `05_tools/`: utility scripts
  - `00_permanent/`: core tools (validate, fix, build data)
  - `01_bootstrap/`: one-time setup scripts
  - `02_diagnostic/`: debugging scripts
  - `03_workarounds/`: temporary pipeline bypasses
  - `04_inspection/`: interactive result viewers
- `06_docs/`: architecture and runbook
- `07_reports/`: generated reports
- `08_results/`: generated outputs

## Quick Start

1. Install dependencies into this repository (repo-local library):

```powershell
Rscript -e "install.packages('renv', repos='https://cloud.r-project.org')"
Rscript -e "renv::consent(TRUE); renv::init(bare=TRUE)"
Rscript -e "renv::settings$use.cache(FALSE); renv::restore(prompt=FALSE)"
```

2. Run all stages:

```powershell
Rscript run_all.R
```

3. Run one stage:

```powershell
Rscript run_stage.R phase3
```

4. Extract external spatial covariates (station + event join):

```powershell
Rscript run_covariates.R
```

5. Extract time-varying covariates from Google Earth Engine (study-area only):

```powershell
pip install earthengine-api geopandas pandas
earthengine authenticate
python 03_src/02_analysis_scripts/16_extract_gee_covariates.py ^
  --stations-csv 02_data/04_raw/station_metadata/camera_trap_data_cleaned.csv ^
  --study-area 02_data/01_external/study_area/South_Central_Bhutan.shp ^
  --start-date 2022-01-01 ^
  --end-date 2022-12-31 ^
  --outdir 02_data/02_interim/gee_covariates
```

6. Finalize lockfile after dependency resolution:

```powershell
Rscript 05_tools/00_permanent/12_finalize_lockfile.R
```

7. Verify deterministic rebuild (optional; requires ~2× pipeline runtime):

```powershell
Rscript 05_tools/00_permanent/15_verify_determinism.R
```

Supported stage names: `clean_validate`, `covariates`, `phase2`, `phase3`, `phase4`, `phase5`, `behaviormap`, `tiger_prey`, `tiger_human`, `extensions`, `bayesian`, `operational`, `community_ecology`, `spatial_disturbance`, `temporal_behaviour`, `community_structure`, `synthesis`, `advanced_models`, `mark_recapture`.

## Expected Outputs

| Stage | Figures | Tables | Models | Key output |
|---|---|---|---|---|
| `clean_validate` | — | 2 CSVs | — | `drop_log.csv`, detection histories |
| `phase2` → `exploratory/` | 22 PNGs | 8 CSVs | — | Species summaries, accumulation curves |
| `phase3` → `occupancy_activity/` | 84 PNGs | 24 CSVs | — | Occupancy estimates, activity overlaps |
| `phase4` → `community_models/` | 6 PNGs | 9 CSVs | 1 RDS | Community networks, priority scores |
| `phase5` → `spatial_analysis/` | 8 PNGs | 9 CSVs | 1 RDS | Spatial models, vulnerability index |
| `behaviormap` | — | 1 CSV | — | `behaviormap_station_metrics.csv` |
| `tiger_prey` | 1 PNG | 6 CSVs | — | Risk windows, prey sequences |
| `tiger_human` | 2 PNGs | 2 CSVs | — | Tiger-human overlap, nocturnality |
| `extensions` | — | 10 CSVs | — | Priority ranking, extended analytics |
| `bayesian` | — | 4 CSVs | — | Beta-binomial posteriors, sensitivity |
| `operational` | — | 5 CSVs | — | Quality gates, alerts, uncertainty |
| `community_ecology` | 13 PNGs | 7 CSVs | — | RAI heatmap, accumulation, overlap, **climate gradient** |
| `spatial_disturbance` | 7 PNGs | 5 CSVs | — | Water distance, road crossings |
| `temporal_behaviour` | 4 PNGs | 4 CSVs | — | Diel shifts, moon phase, monsoon |
| `community_structure` | 5 PNGs | 5 CSVs | — | NMDS (bio1/bio12 envfit\*\*\*), co-occurrence, KDE |
| `synthesis` | 7 PNGs | 8 CSVs | — | Master table, conservation priority |
| `advanced_models` | 7 PNGs | 8 CSVs | — | N-mixture, Moran's I, SAC |
| `mark_recapture` | — | 2 CSVs | 1 RDS | SECR density estimates |

Run `Rscript 05_tools/00_permanent/08_build_output_inventory.R` to regenerate a full inventory at `07_reports/output_inventory.md`.

## Raw Data Naming Conventions

Raw image directory names in `02_data/04_raw/images/` reflect original field naming and are treated as immutable per data governance policy. A naming governance script (`05_tools/00_permanent/06_rename_raw_dirs.ps1`) is available for user-initiated cleanup. It is idempotent and logs all renames to `07_reports/audit/`.

## Notes

- The modular runners in `03_src/01_R/` currently orchestrate stage analyses from `03_src/02_analysis_scripts/`.
- Output locations and script paths are configured in `01_config/config.yml`.
- Bayesian course integration docs: `06_docs/bayesian_modeling_ecology_course.md`.
- Project guideline integration docs: `06_docs/camera_trap_project_guideline.md`.
- Local dependency install policy: use `renv` with `use.cache(FALSE)` so packages stay inside this repo.
- Do **not** use `plan(multisession)` inside analysis scripts — `crew` already provides stage-level parallelism; nested workers hang on Windows.

## Docker

```bash
docker build -t camtrap_ecology_analytics:latest .
docker compose up
```

To add new data while running in Docker:
1. Copy data to `02_data/` on host (not inside container)
2. Restart container: `docker compose down && docker compose up`

## Data Access

For data access requests, contact:
- **Primary:** Wangdi
- **Data use agreement:** Required for commercial use
- See `06_docs/data_availability_statement.md` for full details
