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
  - Run `Rscript tools/fix_raw_records.R` to apply raw data corrections, then rerun `clean_validate`.
  - Run full pipeline: `Rscript run_all.R`.
  - Resolve GitHub large-file issue (Git LFS recommended) and push.
  - Optionally supply `data/raw/station_metadata/species_traits.csv` to enable phase6 trait analysis.
