# HISTORY

Project session log. Add one entry per working session so future visits have context.

## Entry Template

### YYYY-MM-DD
- Session goal:
- What changed:
- Decisions made:
- Commands run:
- Outputs produced:
- Open issues / blockers:
- Next actions:

---

## 2026-02-20
- Session goal: Establish baseline project tracking and continuity.
- What changed:
  - Initialized git repository with default branch `main`.
  - Added `HISTORY.md` with a reusable session template.
- Decisions made:
  - Use git for change tracking in this workspace.
  - Use `HISTORY.md` for cross-session continuity notes.
- Commands run:
  - `git init -b main`
- Outputs produced:
  - `.git/` created
  - `HISTORY.md` created
- Open issues / blockers:
  - No commit made yet.
- Next actions:
  - Stage and commit baseline files.
  - Append this log at end of each work session.

### 2026-02-20 (Architecture Hardening)
- Session goal: Raise pipeline architecture quality and reduce drift risk.
- What changed:
  - Added shared stage registry: `src/R/stage_registry.R`.
  - Refactored `run_all.R` and `run_stage.R` to consume shared stage map.
  - Refactored `src/pipelines/_targets.R` to build stage targets from registry.
  - Added config preflight validation in `src/R/01_build_records.R`.
  - Added stage execution log output to `results/pipeline/stage_execution_log.csv`.
  - Added architecture regression tests in `tests/test-architecture.R`.
  - Updated architecture/runbook/changelog documentation.
- Decisions made:
  - Keep stage names/target names defined once and reused everywhere.
  - Persist stage-level runtime metadata for auditability.
- Commands run:
  - `Rscript tests/testthat.R` (failed: `Rscript` not found in PATH)
- Open issues / blockers:
  - Cannot execute R tests in current shell until Rscript is available.
- Next actions:
  - Install/configure Rscript in PATH.
  - Run full tests and first pipeline execution to validate end-to-end.

### 2026-02-20 (10/10 Hardening Pass)
- Session goal: close remaining architecture gaps (CI + reproducibility guardrails).
- What changed:
  - Updated `renv.lock` from empty to a non-empty baseline package set.
  - Added `tools/check_lockfile.R` to fail CI on empty/invalid lockfile state.
  - Hardened `.github/workflows/ci.yml`:
    - lockfile sanity gate,
    - `setup-renv` restore,
    - fallback dependency install for missing CI packages.
  - Expanded `tools/validate_repo.R` to include architecture test and lockfile-check script.
  - Fixed test discovery in `tests/testthat.R` using `pattern`.
  - Updated ignore rules for local scratch lib (`.Rlib/`) and `renv/library/`.
- Decisions made:
  - Prefer deterministic guardrails in CI over ad-hoc local environment checks.
  - Keep lockfile validation as a first-class quality gate.
- Open issues / blockers:
  - Full local R execution remains constrained by interactive interruption and environment limits.
- Next actions:
  - Run CI on next push to validate end-to-end in clean runner.
  - Optionally regenerate `renv.lock` via `renv::snapshot()` once uninterrupted runtime is available.

### 2026-02-20 (Claude Extensions + Reproducibility + Data Readiness)
- Session goal: Add Claude extension files, close reproducibility gaps, pin Python env, verify data readiness.
- What changed:
  - Rewrote `CLAUDE.md` to concise <45-line spec; architecture detail stays in `docs/`.
  - Added `.claude/skills/data-audit/SKILL.md` — dataset integrity audit skill.
  - Added `.claude/skills/repro-check/SKILL.md` — reproducibility verification skill.
  - Added `.claude/skills/manuscript-check/SKILL.md` — publication-safety validation skill.
  - Added `.claude/agents/reproducibility-auditor.md` — subagent for env pinning & seed checks.
  - Added `.claude/agents/scientific-integrity-reviewer.md` — subagent for threshold/suppression detection.
  - Created `requirements.txt` pinning `earthengine-api>=0.1.370`, `geopandas>=0.14.0`, `pandas>=2.0.0`.
  - Added `set.seed(42)` to 4 stochastic analysis scripts:
    - `phase3_occupancy_models.R` (parboot bootstrap)
    - `phase3_activity_temporal_models.R` (fitact bootstrap)
    - `tiger_prey_risk_windows.R` (overlap bootstrap CI)
    - `tiger_human_overlap_nocturnality.R` (overlap bootstrap CI)
  - Fixed cadastral shapefile path in `src/R/analysis/extract_covariates.R`:
    - Old: `data/external/cadastral_2022/cadastral_2022/2022_07_01_cadastral_fixed.shp`
    - New: `data/external/cadastral/2022_07_01_cadastral_fixed.shp`
  - Created `tools/fix_raw_records.R` — one-time script to fix raw data issues (NOT yet run).
- Decisions made:
  - `set.seed(42)` used consistently across all stochastic scripts.
  - `phase7_bayesian_workbench.R` excluded from seed addition (JAGS is a capability check only, no MCMC runs).
  - `Black panther` mapped to `Common Leopard` in species normalisation (same species, melanistic morph).
  - Species normalisation and RMNP_041 fix to be applied to `combined_station_records.csv` before next pipeline run.
  - GitHub remote created at `https://github.com/wangdiues/camtrap_ecology_analytics` but push blocked by large shapefiles (>100 MB). Resolution pending (Git LFS or filter-repo).
- Data audit findings (run via `/data-audit` skill, report at `reports/audit/data_audit_2026-02-20.md`):
  - CRITICAL: 4 records at RMNP_041_Chapgontop have station ID in Species field (rows 8915–8918, duplicate images with "Copy - Copy (2)" filenames).
  - FAIL: 214 distinct Species strings for ~55 taxa — normalisation map built in `tools/fix_raw_records.R`.
  - FLAG: RMNP_034 and RMNP_044 absent from detections — verify against deployment records.
  - LOW: 2 rows dropped during clean_validate have no logged drop-reason.
- Data readiness:
  - All pipeline inputs confirmed present.
  - All covariate layers present (`bio_clim`, `dem`, `water_sources`, `rivers_streams`, `road_network_bhutan`, `NCRP_building_footprints`, `Land Use Land Cover 2020`, `cadastral`).
  - `species_traits.csv` optional for phase6 trait-linked analysis — not present, phase6 skips that section gracefully.
  - `data/interim/` empty — generated by pipeline on first run.
- Open issues / blockers:
  - `tools/fix_raw_records.R` written but NOT yet executed — raw data still has 4 bad RMNP_041 records and 214 species strings.
  - GitHub push blocked: `cadastral_2022` (168 MB) and `road_network_bhutan` (105 MB) shapefiles exceed GitHub 100 MB limit. Need Git LFS or filter-repo before push.
  - Rscript not on PATH in current WSL shell — pipeline not yet run.
- Next actions:
  - Run `Rscript 05_tools/03_fix_raw_records.R` to apply raw data corrections, then rerun `clean_validate`.
  - Run full pipeline: `Rscript run_all.R`.
  - Resolve GitHub large-file issue (Git LFS recommended) and push.
  - Optionally supply `02_data/04_raw/station_metadata/species_traits.csv` to enable phase6 trait analysis.

### 2026-02-20 (File/Folder Standardisation)
- Session goal: Apply uniform snake_case + numbered naming convention across the entire project.
- What changed:
  - Renamed all `data/external/` folders and files to snake_case:
    - `Land Use Land Cover 2020/` → `lulc_2020/`, `NCRP_building_footprints/` → `building_footprints/`
    - `bio_clim_historical_Bhutan1986_2015/` → `bioclim_1986_2015/`, `road_network_bhutan/` → `road_network/`
    - All shapefiles renamed: `Major_Rivers.*` → `major_rivers.*`, `Stream_above3.*` → `streams.*`, etc.
  - Added numbered prefixes to all `src/analysis_scripts/` files (01–16), removed "phase" from names, fixed `.r` → `.R`.
  - Added numbered prefixes to `tests/` files (`test-01-` through `test-04-`).
  - Added numbered prefixes to `tools/` files (`01_` through `05_`).
  - Renamed `docs/concepts/` → `docs/01_concepts/`, `docs/manuscripts/` → `docs/02_manuscripts/`.
  - Renamed all manuscript `.docx`/`.pdf` files to snake_case with numbers.
  - Numbered all top-level folders: `config/` → `01_config/`, `data/` → `02_data/`, `src/` → `03_src/`, `tests/` → `04_tests/`, `tools/` → `05_tools/`, `docs/` → `06_docs/`, `reports/` → `07_reports/`, `results/` → `08_results/`.
  - Numbered all subfolders: `01_config/01_schemas/`, `02_data/01_external/` through `02_data/04_raw/`, `03_src/01_R/01_analysis/`, `03_src/02_analysis_scripts/`, `03_src/03_pipelines/`.
  - Updated all path references across: `01_config/config.yml`, `03_src/03_pipelines/_targets.R`, `03_src/01_R/03_clean_validate.R`, `03_src/01_R/04_covariates.R`, `03_src/01_R/pipeline_runtime.R`, `03_src/01_R/01_analysis/extract_covariates.R`, `run_all.R`, `run_stage.R`, `run_covariates.R`, `04_tests/testthat.R`, `05_tools/01_validate_repo.R`, `.github/workflows/ci.yml`, `CLAUDE.md`.
- Decisions made:
  - Internal pipeline stage names (`phase2`, `phase3`, etc. in `_targets.R` and `stage_registry.R`) left unchanged — these are logical identifiers, not file names.
  - `renv/` folder left unchanged — renv hardcodes this directory name.
  - Root-level entry scripts (`run_all.R`, `run_stage.R`, `run_covariates.R`, `finalize_lockfile.R`) left at root — standard R convention.
  - `02_data/04_raw/` folder renamed but contents untouched per earlier instruction.
- Open issues / blockers:
  - `05_tools/03_fix_raw_records.R` still NOT yet executed — raw data still has 4 bad RMNP_041 records and 214 species strings.
  - GitHub push still blocked by large shapefiles (road_network.shp 105 MB, cadastral_2022 previously 168 MB). Need Git LFS.
  - Rscript not on PATH in WSL shell — pipeline not yet run.
- Next actions:
  - Run `Rscript 05_tools/03_fix_raw_records.R` to fix raw data, then run `Rscript run_all.R`.
  - Set up Git LFS for large shapefiles and push to GitHub.
  - Optionally supply `02_data/04_raw/station_metadata/species_traits.csv` to enable phase6 trait analysis.

---

### 2026-02-21 (Raw Data Fix + Parallel Processing + Error Hardening)
- Session goal: Fix raw data, add parallel execution, and harden error handling across the pipeline.
- What changed:
  - **Raw data fixed** (`05_tools/03_fix_raw_records.R`):
    - Corrected stale path in script (`data/raw/` → `02_data/04_raw/`).
    - Removed 4 RMNP_041_Chapgontop records where station ID appeared in Species field (18,350 → 18,346 rows).
    - Normalised 214 messy species string variants to 95 canonical names.
    - Backup written to `02_data/04_raw/station_metadata/combined_station_records_backup_20260221.csv`.
    - Script executed using Windows R (`/mnt/c/Program Files/R/R-4.4.0/bin/Rscript.exe`) with base-R only (renv not yet restored).
  - **Parallel processing added**:
    - `03_src/03_pipelines/_targets.R`: added `library(crew)` and `crew_controller_local(workers=4)` to `tar_option_set()` — fan-out stages (phase2, phase3, covariates, behaviormap, tiger_prey, tiger_human) now run concurrently under `targets`.
    - `03_src/02_analysis_scripts/03_occupancy_models.R`: added `furrr`, `plan(multisession, workers=4)`; replaced `lapply`/`for` loops with `future_map` for detection history creation, model fitting, GOF tests (parboot), result extraction, and prediction plots.
    - `03_src/02_analysis_scripts/04_activity_temporal_models.R`: added `furrr`, `plan(multisession, workers=4)`; replaced loops with `future_map` for circular stats, `fitact` 1000-rep bootstrap (8 species in parallel), seasonal GAMs, and pairwise overlap bootstrap (28 pairs × 500 reps via `combn` + `future_map`).
    - `01_config/config.yml`: added `runtime.parallel_workers: 4` as single config knob.
  - **Error handling hardened**:
    - `pipeline_runtime.R`: `run_script` wraps `source()` in `tryCatch` — surfaces script path in error; logs warnings via `message()`. `run_stage` wraps execution loop — on failure logs `status=error` + error message to `stage_execution_log.csv` before re-throwing. `log_stage_result` gains `status` and `error` columns.
    - `clean_validate.R`: `run_clean_validate_module` now stops with informative message when any validation check fails (previously `all_pass=FALSE` was silently ignored). `ct_clean_records` classifies dropped rows by reason before filtering and writes `results/clean_validate/drop_log.csv`.
  - **Stale paths fixed in tests**:
    - `test-01-architecture.R`: `src/R/stage_registry.R` → `03_src/01_R/stage_registry.R`; `src/pipelines/_targets.R` → `03_src/03_pipelines/_targets.R`.
    - `test-02-data-contracts.R` + `test-03-cleaning-rules.R`: `config/config.yml` → `01_config/config.yml`.
  - **Automation gates updated**:
    - `05_tools/02_check_lockfile.R`: added `crew` and `furrr` to required package list.
    - `.github/workflows/ci.yml`: added `crew` and `furrr` to fallback install list.
    - `.gitignore`: added pattern to ignore `*_backup_*.csv` files under raw station metadata.
- Decisions made:
  - `furrr_options(seed = TRUE)` used on all `future_map` calls for reproducible parallel RNG (L'Ecuyer-CMRG).
  - `plan(sequential)` called at end of each phase3 script to release workers cleanly.
  - Raw data fix executed in base R (no renv restore) to unblock data correction without full environment setup.
  - Backup CSV excluded from git via `.gitignore` — derived artefact, not source.
- Commands run:
  - `"/mnt/c/Program Files/R/R-4.4.0/bin/Rscript.exe" --vanilla 05_tools/03_fix_raw_records.R` (inline base-R version)
  - `git commit ef4aad1` — raw data fix + parallel processing
  - `git commit 336adb6` — error hardening + stale path fixes
- Outputs produced:
  - `02_data/04_raw/station_metadata/combined_station_records.csv` — corrected (18,346 rows, 95 canonical species)
  - `02_data/04_raw/station_metadata/combined_station_records_backup_20260221.csv` — pre-fix backup
- Open issues / blockers:
  - `renv` not restored — `crew` and `furrr` not yet in `renv.lock`; run `renv::restore()` then `Rscript finalize_lockfile.R` after first successful pipeline run.
  - `Rscript` still not on WSL PATH — must invoke via full Windows path or add to PATH.
  - Pipeline (`run_all.R`) still not executed end-to-end.
  - GitHub push still blocked by large shapefiles (road_network.shp 105 MB, cadastral shapefiles). Need Git LFS.
- Next actions:
  - Add `Rscript.exe` Windows path to WSL `$PATH` (or symlink) to unblock `Rscript run_all.R`.
  - Run full pipeline: `Rscript run_all.R`.
  - After pipeline runs: `renv::restore()` then `Rscript finalize_lockfile.R` to pin `crew`/`furrr` in lockfile.
  - Set up Git LFS for large shapefiles and push to GitHub.
  - Optionally supply `02_data/04_raw/station_metadata/species_traits.csv` to enable phase6 trait analysis.
