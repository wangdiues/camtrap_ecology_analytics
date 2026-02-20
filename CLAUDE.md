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

# Extract spatial covariates (also available as: Rscript run_stage.R covariates)
Rscript run_covariates.R

# Snapshot dependencies after changes
Rscript finalize_lockfile.R
```

Valid stage names: `clean_validate`, `covariates`, `phase2`, `phase3`, `phase4`, `phase5`, `behaviormap`, `tiger_prey`, `tiger_human`, `extensions`, `bayesian`, `operational`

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

Entry points (`run_all.R`, `run_stage.R`) call into `_targets.R`, which builds a DAG of stage targets from an explicit dependency map (`stage_deps`). Stages with shared upstream targets run in parallel. Each stage runs in an isolated R environment to prevent state pollution.

### Pipeline DAG

```
cfg → build_records → clean_validate ─┬─ phase2
                                       ├─ phase3 ─┬─ phase4 ─ phase5 ─ extensions ─┐
                                       │           └─ bayesian ──────────────────────→ operational
                                       ├─ covariates ──────────→ (phase5) ───────────┘
                                       ├─ behaviormap ──────────────────────────────→ operational
                                       ├─ tiger_prey ───────────────────────────────→ operational
                                       └─ tiger_human ──────────────────────────────→ operational
```

`phase2`, `phase3`, `covariates`, `behaviormap`, `tiger_prey`, and `tiger_human` all run in parallel after `clean_validate`.

### Configuration

All stage-to-script mappings, file paths, and runtime options live in `config/config.yml`. Stages are keyed by name and list the analysis scripts to execute. `src/R/pipeline_runtime.R` loads config and performs preflight validation (checks all configured scripts exist before any stage runs).

### Stage Runner Pattern

Two kinds of stages exist in `src/R/`:

- **Special runners** (`02_merge_metadata.R`, `03_clean_validate.R`, `04_covariates.R`) — contain real logic and define a `run_stage_<name>` function called directly by `_targets.R`.
- **Generic stages** (`phase2`–`operational`) — dispatched through `run_stage(stage_name, cfg)` in `pipeline_runtime.R`, which reads the script list from config and executes each script in `src/analysis_scripts/` in an isolated environment.

After each stage, `relocate_stage_artifacts()` moves any new root-level files (except those in `runtime.persist_root_files`) into `results/{stage}/legacy_artifacts/`.

### Data Flow

```
data/raw/station_metadata/combined_station_records.csv   (raw input)
  → clean_validate
  → data/raw/station_metadata/camera_trap_data_cleaned.csv  (canonical cleaned output)
  → covariates
  → data/interim/covariates/station_covariates_extracted.csv
  → data/interim/covariates/camera_trap_with_covariates.csv
results/{stage}/   ← per-stage outputs and artifacts
```

All stages read cleaned data from `cfg$paths$cleaned_data_file` — there is no root-level copy.

### Data Contracts

JSON schemas in `config/schemas/` define expected columns and types for `cleaned_data`, `record_table`, and `station_metadata`. These are validated by `tests/test-data-contracts.R`. Required columns include: `station`, `Species`, `DateTimeOriginal`, `Date`, `Time`, `latitude`, `longitude`.

### Key Files

| File | Role |
|------|------|
| `src/R/stage_registry.R` | Stage name ↔ target name mapping (single source of truth) |
| `src/pipelines/_targets.R` | targets DAG definition with explicit `stage_deps` map |
| `config/config.yml` | Stage scripts, paths, runtime options |
| `src/R/pipeline_runtime.R` | Config loading, script execution, artifact management, logging |
| `src/R/analysis/clean_validate.R` | Integrated cleaning & validation module |
| `src/R/analysis/extract_covariates.R` | Spatial covariate extraction module |

### Execution Logging

Each stage run is appended to `results/pipeline/stage_execution_log.csv` (stage name, start/end time, duration, scripts run).

## Documentation

- `docs/architecture.md` — System design
- `docs/runbook.md` — Operations guide
- `docs/model_registry.md` — Model specifications
- `docs/data_dictionary.md` — Data definitions
- `HISTORY.md` — Session continuity log
