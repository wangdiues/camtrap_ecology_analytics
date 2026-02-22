# CLAUDE.md

Camera-trap ecological analytics pipeline for South-Central Bhutan wildlife data.
Full architecture: `docs/architecture.md`. Operations: `docs/runbook.md`.

## Environment

- R 4.4.0 at `C:\Program Files\R\R-4.4.0\bin\Rscript.exe`
- WSL2: invoke R via full Windows path — `Rscript` is NOT on WSL PATH
- renv library: `renv/library/windows/R-4.4/x86_64-w64-mingw32/`
- All commands below assume WSL working directory `/mnt/f/camtrap_ecology_analytics`

## Commands

```bash
# Always use full path in WSL:
RSCRIPT="/mnt/c/Program Files/R/R-4.4.0/bin/Rscript.exe"

"$RSCRIPT" run_all.R                          # full pipeline
"$RSCRIPT" run_stage.R <stage>               # single stage
"$RSCRIPT" 04_tests/testthat.R               # all tests
"$RSCRIPT" 05_tools/00_permanent/01_validate_repo.R   # repo integrity
"$RSCRIPT" -e "targets::tar_destroy(ask=FALSE)"   # clear targets cache
"$RSCRIPT" -e "targets::tar_manifest(script='03_src/03_pipelines/_targets.R')"
```

Stages: `clean_validate`, `covariates`, `phase2`, `phase3`, `phase4`, `phase5`,
`behaviormap`, `tiger_prey`, `tiger_human`, `extensions`, `bayesian`, `operational`

## Key Files

| File | Role |
|------|------|
| `03_src/01_R/stage_registry.R` | Stage ↔ target name mapping (single source of truth) |
| `03_src/03_pipelines/_targets.R` | targets DAG + crew parallel controller |
| `01_config/config.yml` | Stage scripts, paths, options, `parallel_workers` |
| `03_src/01_R/pipeline_runtime.R` | Config loading, execution, artifact management |
| `08_results/pipeline/stage_execution_log.csv` | Per-stage status/error log (check after runs) |
| `05_tools/00_permanent/` | Core repo tools (validate, fix, build data) |
| `05_tools/01_bootstrap/` | One-time setup: `install_*.R`, `check_*.R`, `snapshot_renv.R` |
| `05_tools/02_diagnostic/` | Debugging: `check_bad_dates.R`, `fast_eda.R`, etc. |
| `05_tools/03_workarounds/` | Temporary pipeline bypasses: `run_phase*.R` |
| `05_tools/04_inspection/` | Interactive result viewers: `show_*.R` |

## Pipeline Status (as of 2026-02-22, end of session 3)

### All stages passing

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

### Key fixes applied (session 3)
- Scripts 05–12: pub-quality theme (`theme_bw`), organized output dirs (`fig_dir`/`tbl_dir`/`mod_dir` → `08_results/phaseX/`)
- Cross-phase dependency paths resolved (scripts 06, 07, 08)
- `msPGOcc` array transposition: `aperm(y, c(3,1,2))` for (species, sites, occasions)
- `overlap::bootstrap()`: `n=999` → `nb=999` (ambiguous partial match)
- `group_modify()` dplyr 1.1+: removed grouping var from returned tibbles
- `normalize_score()` hoisted to top-level scope
- All-NA adjacency guard before igraph creation

### Known non-fatal skips
- `msPGOcc` community model: skipped (spOccupancy MCMC arg incompatibility) — occupancy proxies used
- Temporal interaction network: skipped when overlap matrix is all-NA — non-blocking tryCatch
- Trait-linked response: skipped (no `species_traits.csv` present) — note written to disk

### Shell path note
- Shell is **MSYS2** (not WSL) — drives at `/c/`, `/f/`, not `/mnt/c/`, `/mnt/f/`
- `RSCRIPT="/c/Program Files/R/R-4.4.0/bin/Rscript.exe"` (use this, not the env block above)
- Run R with Windows paths: `"$RSCRIPT" -e "setwd('F:/camtrap_ecology_analytics'); ..."`

### Next actions
```bash
# Review outputs:
tail -20 08_results/pipeline/stage_execution_log.csv

# If adding new packages:
"$RSCRIPT" -e "setwd('F:/camtrap_ecology_analytics'); renv::snapshot(prompt=FALSE)"
git add renv.lock && git commit -m "Update renv.lock"

# Validate before any pipeline commit:
"$RSCRIPT" 05_tools/00_permanent/01_validate_repo.R
```

### Shell path note
- Shell is **MSYS2** (not WSL) — drives at `/c/`, `/f/`, not `/mnt/c/`, `/mnt/f/`
- `RSCRIPT="/c/Program Files/R/R-4.4.0/bin/Rscript.exe"` (use this, not the CLAUDE.md env block above)

## Rules

- **Never edit** files under `02_data/04_raw/`, `renv.lock`, or JSON schemas in `01_config/01_schemas/`
- **Never hard-code** absolute paths — use `cfg$paths$*`
- **Always add `set.seed(42)`** at top of any new stochastic analysis script
- **Always run** `"$RSCRIPT" 05_tools/00_permanent/01_validate_repo.R` before committing pipeline changes
- After adding R packages: `"$RSCRIPT" -e "renv::snapshot()"` then commit `renv.lock`
- Do NOT use `plan(multisession)` inside analysis scripts — crew already provides stage-level parallelism; nested workers hang on Windows
- Python covariate extraction: pin dependencies in `requirements.txt`

## Scientific Integrity

- Do not change model thresholds, filter cutoffs, or detection parameters without explicit user instruction
- Do not suppress warnings or errors silently (`tryCatch` without logging is forbidden)
- All figures and tables must be script-derived — no manual edits to output files
- `set.seed(42)` already added to: `03_occupancy_models.R`, `04_activity_temporal_models.R`, `tiger_prey_risk_windows.R`, `tiger_human_overlap_nocturnality.R`
