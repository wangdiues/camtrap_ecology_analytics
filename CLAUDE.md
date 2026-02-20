# CLAUDE.md

Camera-trap ecological analytics pipeline for South-Central Bhutan wildlife data.
Full architecture: `docs/architecture.md`. Operations: `docs/runbook.md`.

## Commands

```bash
Rscript run_all.R                          # full pipeline
Rscript run_stage.R <stage>               # single stage
Rscript 04_tests/testthat.R               # all tests
Rscript 05_tools/01_validate_repo.R       # repo integrity
Rscript -e "targets::tar_manifest(script='03_src/03_pipelines/_targets.R')"
```

Stages: `clean_validate`, `covariates`, `phase2`, `phase3`, `phase4`, `phase5`,
`behaviormap`, `tiger_prey`, `tiger_human`, `extensions`, `bayesian`, `operational`

## Key Files

| File | Role |
|------|------|
| `03_src/01_R/stage_registry.R` | Stage ↔ target name mapping (single source of truth) |
| `03_src/03_pipelines/_targets.R` | targets DAG |
| `01_config/config.yml` | Stage scripts, paths, options |
| `03_src/01_R/pipeline_runtime.R` | Config loading, execution, artifact management |

## Rules

- **Never edit** files under `data/raw/`, `renv.lock`, or JSON schemas in `config/schemas/`
- **Never hard-code** absolute paths — use `cfg$paths$*`
- **Always add `set.seed()`** at the top of any new analysis script that uses random sampling or stochastic models
- **Always run** `Rscript tools/validate_repo.R` before committing pipeline changes
- After adding R packages run `Rscript finalize_lockfile.R` to update `renv.lock`
- Python covariate extraction: pin dependencies in `requirements.txt`

## Scientific Integrity

- Do not change model thresholds, filter cutoffs, or detection parameters without explicit user instruction
- Do not suppress warnings or errors silently (`tryCatch` without logging is forbidden)
- All figures and tables must be script-derived — no manual edits to output files
- Reproducibility gap: analysis scripts currently lack `set.seed()` — flag this when touching any stochastic script
