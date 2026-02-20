# Architecture

## Goal

Deliver a reproducible, stage-based camera-trap analytics pipeline with one canonical execution path.

## Layers

1. `src/analysis_scripts/` (stage analysis logic)
- Stage analysis scripts retained as the implementation base while modular refactoring progresses.

2. `src/R/` (modular stage runners)
- Small wrappers around legacy scripts.
- Common config loading and script execution helpers.
- Central stage registry in `src/R/stage_registry.R` used by all entrypoints.
- Preflight config validation checks stage scripts before execution.
- Stage execution log written to `results/pipeline/stage_execution_log.csv`.

3. `src/pipelines/_targets.R` (orchestration)
- Defines stage order and dependencies.
- Provides one pipeline graph and one run command.
- Includes the `extensions` stage for advanced analytics products in `results/extended/`.
- Includes the `bayesian` stage for Bayesian outputs in `results/bayesian/`.
- Includes the `operational` stage for monitoring/network/quality artifacts in `results/operational/`.

4. `config/config.yml` (runtime configuration)
- Paths, stage script mapping, and runtime flags.

## Execution Flow

`run_all.R` -> `targets::tar_make(script = "src/pipelines/_targets.R")` -> stage runners in `src/R` -> scripts in `src/analysis_scripts/`.

## Design Choices

- Keep legacy scripts intact to reduce migration risk.
- Use wrappers for incremental refactoring.
- Centralize script path mapping in config so stage wiring is explicit.
- Define stage names/target names once in a registry to avoid drift.
