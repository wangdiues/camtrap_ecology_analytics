# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Camera-trap ecological analytics pipeline for South-Central Bhutan wildlife data. Processes raw camera-trap detections through phased analyses: data cleaning → exploratory analysis → occupancy/temporal models → community ecology → spatial analyses → tiger-specific studies → BehaviorMap early-warning indicators.

## Common Commands

### Run the Pipeline

```bash
# Full pipeline (all stages via targets)
Rscript run_all.R

# Single stage
Rscript run_stage.R <stage_name>

# Extract spatial covariates
Rscript run_covariates.R

# Snapshot dependencies after changes
Rscript finalize_lockfile.R
```

Valid stage names: `clean_validate`, `phase2`, `phase3`, `phase4`, `phase5`, `behaviormap`, `tiger_prey`, `tiger_human`, `extensions`, `bayesian`, `operational`

### Testing & Validation

```bash
# Run all tests
Rscript tests/testthat.R

# Run a single test file
Rscript -e "testthat::test_file('tests/test-data-contracts.R')"

# Repository integrity check
Rscript tools/validate_repo.R

# Smoke-test the targets pipeline manifest
Rscript -e "targets::tar_manifest(script='src/pipelines/_targets.R')"
```

### Environment Setup

```bash
Rscript -e "install.packages('renv', repos='https://cloud.r-project.org')"
Rscript -e "renv::consent(TRUE); renv::init(bare=TRUE)"
Rscript -e "renv::settings\$use.cache(FALSE); renv::restore(prompt=FALSE)"
```

### GEE Covariate Extraction (Python)

```bash
pip install earthengine-api geopandas pandas
earthengine authenticate
python src/analysis_scripts/extract_gee_covariates.py \
  --stations-csv data/raw/station_metadata/camera_trap_data_cleaned.csv \
  --study-area data/external/study_area/South_Central_Bhutan.shp \
  --start-date 2022-01-01 --end-date 2022-12-31 \
  --outdir data/interim/gee_covariates
```

## Architecture

### Pipeline Orchestration

The pipeline uses the **`targets`** R package (`src/pipelines/_targets.R`) for reproducible, dependency-tracked workflows. Stage names and target names are defined once in `src/R/stage_registry.R` and consumed by all entry points — this is the single source of truth for stage mappings.

Entry points (`run_all.R`, `run_stage.R`) call into `_targets.R`, which builds a DAG of stage targets. Each stage runs isolated R environments to prevent state pollution.

### Configuration

All stage-to-script mappings, file paths, and runtime options live in `config/config.yml`. Stages are keyed by name and list the analysis scripts to execute. `src/R/01_build_records.R` loads config and performs preflight validation.

### Stage Runner Pattern

Each stage has a numbered runner in `src/R/` (e.g., `04_phase2_eda.R`) that reads its script list from config and executes each script in `src/analysis_scripts/`. After execution, `relocate_stage_artifacts()` collects outputs into `results/{stage}/legacy_artifacts/`, preserving root files listed under `runtime.persist_root_files`.

### Data Flow

```
data/raw/           → clean_validate → data/raw/station_metadata/camera_trap_data_cleaned.csv
data/interim/       ← GEE/external covariates (run_covariates.R)
data/processed/     ← Final model-ready data
results/{stage}/    ← Per-stage outputs and artifacts
```

### Data Contracts

JSON schemas in `config/schemas/` define expected columns and types for `cleaned_data`, `record_table`, and `station_metadata`. These are validated by `tests/test-data-contracts.R`. Required columns include: `station`, `Species`, `DateTimeOriginal`, `Date`, `Time`, `latitude`, `longitude`.

### Key Files

| File | Role |
|------|------|
| `src/R/stage_registry.R` | Stage name ↔ target name mapping (single source of truth) |
| `src/pipelines/_targets.R` | targets DAG definition |
| `config/config.yml` | Stage scripts, paths, runtime options |
| `src/R/01_build_records.R` | Config loading & preflight checks |
| `src/R/analysis/clean_validate.R` | Integrated cleaning & validation module |

### Execution Logging

Each stage run is appended to `results/pipeline/stage_execution_log.csv` (stage name, start/end time, duration, scripts run).

## Documentation

- `docs/architecture.md` — System design
- `docs/runbook.md` — Operations guide
- `docs/model_registry.md` — Model specifications
- `docs/data_dictionary.md` — Data definitions
- `HISTORY.md` — Session continuity log
