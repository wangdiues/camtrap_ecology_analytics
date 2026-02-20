# Concept Paper: Camera-Trap Ecology Analytics for Conservation Decision Support

## Working Title
From Camera-Trap Detections to Conservation Action: A Reproducible Analytics Pipeline for South-Central Bhutan

## 1. Executive Summary
This project establishes a full analytics framework to transform camera-trap detections into evidence-based conservation recommendations. It combines data cleaning, occupancy modeling, community ecology, spatial prioritization, Bayesian uncertainty quantification, and operational monitoring outputs in one reproducible workflow. The platform is designed to support protected area managers, researchers, and policy stakeholders with transparent, repeatable, and decision-ready ecological insights.

The repository implements a staged architecture: modular runners in `src/R`, analytics scripts in `src/analysis_scripts`, and orchestration through `src/pipelines/_targets.R`. Output products are structured across `results/`, `results/extended/`, `results/bayesian/`, and `results/operational/`.

## 2. Problem Statement
Camera-trap programs generate rich biodiversity data, but many projects fail to convert raw detections into robust, management-grade outputs due to fragmented workflows, inconsistent preprocessing, weak uncertainty treatment, and limited reproducibility. Conservation decisions require defensible estimates of species occurrence, detectability, spatial risk, human-wildlife interface patterns, and monitoring readiness. This project addresses that gap by integrating statistical rigor and operational usability in a single pipeline.

## 3. Goal and Objectives
**Goal:** Build and operationalize a reproducible camera-trap analytics system that delivers scientific and management outputs for conservation planning.

**Specific objectives:**
1. Standardize and validate raw camera-trap records into analysis-ready data.
2. Quantify species-level occupancy, detection, and activity patterns.
3. Model community-level structure, co-occurrence, and dynamics proxies.
4. Identify spatial hotspots, autocorrelation patterns, and connectivity priorities.
5. Integrate results into conservation ranking and uncertainty-aware recommendations.
6. Deliver Bayesian inference products and prior-sensitivity outputs.
7. Produce operational analytics for quality gates, alerting, and monitoring governance.
8. Strengthen covariate integration using local GIS layers and optional GEE-derived time-varying predictors.

## 4. Study Context and Scope
The project is designed for South-Central Bhutan camera-trap datasets, currently with approximately six months to one season of observations. The framework is optimized for single-season inference and baseline decision support, while remaining extensible to multi-season and multi-year analyses when future data becomes available.

## 5. Data Assets and Requirements
**Core required datasets:**
1. Combined raw records table.
2. Cleaned detection table with station, species, datetime, date/time, and coordinates.

**Strongly recommended supporting data:**
1. Camera effort metadata including setup and retrieval dates.
2. Station-level environmental covariates from local external layers (DEM, rivers, roads, land cover, building footprints, cadastral context).
3. Optional GEE-derived monthly covariates for NDVI/EVI, LST, precipitation, night lights, and annual land-cover class/change.
4. Species reference tables for trait and conservation status augmentation.

**Data suitability for current phase:**
1. Six-month coverage is sufficient for single-season occupancy, activity, overlap, and spatial baseline analyses.
2. Long-term trend and true dynamic occupancy are intentionally scoped out until multi-year data is available.

## 6. Methodological Framework
The project follows a stage-based analytical strategy:

1. **Data Preparation and Validation**
- Standardize species names and timestamps.
- Validate key fields, coordinate bounds, and parseability.
- Produce cleaned canonical dataset and validation summaries.

2. **Exploratory Ecology**
- Species accumulation, detection rate summaries, temporal activity distributions, and spatial descriptive patterns.
- Species suitability classification for downstream modeling.

3. **Single-Species Modeling**
- Single-season occupancy and detection modeling.
- Circular and kernel-based activity analyses.
- Temporal overlap products.

4. **Community Modeling**
- Multi-species occupancy and co-occurrence structure.
- Advanced community scripts for joint modeling pathways.
- Trait-linked and dynamic proxy analyses where data support exists.

5. **Spatial and Integrated Conservation Analytics**
- Spatial autocorrelation tests and distribution modeling workflows.
- Hotspot and corridor-oriented outputs.
- Integrated conservation priority scoring and uncertainty reporting.

6. **Extensions, Bayesian, and Operational Modules**
- Extended indicators for readiness and integrity.
- Bayesian conjugate/posterior products and sensitivity summaries.
- Operational dashboards: data quality gates, coverage classes, species network metrics, and alert status outputs.

## 7. Reproducibility and Robustness Strategy
The project uses a structured reproducibility stack:
1. Centralized stage orchestration in `targets`.
2. Config-driven paths and stage mapping in `config/config.yml`.
3. Runbook and model registry documentation in `docs/`.
4. Contract and smoke tests in `tests/`.
5. Version-locked dependency workflow via `renv`.
6. Stage-specific artifact generation with traceable outputs.

This design supports repeat execution, transparent diagnostics, and incremental refactoring without losing analytical continuity.

## 8. Expected Outputs
**Scientific outputs:**
1. Occupancy and detection estimates for target species.
2. Species activity and overlap metrics.
3. Community co-occurrence structure and trait-linked summaries.
4. Spatial hotspots and connectivity-relevant site outputs.
5. Bayesian posterior and prior-sensitivity summaries.

**Management outputs:**
1. Species and site prioritization tables.
2. Operational quality and readiness indicators.
3. Monitoring alert products for high-priority taxa.
4. Reproducible reports and scriptable rerun capability.

## 9. Innovation and Value Addition
1. End-to-end integration from raw detections to actionable recommendations.
2. Combined ecological inference and operational monitoring in one framework.
3. Practical Bayesian integration linked to training progression.
4. Clear migration path from single-season baseline to multi-year advanced models.
5. Direct compatibility with local GIS covariates and optional cloud-based Earth Engine augmentation.

## 10. Implementation Timeline (8-10 Weeks Core)
1. Week 1: Data cleaning, validation, and data contracts.
2. Weeks 2-3: EDA and summary products.
3. Weeks 3-4: Single-species occupancy and activity.
4. Weeks 4-6: Community analyses and cross-stage synthesis.
5. Weeks 6-8: Spatial modeling, integration, and prioritization.
6. Weeks 8-10: Bayesian and operational packaging, reporting, and handover.

## 11. Risks and Mitigation
1. **Data sparsity for rare species**: Use thresholds, pooling, and staged model complexity.
2. **Convergence/computation issues**: Simplify model structures and tune sampling settings.
3. **Covariate inconsistency across sources**: Enforce CRS harmonization and extraction QA.
4. **Single-season limitation**: Frame inference as baseline and avoid unsupported trend claims.
5. **Reproducibility drift**: Maintain lockfile discipline, tests, and documented run protocol.

## 12. Ethical and Governance Considerations
1. Protect sensitive species location details in public outputs.
2. Maintain data provenance and immutable raw-data policy.
3. Ensure transparent uncertainty communication to avoid overconfident decisions.
4. Align dissemination with conservation agency data-sharing norms.

## 13. Success Indicators
1. Cleaned dataset with validated schema and zero critical field failures.
2. Successful stage execution with reproducible outputs.
3. Occupancy/activity outputs for prioritized species with uncertainty.
4. Spatial and operational deliverables used in management discussions.
5. Documented rerun capability by third-party analyst using repository instructions.

## 14. Conclusion
This concept proposes a practical, scientifically grounded, and operationally useful camera-trap analytics platform. It is strong enough for immediate single-season conservation decisions and structured for long-term expansion into dynamic, spatio-temporal, and advanced Bayesian ecology as data accumulates.
