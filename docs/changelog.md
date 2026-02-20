# Changelog

## 2026-02-19

### Added
- Stage-based pipeline orchestration with `targets`.
- New analytics stages:
  - `extensions`
  - `bayesian`
  - `operational`
- Bayesian and project-guideline documentation:
  - `docs/bayesian_modeling_ecology_course.md`
  - `docs/camera_trap_project_guideline.md`
- Validation schemas:
  - `config/schemas/cleaned_data.schema.json`
  - `config/schemas/record_table.schema.json`
  - `config/schemas/station_metadata.schema.json`
- Executable tests:
  - `tests/test-data-contracts.R`
  - `tests/test-cleaning-rules.R`
  - `tests/test-model-smoke.R`

### Changed
- Stage runner now executes scripts from project root (`chdir = FALSE`) to reduce path fragility.
- Added compatibility input hydration for legacy filenames via config:
  - `combined_station_records.csv`
  - `camera_trap_data_cleaned.csv`
- Added canonical input path keys in `config/config.yml`:
  - `paths.raw_records_file`
  - `paths.cleaned_data_file`
- Added centralized stage registry (`src/R/stage_registry.R`) used by `run_all.R`, `run_stage.R`, and `_targets.R`.
- Added config preflight validation to fail early on missing stage scripts.
- Added stage execution logging to `results/pipeline/stage_execution_log.csv`.
- Added architecture tests to assert registry consistency and pipeline target coverage.
- Fixed `tests/testthat.R` test discovery pattern (`pattern` instead of invalid `filter`).
- Added lockfile sanity checker: `tools/check_lockfile.R`.
- CI now enforces lockfile sanity before restore and includes dependency fallback install.
- Updated `renv.lock` from empty to a non-empty baseline package set.
