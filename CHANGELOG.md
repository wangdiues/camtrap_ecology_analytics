# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Verified (session 7 — 2026-02-23, clean-rebuild confirmation)
- Full `tar_destroy` + `run_all.R` clean rebuild: all 14 targets completed in 20m 12.9s (exit 0)
- All stages: `clean_validate`, `covariates`, `phase2`, `phase3`, `phase4`, `phase5`, `behaviormap`, `tiger_prey`, `tiger_human`, `extensions`, `bayesian`, `operational` — all passing
- Publication quality audit plan fully verified complete across sessions 6–7
- Output inventory regenerated: 183 files across 11 stages
- Repo validation: `[OK]`

### Added (session 6 — 2026-02-23, publication quality audit)
- Scripts 09, 10, 11: global `theme_set(theme_bw(base_size=12))` added for publication-standard plots
- Script 11 (`tiger_human`): `overlapPlot` (base-R, res=200) replaced with ggplot KDE ribbon plot at 300 DPI; scatter (base-R, res=150) replaced with ggplot + lm smooth at 300 DPI
- Script 04 (`circular`): `png(res=200)` → `png(res=300)`, dimensions 1200×1200 → 2400×2400 px
- Script 09 (`behaviormap`): BEWS map + BEWS bar chart now saved to disk (`behaviormap_bews_map.png`, `behaviormap_bews_scores.png`)
- `02_data/data_audit/` → `02_data/05_data_audit/` and `02_data/data_context/` → `02_data/06_data_context/` (numbered prefixes)
- 6 unnumbered `05_tools/00_permanent/` files given prefixes `09_`–`14_`; `scripts/` directory contents moved to `05_tools/00_permanent/15_`–`17_`; `scripts/` directory removed
- `06_docs/changelog.md` removed (duplicate of root `CHANGELOG.md`)

### Fixed (session 6 — pipeline execution, 2026-02-23)
- `06_advanced_community_models.R`: second hardcoded length-8 `species_traits` `data.frame` in `prepare_jsdm_data()` — wrapped all 4 vectors with `head(..., n_sel)`
- `13_bayesian_workbench.R`: deprecated `dplyr::do()` replaced with `lapply()+bind_rows()` (group keys were silently dropped in dplyr ≥ 1.1, causing `Column 'Species' doesn't exist`)
- `05_multi_species_occupancy.R`: hardcoded length-8 `species_traits` vectors wrapped with `head(..., n_sel)`
- `07_spatial_analysis.R`: terra/sdm S4 `select` masks `dplyr::select` in crew worker context — dplyr verbs explicitly rebound after library loads
- `08_integrated_analysis.R`: `network::margin` masks `ggplot2::margin` — qualified as `ggplot2::margin(8,8,8,8)`; dplyr+tidyr verbs explicitly rebound
- `pipeline_runtime.R`: `sink(split=TRUE)` crashes in MSYS2/bash Rscript — tryCatch fallback to `split=FALSE` then silent skip
- GeoPackage covariate reads: `st_zm()` wrapper added to drop XYM/XYZM geometry dimensions (GEOS ≥ 3.12 rejects M-values)
- All 14 pipeline targets now complete successfully; 29/29 tests passing

- `02_data/02_interim/species_lookup.csv`: 9 duplicate `raw_name` rows removed (246 → 237 unique entries)
- `05_data_audit/run_audit.py`: default output dir updated to `06_data_context/`; `utils.py` SKIP_DIRS updated to new dir names
- `01_config/config.yml`: comment added documenting optional tools 15/16 (not pipeline stages)
- All path references in `CLAUDE.md`, `README.md`, `Makefile`, `06_docs/runbook.md`, `CHANGELOG.md`, `04_tests/` updated for renamed files

### Added (session 5 — 2026-02-23, 10/10 completion)
- Raw image directory renaming executed: 1,876 renames across 149 stations (spaces→underscores, case normalisation, typo fixes: Crap eating→crab_eating, Procupine→porcupine, Veichle→vehicle; run-on names: Kukulungleft→Kukulung_Left, Rabangbase→Rabang_Base; double-underscore PWS_028__ fixed)
- GeoPackage migration executed: all 8 shapefiles written to `02_data/01_external/spatial_data.gpkg` (643k+ features; fid column conflict resolved)
- `init_pipeline_logging()` now called from `run_all.R` and `run_stage.R` entry points (was defined but never invoked)
- `Makefile` with targets for pipeline, test, validate, inventory, gpkg, determinism, Docker, snapshot
- `.editorconfig` enhanced with per-filetype indentation rules and `trim_trailing_whitespace`
- `05_tools/00_permanent/16_build_image_manifest.R` — 400,726 images across 149 stations catalogued to `07_reports/raw_image_manifest.csv`
- `05_tools/00_permanent/17_update_species_lookup_normalized.R` — adds normalized directory name entries to species_lookup.csv for future camtrapR re-runs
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
- `05_tools/00_permanent/15_verify_determinism.R`
- `05_tools/00_permanent/06_rename_raw_dirs.ps1`
- `05_tools/00_permanent/07_migrate_to_geopackage.R`
- `05_tools/00_permanent/08_build_output_inventory.R`
- `.github/workflows/release.yml`
- `logs/.gitkeep`

### Added
- `Dockerfile`, `.dockerignore`, `docker-compose.yml` for fully reproducible containerised runs
- `CHANGELOG.md`, `RELEASE.md`, `CITATION.cff` enhancements for FAIR archival
- `06_docs/archival_plan.md` and `06_docs/data_availability_statement.md`
- `05_tools/00_permanent/15_verify_determinism.R` for end-to-end rebuild checksum verification
- `05_tools/00_permanent/06_rename_raw_dirs.ps1` — idempotent naming governance script for raw image dirs
- `05_tools/00_permanent/07_migrate_to_geopackage.R` — shapefile → GeoPackage migration tool
- `05_tools/00_permanent/08_build_output_inventory.R` — automated output inventory generator
- `.github/workflows/release.yml` — GitHub release workflow triggered on `v*` tags
- Logging infrastructure: `logs/.gitkeep`, `logging.yml` enabled, `pipeline_runtime.R` captures sessionInfo and error logs
- Test enhancements: CRS bounds test and coordinate precision test in `test-02-data-contracts.R`; artifact existence tests in `test-04-model-smoke.R`
- CI enhancements: R pinned to 4.4, lintr check, artifact upload on failure, sessionInfo capture

### Fixed
- `.github/workflows/ci.yml`: broken paths `05_tools/02_check_lockfile.R` and `05_tools/01_validate_repo.R` corrected to `05_tools/00_permanent/`
- `README.md`: stale `finalize_lockfile.R` path corrected to `05_tools/00_permanent/12_finalize_lockfile.R`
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
