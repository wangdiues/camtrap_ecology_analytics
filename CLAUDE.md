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
"$RSCRIPT" 05_tools/01_validate_repo.R       # repo integrity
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

## Pipeline Status (as of 2026-02-21, end of day)

### What's fixed
- `workers = 1` in `_targets.R` and `config.yml` (was 2; two concurrent workers OOM'd)
- `pipeline_runtime.R` `run_script()`: now exposes `cfg` to sourced scripts via `local_env$cfg <- cfg`; replaced broken `tryCatch` warning handler with `withCallingHandlers`
- All 12 analysis scripts: `read_csv("camera_trap_data_cleaned.csv")` → `read_csv(cfg$paths$cleaned_data_file)`
- Scripts 09, 10, 11, 12: output dirs now use `cfg$paths$results_dir` instead of bare `"results/"`

### Current state
- `cfg`, `stage_build_records`, `stage_clean_validate` — **passing**
- `stage_tiger_prey` — dispatched as first analysis stage with workers=1; ran 65+ min without OOM crash (good), but did not complete before session ended
- Root constraint: Windows AV scans every DLL on first load → package loading takes 30–40 min per fresh worker; bootstrap adds more time

### Next action (tomorrow)
```bash
# 1. Clear cache (session was killed mid-run)
"$RSCRIPT" -e "targets::tar_destroy(ask=FALSE)"

# 2. Re-run pipeline — expect it to run for several hours
"$RSCRIPT" run_all.R

# 3. If a stage errors (check stage_execution_log.csv), address it before continuing
tail -20 08_results/pipeline/stage_execution_log.csv

# 4. After first successful full run:
"$RSCRIPT" -e "renv::snapshot(prompt=FALSE)"
git add renv.lock && git commit -m "Snapshot renv.lock after successful full run"
```

### Shell path note
- Shell is **MSYS2** (not WSL) — drives at `/c/`, `/f/`, not `/mnt/c/`, `/mnt/f/`
- `RSCRIPT="/c/Program Files/R/R-4.4.0/bin/Rscript.exe"` (use this, not the CLAUDE.md env block above)

## Rules

- **Never edit** files under `02_data/04_raw/`, `renv.lock`, or JSON schemas in `01_config/01_schemas/`
- **Never hard-code** absolute paths — use `cfg$paths$*`
- **Always add `set.seed(42)`** at top of any new stochastic analysis script
- **Always run** `"$RSCRIPT" 05_tools/01_validate_repo.R` before committing pipeline changes
- After adding R packages: `"$RSCRIPT" -e "renv::snapshot()"` then commit `renv.lock`
- Do NOT use `plan(multisession)` inside analysis scripts — crew already provides stage-level parallelism; nested workers hang on Windows
- Python covariate extraction: pin dependencies in `requirements.txt`

## Scientific Integrity

- Do not change model thresholds, filter cutoffs, or detection parameters without explicit user instruction
- Do not suppress warnings or errors silently (`tryCatch` without logging is forbidden)
- All figures and tables must be script-derived — no manual edits to output files
- `set.seed(42)` already added to: `03_occupancy_models.R`, `04_activity_temporal_models.R`, `tiger_prey_risk_windows.R`, `tiger_human_overlap_nocturnality.R`
