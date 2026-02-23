# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added (session 5 — 2026-02-23, 10/10 completion)
- Raw image directory renaming executed: 1,876 renames across 149 stations (spaces→underscores, case normalisation, typo fixes: Crap eating→crab_eating, Procupine→porcupine, Veichle→vehicle; run-on names: Kukulungleft→Kukulung_Left, Rabangbase→Rabang_Base; double-underscore PWS_028__ fixed)
- GeoPackage migration executed: all 8 shapefiles written to `02_data/01_external/spatial_data.gpkg` (643k+ features; fid column conflict resolved)
- `init_pipeline_logging()` now called from `run_all.R` and `run_stage.R` entry points (was defined but never invoked)
- `Makefile` with targets for pipeline, test, validate, inventory, gpkg, determinism, Docker, snapshot
- `.editorconfig` enhanced with per-filetype indentation rules and `trim_trailing_whitespace`
- `scripts/build_image_manifest.R` — 400,726 images across 149 stations catalogued to `07_reports/raw_image_manifest.csv`
- `scripts/update_species_lookup_normalized.R` — adds normalized directory name entries to species_lookup.csv for future camtrapR re-runs
- `02_data/01_external/spatial_data.gpkg` — consolidated GeoPackage (8 layers)
- `07_reports/raw_image_manifest.csv` — full image inventory
- `.github/workflows/docker.yml` — Docker build CI triggered on Dockerfile/renv.lock changes
- Pre-commit git hook: runs `01_validate_repo.R` before every commit
- `02_data/02_interim/species_lookup.csv` updated with normalized directory name mapping

### Fixed
- `04_tests/testthat.R`: switched from `test_dir()` to per-file `test_file()` — eliminates testthat CWD change that broke all relative paths in test files
- All 4 test files: `on.exit(setwd(old_wd))` CWD restore with `CAMTRAP_PROJ_ROOT` env var
- `test-02-data-contracts.R`: `DateTimeOriginal == ""` comparison fixed to `as.character()` (POSIXct coercion error)
- `test-04-model-smoke.R`: execution log test now checks most-recent-run-per-stage (not all historical rows); species lookup test uses normalized comparison; station-dir filter regex extended for PWS_TS_xxx pattern

### Added (session 4 — 2026-02-23)
- `Dockerfile` (rocker/r-ver:4.4.0, system libs for sf/terra/ggplot2, renv restore, pip install)
- `.dockerignore`, `docker-compose.yml`
- `CHANGELOG.md`, `RELEASE.md`, `CITATION.cff` enhancements
- `06_docs/archival_plan.md`, `06_docs/data_availability_statement.md`
- `scripts/verify_determinism.R`
- `05_tools/00_permanent/06_rename_raw_dirs.ps1`
- `05_tools/00_permanent/07_migrate_to_geopackage.R`
- `05_tools/00_permanent/08_build_output_inventory.R`
- `.github/workflows/release.yml`
- `logs/.gitkeep`

### Added
- `Dockerfile`, `.dockerignore`, `docker-compose.yml` for fully reproducible containerised runs
- `CHANGELOG.md`, `RELEASE.md`, `CITATION.cff` enhancements for FAIR archival
- `06_docs/archival_plan.md` and `06_docs/data_availability_statement.md`
- `scripts/verify_determinism.R` for end-to-end rebuild checksum verification
- `05_tools/00_permanent/06_rename_raw_dirs.ps1` — idempotent naming governance script for raw image dirs
- `05_tools/00_permanent/07_migrate_to_geopackage.R` — shapefile → GeoPackage migration tool
- `05_tools/00_permanent/08_build_output_inventory.R` — automated output inventory generator
- `.github/workflows/release.yml` — GitHub release workflow triggered on `v*` tags
- Logging infrastructure: `logs/.gitkeep`, `logging.yml` enabled, `pipeline_runtime.R` captures sessionInfo and error logs
- Test enhancements: CRS bounds test and coordinate precision test in `test-02-data-contracts.R`; artifact existence tests in `test-04-model-smoke.R`
- CI enhancements: R pinned to 4.4, lintr check, artifact upload on failure, sessionInfo capture

### Fixed
- `.github/workflows/ci.yml`: broken paths `05_tools/02_check_lockfile.R` and `05_tools/01_validate_repo.R` corrected to `05_tools/00_permanent/`
- `README.md`: stale `finalize_lockfile.R` path corrected to `05_tools/00_permanent/finalize_lockfile.R`
- `06_docs/runbook.md`: same lockfile path correction

---

## [0.1.0] - 2026-02-19

### Added
- Full camera-trap ecological analytics pipeline for South-Central Bhutan (149 stations, 74 canonical species)
- `targets`-orchestrated pipeline with `crew` parallel controller (workers=2)
- Twelve phased analysis stages: `clean_validate`, `covariates`, `phase2`–`phase5`, `behaviormap`, `tiger_prey`, `tiger_human`, `extensions`, `bayesian`, `operational`
- Canonical data cleaned from 18,346 raw records (camtrapR + ExifTool stage-1)
- Species name reconciliation: 219 raw strings → 74 canonical taxa via `species_lookup.csv`
- Detection histories for all 74 canonical species (35 model-ready at psi 0.05–0.95)
- Publication-quality ggplot theme (`theme_bw`) applied across all 14 analysis scripts
- Stage execution log at `08_results/pipeline/stage_execution_log.csv`
- Python data governance system (`02_data/data_audit/`) with 11 modules
- `renv`-managed repo-local R library (69 packages, R 4.4.0)
- Uniform snake_case naming convention across all source files
- Numbered top-level directories (`01_config/` through `08_results/`)
- `05_tools/` reorganised into functional subdirectories (00_permanent, 01_bootstrap, 02_diagnostic, 03_workarounds, 04_inspection)
- `CITATION.cff`, `HISTORY.md`, architecture/runbook documentation
- GitHub Actions CI workflow with lockfile sanity check, renv restore, validation, and testthat

### Fixed
- `msPGOcc` array transposition: `aperm(y, c(3,1,2))` for correct species × sites × occasions shape
- `overlap::bootstrap()` ambiguous arg `n=999` → `nb=999`
- `group_modify()` dplyr 1.1+ grouping variable handling
- `normalize_score()` hoisted to top-level scope
- All-NA adjacency guard before igraph network creation
- Nested parallelism anti-pattern (`plan(multisession)` inside crew workers on Windows)
- Raw data: removed 4 RMNP_041 records where station ID appeared in Species field
- `validate_project_config`: empty scripts list no longer treated as error

### Known Limitations
- `msPGOcc` community occupancy model skipped (spOccupancy MCMC arg incompatibility) — occupancy proxies used
- Temporal interaction network skipped when overlap matrix is all-NA (insufficient co-detections)
- Trait-linked response skipped (no `species_traits.csv` present)
- `parallel_workers=2` to avoid Windows OOM; deterministic rebuild requires sequential run (`workers=1`)

[Unreleased]: https://github.com/wangdiues/camtrap_ecology_analytics/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/wangdiues/camtrap_ecology_analytics/releases/tag/v0.1.0
