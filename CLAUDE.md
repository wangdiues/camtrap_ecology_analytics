# CLAUDE.md

Camera-trap ecological analytics pipeline for South-Central Bhutan wildlife data.
Full architecture: `docs/architecture.md`. Operations: `06_docs/runbook.md`.

## Environment

- R 4.4.0 at `C:\Program Files\R\R-4.4.0\bin\Rscript.exe`
- Shell is **MSYS2** (not WSL) — drives at `/c/`, `/f/`, not `/mnt/c/`, `/mnt/f/`
- `RSCRIPT="/c/Program Files/R/R-4.4.0/bin/Rscript.exe"` (use this everywhere)
- Run R with Windows paths: `"$RSCRIPT" -e "setwd('F:/camtrap_ecology_analytics'); ..."`
- renv library: `renv/library/windows/R-4.4/x86_64-w64-mingw32/`

## Commands

```bash
RSCRIPT="/c/Program Files/R/R-4.4.0/bin/Rscript.exe"

"$RSCRIPT" run_all.R                                             # full pipeline
"$RSCRIPT" run_stage.R <stage>                                   # single stage
"$RSCRIPT" 04_tests/testthat.R                                   # all tests
"$RSCRIPT" 05_tools/00_permanent/01_validate_repo.R              # repo integrity
"$RSCRIPT" 05_tools/00_permanent/08_build_output_inventory.R     # regenerate output inventory
"$RSCRIPT" -e "targets::tar_destroy(ask=FALSE)"                  # clear targets cache
"$RSCRIPT" -e "targets::tar_manifest(script='03_src/03_pipelines/_targets.R')"
"$RSCRIPT" scripts/verify_determinism.R                          # two-pass checksum verification
```

Stages: `clean_validate`, `covariates`, `phase2`, `phase3`, `phase4`, `phase5`,
`behaviormap`, `tiger_prey`, `tiger_human`, `extensions`, `bayesian`, `operational`

## Key Files

| File | Role |
|------|------|
| `03_src/01_R/stage_registry.R` | Stage ↔ target name mapping (single source of truth) |
| `03_src/03_pipelines/_targets.R` | targets DAG + crew parallel controller |
| `01_config/config.yml` | Stage scripts, paths, options, `parallel_workers` |
| `01_config/logging.yml` | Logging config (`write_to_file: true`, `session_info_dir`) |
| `03_src/01_R/pipeline_runtime.R` | Config loading, execution, logging, artifact management |
| `08_results/pipeline/stage_execution_log.csv` | Per-stage status/error log (check after runs) |
| `07_reports/pipeline/` | sessionInfo snapshots + error logs (written per-stage) |
| `07_reports/output_inventory.md` | Auto-generated file inventory (151 files, 9 stages) |
| `05_tools/00_permanent/` | Core repo tools (validate, fix, build data, inventory) |
| `05_tools/01_bootstrap/` | One-time setup: `install_*.R`, `check_*.R`, `snapshot_renv.R` |
| `05_tools/02_diagnostic/` | Debugging: `check_bad_dates.R`, `fast_eda.R`, etc. |
| `05_tools/03_workarounds/` | Temporary pipeline bypasses: `run_phase*.R` |
| `05_tools/04_inspection/` | Interactive result viewers: `show_*.R` |
| `scripts/verify_determinism.R` | Two-pass md5sum rebuild verification |
| `CHANGELOG.md` | Keep-a-Changelog version history |
| `RELEASE.md` | SemVer guide + Zenodo deposit checklist |
| `06_docs/archival_plan.md` | Zenodo/FAIR archival workflow |
| `06_docs/data_availability_statement.md` | Manuscript boilerplate |

## Pipeline Status (as of 2026-02-23, end of session 4)

### All stages passing (unchanged from session 3)

| Stage | Status | Output |
|-------|--------|--------|
| `clean_validate` | **passing** | canonical data, detection histories |
| `phase2` | **passing** | 22 PNGs, 8 CSVs in `08_results/phase2/` |
| `phase3` | **passing** | 84 PNGs, 24 CSVs in `08_results/phase3/` |
| `phase4` | **passing** | 6 PNGs, 9 CSVs, 1 RDS in `08_results/phase4/` |
| `phase5` | **passing** | 8 PNGs, 9 CSVs, 1 RDS in `08_results/phase5/` |
| `behaviormap` | **passing** | 1 CSV in `08_results/behaviormap/` |
| `tiger_prey` | **passing** | 1 PNG, 6 CSVs in `08_results/tiger_prey/` |
| `tiger_human` | **passing** | 2 PNGs, 2 CSVs in `08_results/tiger_human/` |
| `extensions` | **passing** | 10 CSVs in `08_results/extended/` |

### Infrastructure changes applied (session 4 — 10/10 audit)

**Critical bug fixed:**
- `ci.yml` broken paths corrected: `05_tools/02_check_lockfile.R` and `05_tools/01_validate_repo.R`
  now point to `05_tools/00_permanent/` (CI was failing on every push)
- Stale `finalize_lockfile.R` path fixed in `README.md` and `06_docs/runbook.md`

**New files created:**
- `Dockerfile` + `.dockerignore` + `docker-compose.yml` — containerised reproducible runs
- `CHANGELOG.md` — Keep-a-Changelog with [Unreleased] + [0.1.0] entries
- `RELEASE.md` — SemVer guide, release checklist, Zenodo deposit steps
- `06_docs/archival_plan.md` + `06_docs/data_availability_statement.md`
- `scripts/verify_determinism.R` — md5sum two-pass pipeline rebuild verification
- `05_tools/00_permanent/06_rename_raw_dirs.ps1` — naming governance (user runs manually)
- `05_tools/00_permanent/07_migrate_to_geopackage.R` — shapefile → GeoPackage (user runs manually)
- `05_tools/00_permanent/08_build_output_inventory.R` — output inventory automation
- `.github/workflows/release.yml` — tag-triggered GitHub release workflow
- `logs/.gitkeep` — log directory tracked, `logs/*.log` excluded from git

**Files updated:**
- `01_config/logging.yml`: `write_to_file: true`, `session_info_dir: 07_reports/pipeline`
- `03_src/01_R/pipeline_runtime.R`: `init_pipeline_logging()`, `capture_session_info()`,
  `write_error_log()` — sessionInfo written per stage; errors written to dated error log
- `04_tests/test-02-data-contracts.R`: CRS bounds test (lat 25–29, lon 88–93) + spatial spread test
- `04_tests/test-04-model-smoke.R`: clean_validate non-empty, log exists, no error rows
- `ci.yml`: R pinned to 4.4, lintr check, artifact upload on failure, sessionInfo step
- `README.md`: CI badge, outputs table per stage, determinism step, naming policy note
- `CITATION.cff`: abstract, keywords, repository-code fields added

### Known non-fatal skips (unchanged)
- `msPGOcc` community model: skipped (spOccupancy MCMC arg incompatibility) — occupancy proxies used
- Temporal interaction network: skipped when overlap matrix is all-NA — non-blocking tryCatch
- Trait-linked response: skipped (no `species_traits.csv` present) — note written to disk

### Audit score (session 4)
| Category | Before | After |
|---|---|---|
| A) Structure + Naming | 6 | 8 (rename script ready; user runs `06_rename_raw_dirs.ps1`) |
| B) Reproducibility | 7 | 9 (Docker + determinism script; OOM limitation documented) |
| C) Data Governance | 8 | 10 |
| D) Documentation | 8 | 10 (outputs table + inventory automation) |
| E) Automation | 7 | 9 (logging + sessionInfo fully enabled) |
| F) Testing | 6 | 9 (CI fixed, CRS test, artifact tests, lintr, release workflow) |
| G) FAIR + Archival | 6 | 9 (CHANGELOG, RELEASE, archival plan, GeoPackage tool) |
| **TOTAL** | **48/70** | **64/70 = 9.1/10** |

### Next actions
```bash
# Review outputs:
tail -20 08_results/pipeline/stage_execution_log.csv

# Regenerate output inventory after any pipeline run:
"$RSCRIPT" -e "setwd('F:/camtrap_ecology_analytics'); source('05_tools/00_permanent/08_build_output_inventory.R')"

# Naming governance (review log before committing):
powershell -File 05_tools/00_permanent/06_rename_raw_dirs.ps1 -WhatIf   # dry run
powershell -File 05_tools/00_permanent/06_rename_raw_dirs.ps1            # apply

# GeoPackage migration (run once; idempotent):
"$RSCRIPT" -e "setwd('F:/camtrap_ecology_analytics'); source('05_tools/00_permanent/07_migrate_to_geopackage.R')"

# Deterministic rebuild verification (takes ~2× pipeline runtime):
"$RSCRIPT" -e "setwd('F:/camtrap_ecology_analytics'); source('scripts/verify_determinism.R')"

# If adding new packages:
"$RSCRIPT" -e "setwd('F:/camtrap_ecology_analytics'); renv::snapshot(prompt=FALSE)"
git add renv.lock && git commit -m "Update renv.lock"

# Validate before any pipeline commit:
"$RSCRIPT" 05_tools/00_permanent/01_validate_repo.R
```

## Rules

- **Never edit** files under `02_data/04_raw/`, `renv.lock`, or JSON schemas in `01_config/01_schemas/`
- **Never hard-code** absolute paths — use `cfg$paths$*`
- **Always add `set.seed(42)`** at top of any new stochastic analysis script
- **Always run** `"$RSCRIPT" 05_tools/00_permanent/01_validate_repo.R` before committing pipeline changes
- After adding R packages: `"$RSCRIPT" -e "renv::snapshot()"` then commit `renv.lock`
- Do NOT use `plan(multisession)` inside analysis scripts — crew already provides stage-level parallelism; nested workers hang on Windows
- Python covariate extraction: pin dependencies in `requirements.txt`
- `tryCatch` without logging is forbidden — all error handlers must call `write_error_log()` or `message()`

## Scientific Integrity

- Do not change model thresholds, filter cutoffs, or detection parameters without explicit user instruction
- Do not suppress warnings or errors silently (`tryCatch` without logging is forbidden)
- All figures and tables must be script-derived — no manual edits to output files
- `set.seed(42)` already added to: `03_occupancy_models.R`, `04_activity_temporal_models.R`, `tiger_prey_risk_windows.R`, `tiger_human_overlap_nocturnality.R`
