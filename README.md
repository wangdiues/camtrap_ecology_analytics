# camtrap_ecology_analytics

[![CI](https://github.com/wangdiues/camtrap_ecology_analytics/actions/workflows/ci.yml/badge.svg)](https://github.com/wangdiues/camtrap_ecology_analytics/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

Camera-trap ecology analysis workflow for south-central Bhutan. The repository contains the full data-processing pipeline, ecological analyses, generated figures and tables, and manuscript assets used to prepare publication outputs.

## Purpose

This project takes camera-trap detections from raw metadata and derived canonical records through:

1. cleaning and validation
2. exploratory summaries
3. occupancy and temporal analyses
4. community and spatial analyses
5. tiger-prey and tiger-human behavioural analyses
6. synthesis products for manuscripts and conservation prioritization

The executable pipeline is anchored in the existing numbered project directories.

## Directory Structure

### Canonical execution layout

- `01_config/`: pipeline configuration and schemas
- `02_data/`: raw, interim, processed, and audit data products
- `03_src/`: R/Python source code and `targets` pipeline definition
- `04_tests/`: testthat and validation scripts
- `05_tools/`: reproducibility, audit, bootstrap, and diagnostic utilities
- `06_docs/`: detailed project documentation
- `07_reports/`: inventories, audits, and manuscript planning/reporting files
- `08_results/`: canonical analysis outputs written by the pipeline

## Required Software

- R 4.4.x
- Python 3.13 or compatible environment for optional Python utilities
- `renv` for repo-local R package restoration
- Pandoc for manuscript conversion
- optional: Docker / Docker Compose
- optional: Google Earth Engine Python dependencies for `16_extract_gee_covariates.py`

## Setup

Run from repository root:

```powershell
Rscript -e "install.packages('renv', repos='https://cloud.r-project.org')"
Rscript -e "renv::consent(TRUE); renv::init(bare=TRUE)"
Rscript -e "renv::settings$use.cache(FALSE); renv::restore(prompt=FALSE)"
pip install -r requirements.txt
```

## Reproducible Run Order

1. Validate the environment:

```powershell
make preflight
```

2. If needed, rebuild the canonical interim inputs from raw metadata:

```powershell
Rscript 05_tools/00_permanent/10_build_interim_data.R
Rscript 05_tools/00_permanent/23_extract_dem_elevation.R
Rscript 05_tools/00_permanent/24_extract_bioclim_covariates.R
```

3. Run the full analysis pipeline:

```powershell
make pipeline
```

4. Rebuild inventories:

```powershell
make inventory
```

5. Optional reproducibility checks:

```powershell
make test
make determinism-quick STAGE=phase3
```

## Pipeline Entrypoints

- `run_all.R`: full `targets` pipeline
- `run_stage.R <stage>`: run one stage
- `run_covariates.R`: external covariate extraction wrapper
- `run_all.R`: full `targets` pipeline
- `run_stage.R <stage>`: run one stage
- `run_covariates.R`: external covariate extraction wrapper

Supported stages: `clean_validate`, `covariates`, `phase2`, `phase3`, `phase4`, `phase5`, `behaviormap`, `tiger_prey`, `tiger_human`, `extensions`, `bayesian`, `operational`, `community_ecology`, `spatial_disturbance`, `temporal_behaviour`, `community_structure`, `synthesis`, `advanced_models`, `mark_recapture`.

## Where Outputs Live

- Canonical pipeline outputs: `08_results/`
- Mirrored figures for co-authors: `results/figures/`
- Mirrored tables for co-authors: `results/tables/`
- Manuscript plans and working drafts: `07_reports/manuscript/`
- Mirrored manuscript working directory: `manuscript/`

Key documentation:

- [PIPELINE_OVERVIEW.md](PIPELINE_OVERVIEW.md)
- [RESULTS_INVENTORY.md](RESULTS_INVENTORY.md)
- [runbook.md](06_docs/runbook.md)
- [data_dictionary.md](06_docs/data_dictionary.md)

## Reproducibility Notes

- Output paths are configured in `01_config/config.yml`.
- The `targets` pipeline is defined in `03_src/03_pipelines/_targets.R`.
- Use repo-local `renv`; do not rely on global package state.
- Do not use nested `future::plan(multisession)` inside stage scripts; `crew` already manages stage-level execution.
- Raw image directories under `02_data/04_raw/images/` are treated as immutable field assets.

## Docker

```bash
docker build -t camtrap_ecology_analytics:latest .
docker compose up
```

## Data Access

See [data_availability_statement.md](06_docs/data_availability_statement.md) for archive and access language.
