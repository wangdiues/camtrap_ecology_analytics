---
title: 'camtrap_ecology_analytics: A Reproducible Pipeline for Camera-Trap Community Ecology'
tags:
  - R
  - ecology
  - camera traps
  - occupancy modelling
  - community ecology
  - reproducibility
  - wildlife monitoring
authors:
  - name: Pema Khandu
    orcid: 0000-0000-0000-0000
    affiliation: 1
  - name: Singye Wangmo
    orcid: 0000-0000-0000-0000
    affiliation: 1
affiliations:
  - name: College of Natural Resources, Royal University of Bhutan, Lobesa, Bhutan
    index: 1
date: 21 April 2026
bibliography: paper.bib
---

# Summary

`camtrap_ecology_analytics` is a reproducible, end-to-end analytical pipeline for camera-trap ecology studies, written in R and built on the `targets` framework [@landau2021] with `crew` stage-level parallelism [@landau2023crew]. The pipeline ingests raw camera-trap detection records, applies quality control, constructs detection histories, fits single-species and multi-species occupancy models, computes community ecology metrics, estimates diel activity patterns, performs spatial conservation prioritisation, and produces publication-ready figures (300 DPI) and auditable CSV outputs — all from a single `make pipeline` command.

Applied to a monitoring network of 149 camera-trap stations across three protected areas in South-Central Bhutan (2022 survey season), the pipeline processed 400,726 raw images capturing 73 mammalian and avian species and produced 331 output files (159 PNG figures + 126 CSV tables) across 19 analytical stages. The pipeline includes a novel Behavioural Early Warning System (BEWS) index that synthesises five behavioural indicators into a composite disturbance metric per monitoring station.

Package management is handled by `renv` [@ushey2024renv], containerisation by Docker [@merkel2014docker], and deterministic reproducibility is verified through two-pass MD5 checksum rebuild comparison. The codebase comprises 22 analysis scripts, 22 infrastructure tools, and 7 test files with 29+ assertions.

# Statement of Need

Camera-trap surveys are now the primary tool for monitoring terrestrial vertebrate communities in tropical and subtropical forests [@oconnell2011camera]. While the R ecosystem offers excellent individual packages — `CamtrapR` for data management [@niedballa2016camtrapr], `unmarked` for hierarchical occupancy models [@fiske2011unmarked; @mackenzie2002estimating], `overlap` for temporal activity estimation [@meredith2014overlap; @ridout2009overlap], `vegan` for community ordination [@oksanen2022vegan], and `sf`/`terra` for spatial analysis [@pebesma2018sf; @hijmans2023terra] — researchers must write extensive custom glue code to chain these analyses together. This ad hoc scripting is error-prone, rarely portable, and difficult to reproduce.

Existing platforms address only portions of the workflow. `CamtrapR` handles image organisation and generates species-by-station matrices but includes no modelling functionality. Wildlife Insights provides cloud-based species identification but offers limited analytical flexibility and is not open-source. `trapper` manages camera-trap databases but provides no analytical pipeline.

`camtrap_ecology_analytics` fills this gap by providing a fully integrated, DAG-based pipeline that chains data ingestion through occupancy modelling, community ecology, behavioural analysis, and spatial conservation prioritisation into a single reproducible workflow. The software targets PhD students, conservation agency analysts, and long-term monitoring programme coordinators who need auditable, reproducible analytical results from camera-trap surveys.

![**Figure 1.** Pipeline architecture showing 19 analytical stages organised as a directed acyclic graph (DAG), from raw data ingestion through synthesis and advanced modelling. The pipeline is managed by the `targets` framework with `crew` parallelism and produces 331 output files.](figures/fig1_pipeline_architecture.png)

# Architecture

The pipeline is organised as a `targets` DAG (`_targets.R`) where each node represents an analytical stage executed as an independent R script. The `crew` controller provides stage-level parallelism with configurable worker counts via `config.yml`, avoiding the nested `future::plan(multisession)` deadlocks that afflict Windows R installations.

**Core components:**

- **Stage registry** (`stage_registry.R`): A single source of truth mapping 19 stage names to their target identifiers and script paths. Adding a new analysis requires only registering the stage name and script.
- **Configuration** (`config.yml`): All paths, options, and stage script mappings are centralised. No absolute paths are hard-coded in analysis scripts.
- **Pipeline runtime** (`pipeline_runtime.R`): Provides `init_pipeline_logging()`, `capture_session_info()`, and `write_error_log()` functions. Every stage execution produces a timestamped `sessionInfo()` snapshot and structured error log.
- **Schema validation**: JSON schemas in `01_config/01_schemas/` enforce input data contracts, catching malformed data before analysis begins.

**Reproducibility infrastructure:**

- `renv` lockfile pins all 329 R package records for exact environment reconstruction [@ushey2024renv]
- `Dockerfile` and `docker-compose.yml` containerise the full environment; `docker-compose up` executes the pipeline [@merkel2014docker]
- `verify_determinism.R` runs the pipeline twice with independent caches and compares MD5 checksums of all outputs
- `preflight_check.R` validates the compute environment before execution
- `input_data_hashing.R` generates MD5 fingerprints of all input data files
- `Makefile` provides standardised entry points: `make pipeline`, `make test`, `make validate`, `make determinism`

**Testing:**

Seven test files (`testthat` framework; @wickham2011testthat) cover architecture validation, data contract enforcement, cleaning logic, model smoke tests, output existence, statistical sanity checks, and figure integrity — 29+ assertions total, executed via `make test` or `Rscript 04_tests/testthat.R`.

# Key Features

**Analytical breadth.** The pipeline implements 19 analytical stages spanning single-species and multi-species occupancy modelling [@mackenzie2002estimating; @fiske2011unmarked], Bayesian occupancy estimation, diel activity analysis with temporal overlap coefficients (Dhat4; @ridout2009overlap), NMDS ordination with environmental fitting, species co-occurrence null models [@veech2013probabilistic], spatial disturbance gradients, N-mixture abundance models, two-species interaction occupancy, mark-recapture (SECR), and a novel Behavioural Early Warning System (BEWS) composite index.

**Reproducibility guarantees.** Beyond standard `renv` lockfile reproducibility, the pipeline provides deterministic verification: a two-pass rebuild tool compares MD5 checksums of every output file between independent runs, confirming bit-identical results. Docker containerisation ensures environment portability across operating systems.

**Configuration-driven design.** All analysis parameters, file paths, and stage definitions are centralised in `config.yml`. Adapting the pipeline to a new study area requires only updating configuration entries and providing data in the expected schema — no source code modification is needed.

**Publication-ready outputs.** All figures are saved at 300 DPI with consistent `theme_bw(base_size = 12)` styling. CSV outputs include full column headers and are immediately usable in manuscript preparation.

![**Figure 2.** Feature comparison between `camtrap_ecology_analytics` and existing camera-trap software tools. Green cells indicate full support, orange indicates partial support, and red indicates no support.](figures/fig2_feature_comparison.png)

# Availability and Documentation

The source code is available on GitHub under the MIT license. Documentation includes a comprehensive runbook (`06_docs/runbook.md`), API reference (`06_docs/api_reference.md`), data dictionary (`06_docs/data_dictionary.md`), performance tuning guide (`06_docs/performance_tuning.md`), and contribution guidelines (`CONTRIBUTING.md`). Citation metadata is provided in `CITATION.cff`.

# Acknowledgements

We thank the field teams at Phrumsengla National Park (PWS), Royal Manas National Park (RMNP), and Sakteng Wildlife Sanctuary (SFD) who deployed and maintained the 149 camera-trap stations during the 2022 survey season. We acknowledge the R Core Team [@rcoreteam2024] and the authors of all R packages used in this pipeline.

# References
