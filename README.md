# camtrap_ecology_analytics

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

- `config/`: project configuration
- `docs/`: architecture and runbook
- `src/analysis_scripts/`: stage analysis scripts executed by the stage runner
- `src/R/`: modular stage runners
- `src/pipelines/`: `targets` pipeline entrypoint
- `data/`: raw and intermediate data
- `results/`: generated outputs
- `tests/`: validation and smoke tests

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
python src/analysis_scripts/extract_gee_covariates.py ^
  --stations-csv data/raw/station_metadata/camera_trap_data_cleaned.csv ^
  --study-area data/external/study_area/South_Central_Bhutan.shp ^
  --start-date 2022-01-01 ^
  --end-date 2022-12-31 ^
  --outdir data/interim/gee_covariates
```

4. Finalize lockfile after dependency resolution:

```powershell
Rscript finalize_lockfile.R
```

Supported stage names: `clean_validate`, `phase2`, `phase3`, `phase4`, `phase5`, `behaviormap`, `tiger_prey`, `tiger_human`, `extensions`, `bayesian`, `operational`.

## Notes

- The modular runners in `src/R` currently orchestrate stage analyses from `src/analysis_scripts/`.
- Output locations and script paths are configured in `config/config.yml`.
- Bayesian course integration docs: `docs/bayesian_modeling_ecology_course.md`.
- Project guideline integration docs: `docs/camera_trap_project_guideline.md`.
- Local dependency install policy: use `renv` with `use.cache(FALSE)` so packages stay inside this repo.
