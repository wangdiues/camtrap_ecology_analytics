# Complete Camera Trap Analysis Project Guideline

This document incorporates your end-to-end framework from raw camera-trap detections to conservation action.

## Objective

Transform camera-trap detections into reproducible, conservation-relevant inference across:
- single-species models
- community dynamics
- landscape and spatial planning
- uncertainty-aware prioritization

## Core Pipeline (8-10 weeks)

1. `Phase 1` Data preparation and validation
2. `Phase 2` Exploratory analysis
3. `Phase 3` Single-species models
4. `Phase 4` Community-level models
5. `Phase 5` Spatial and integrated conservation planning

## Advanced Extensions

- Bayesian hierarchical modeling
- machine-learning habitat/species classifiers
- individual identification and spatial capture-recapture
- climate vulnerability projections
- real-time monitoring and alert logic

## Technical Stack

- Core: `dplyr`, `readr`, `tidyr`, `lubridate`, `ggplot2`
- Occupancy: `unmarked`, `spOccupancy`, `ubms`
- Community: `Hmsc`, `GJAM`, `boral`
- Spatial: `sf`, `terra`, `spdep`, `gstat`
- Bayesian: `rjags`, `coda`, `brms`
- Network: `igraph`

## Quality Standards

- occupancy convergence and diagnostics
- model-fit checks and residual checks
- spatial autocorrelation diagnostics
- prior sensitivity and predictive performance checks
- reproducible outputs with stage-level provenance

## Data Readiness Minimums

- at least 20 sites for basic occupancy
- at least 50 sites preferred for community models
- at least 6 months coverage for occupancy season models
- species selection by detection support (rare/common thresholds)

## Repository Mapping

- stage orchestration: `src/pipelines/_targets.R`
- stage analyses: `src/analysis_scripts/`
- outputs: `results/`, `results/extended/`, `results/bayesian/`
- operational guidance: `docs/runbook.md`, `docs/model_registry.md`

## Governance and Maintenance

1. Keep raw data immutable.
2. Record output provenance by stage.
3. Add tests for schema and model smoke checks.
4. Version control scripts and docs together.
5. Re-run and compare annual updates as new data arrives.
