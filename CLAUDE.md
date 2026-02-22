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

## Pipeline Status (as of 2026-02-22, end of day)

### What's fixed (2026-02-22 additions)
- `camtrapr_stage1.R` bug: `detectionHistory()` failed for species detected at excluded stations; fixed by filtering `rc_table` to `rownames(cam_op)` before DH loop
- Detection histories rebuilt: 214/216 raw species; all major species now complete (Tiger, Gaur, Sambar, Elephant)
- `02_data/02_interim/species_lookup.csv` (234 entries): maps 219 raw species → 74 canonical names
- `02_data/02_interim/camera_trap_data_canonical.csv`: 18,344 records with canonical species + functional_group
- `01_config/config.yml` `cleaned_data_file`: now points to canonical interim file
- `02_data/03_processed/camtrap_records/canonical_detection_history/`: 74 canonical DH matrices
- Phase2 packages installed via `renv::install()` (viridis, vegan, overlap, patchwork, etc.)
- `08_results/eda/`: 13 EDA CSV outputs from `05_tools/fast_eda.R`
- `_targets.R` `tar_make(names="stage_phase2")` shows "empty pipeline" — workaround: use `05_tools/run_phase2_direct.R`

### Previously fixed
- `workers = 1` in `_targets.R` and `config.yml` (was 2; two concurrent workers OOM'd)
- `pipeline_runtime.R` `run_script()`: now exposes `cfg` to sourced scripts; `withCallingHandlers` warning handler
- All 12 analysis scripts: `read_csv("camera_trap_data_cleaned.csv")` → `read_csv(cfg$paths$cleaned_data_file)`
- Scripts 09, 10, 11, 12: output dirs now use `cfg$paths$results_dir`

### Current state (2026-02-22)
- `stage_clean_validate` — **passing** (last run 2026-02-21)
- Phase2 (`run_phase2_direct.R`) — **in progress** (background, loading packages, ~40 min AV delay)
- 35 canonical species ready for occupancy models (script 03)
- Key EDA results: Tiger 61.7% nocturnal, Dhole strongly diurnal, all 5 large carnivores present across all 3 management units

### Next actions
```bash
# Phase2 pipeline (run_phase2_direct.R) — check if complete:
tail -20 /path/to/b4e206d.output

# Start occupancy models directly:
"$RSCRIPT" 05_tools/run_phase2_direct.R  # if not done

# Then run phase3 (occupancy models):
RSCRIPT="/c/Program Files/R/R-4.4.0/bin/Rscript.exe"
"$RSCRIPT" 05_tools/run_phase2_direct.R
# After phase2 succeeds, create run_phase3_direct.R similarly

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
