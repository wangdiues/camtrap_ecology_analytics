# Architecture

## Goal

Deliver a reproducible, stage-based camera-trap analytics pipeline with one canonical execution path.

## Layers

1. `src/analysis_scripts/` (stage analysis logic)
   - Analysis scripts are the implementation base. Each is a self-contained R script executed by its stage runner.

2. `src/R/` (stage runners and shared runtime)
   - `pipeline_runtime.R` — config loading, preflight validation, script execution, artifact management, and execution logging.
   - `stage_registry.R` — single source of truth for stage name ↔ target name mappings, used by all entry points.
   - Special stage runners (`02_merge_metadata.R`, `03_clean_validate.R`, `04_covariates.R`) contain real module logic.
   - All other stages dispatch generically through `run_stage()` in `pipeline_runtime.R`.

3. `src/pipelines/_targets.R` (orchestration)
   - Defines the pipeline DAG via an explicit `stage_deps` map.
   - Stages with the same upstream target run in parallel.
   - Provides one graph and one run command.

4. `config/config.yml` (runtime configuration)
   - Paths, stage-to-script mappings, and runtime flags.

## Execution Flow

```
run_all.R / run_stage.R
  → targets::tar_make(script = "src/pipelines/_targets.R")
    → stage runners in src/R/
      → scripts in src/analysis_scripts/
```

## Pipeline DAG

```
cfg → build_records → clean_validate ─┬─ phase2
                                       ├─ phase3 ─┬─ phase4 ─ phase5 ─ extensions ─┐
                                       │           └─ bayesian ──────────────────────→ operational
                                       ├─ covariates ──────────→ (phase5) ───────────┘
                                       ├─ behaviormap ──────────────────────────────→ operational
                                       ├─ tiger_prey ───────────────────────────────→ operational
                                       └─ tiger_human ──────────────────────────────→ operational
```

## Design Choices

- Keep legacy scripts intact to reduce migration risk; use runners for incremental refactoring.
- Centralize script path mapping in `config/config.yml` so stage wiring is explicit and code-free.
- Define stage names/target names once in `stage_registry.R` to avoid drift across entry points.
- Use an explicit dependency map in `_targets.R` rather than a sequential chain, enabling parallel execution of independent stages.
- All stages read cleaned data from `cfg$paths$cleaned_data_file` — no root-level copies.
- Stage execution metadata is appended to `results/pipeline/stage_execution_log.csv` after each run.
