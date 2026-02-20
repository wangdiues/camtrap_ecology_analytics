# Publication Strategy: Tier-Targeted Paper Portfolio

**Project:** camtrap_ecology_analytics  
**Study Area:** South-Central Bhutan (RMNP + PWS + SFD)  
**Data:** 18,350 detections, 149 stations, 350 days  
**Author:** Wangdi  
**Date:** 2026-02-19

---

## Executive Summary

This document outlines a **6-paper publication strategy** targeting **3 Tier 1 journals** (impact factor 4.0–5.5) and **3 Mid-Tier journals** (impact factor 2.5–4.0). Each paper addresses a distinct ecological scale:

| Paper | Ecological Scale | Core Question | Target Journal |
|-------|------------------|---------------|----------------|
| **A** | Species-level | Does human pressure filter tiger occupancy? | *Ecological Applications* |
| **B** | Interaction-level | How do tigers, prey, and humans partition space-time? | *Journal of Animal Ecology* |
| **C** | Community-level | Does disturbance restructure the mammal community? | *Ecography* |
| **D** | Spatial | Where are high-probability areas under uncertainty? | *Landscape Ecology* |
| **E** | Methodological | Can behavioral shifts serve as early warnings? | *Methods in Ecology and Evolution* |
| **F** | Technical | How to build reproducible camera-trap pipelines? | *JOSS / Ecological Informatics* |

**Strategic Advantage:** This portfolio demonstrates expertise in (1) theoretical ecology, (2) applied conservation, (3) statistical modeling, and (4) reproducible science — ideal for a strong doctoral dissertation.

---

## 🥇 TIER 1 PAPERS (3)

---

### Paper A: Hierarchical Occupancy and Human Pressure Filtering of Tigers

#### Core Focus

Single-season hierarchical occupancy modeling testing:
- Effect of human disturbance (roads, settlements, night lights)
- Habitat covariates (elevation, forest cover)
- Detection heterogeneity

#### Key Questions

| # | Question | Hypothesis |
|---|----------|------------|
| 1 | Does human pressure reduce occupancy probability? | ψ declines with increasing HUI (Human Use Intensity) |
| 2 | Does disturbance influence detection probability? | p is lower in high-disturbance areas (behavioral avoidance) |
| 3 | Is occupancy spatially structured beyond covariates? | Residual spatial autocorrelation indicates unmeasured drivers |

#### Data Requirements

| Data Type | Status | Source |
|-----------|--------|--------|
| Detection history | ✅ Ready | `camera_trap_data_cleaned.csv` |
| Station coordinates | ✅ Ready | `station_metadata_refined.xlsx` |
| **Elevation** | ⚠️ Needs extraction | `data/external/dem/` |
| **Forest cover** | ⚠️ Needs extraction | `data/external/Land Use Land Cover 2020/` |
| **Distance to road** | ⚠️ Needs extraction | `data/external/road_network_bhutan/` |
| **Distance to settlement** | ⚠️ Needs extraction | `data/external/cadastral_2022/` |

#### Analysis Pipeline

```r
# Stage 3: Occupancy Models
library(unmarked)

# 1. Create detection history (monthly occasions for tiger)
det_history <- create_detection_history("Tiger", sampling_days = 30)

# 2. Extract covariates
covariates <- read.csv("data/interim/station_covariates.csv")

# 3. Fit hierarchical models
models <- list(
  null = occu(~ 1 ~ 1, data = umf),
  human = occu(~ HUI ~ HUI, data = umf),
  habitat = occu(~ effort ~ elevation + forest, data = umf),
  full = occu(~ effort + HUI ~ elevation + forest + dist_road, data = umf)
)

# 4. Model selection
aic_table <- aictab(models, modnames = names(models))

# 5. Spatial residuals
check_spatial_autocorrelation(residuals(best_model))
```

#### Required Outputs

| Output | File | Purpose |
|--------|------|---------|
| Detection history matrix | `results/phase3/tiger_detection_history.csv` | Model input |
| Model selection table | `results/phase3/occupancy_aictab.csv` | Main results |
| Occupancy estimates | `results/phase3/occupancy_estimates.csv` | Main results |
| Covariate coefficients | `results/phase3/occupancy_coefs.csv` | Interpretation |
| Spatial residual map | `results/phase3/spatial_residuals.png` | Model diagnostics |
| Occupancy prediction map | `results/phase3/occupancy_surface.png` | Conservation application |

#### Manuscript Structure

| Section | Content | Word Count |
|---------|---------|------------|
| Abstract | Structured (Background, Methods, Results, Conclusions) | 250 |
| Introduction | Human-carnivore coexistence, occupancy framework, hypotheses | 1,200 |
| Methods | Study area, camera-trap design, hierarchical models, covariates | 1,500 |
| Results | Model selection, occupancy estimates, covariate effects, spatial structure | 1,500 + 4 figures |
| Discussion | Human pressure filtering, conservation implications, limitations | 2,000 |
| Acknowledgements, References | — | 500 |
| **Total** | — | **~7,000** |

#### Figures Required

| Figure | Description |
|--------|-------------|
| Fig 1 | Study area map with station locations |
| Fig 2 | Occupancy probability surface (spatial prediction) |
| Fig 3 | Covariate effect plots (ψ vs. HUI, elevation, forest) |
| Fig 4 | Spatial residual autocorrelation (Moran's I correlogram) |

#### Tables Required

| Table | Content |
|-------|---------|
| Table 1 | Survey effort summary (stations, trap-nights, detections) |
| Table 2 | Model selection table (AICc, ΔAIC, weights) |
| Table 3 | Occupancy and detection estimates with 95% CIs |
| Table 4 | Covariate coefficients with standard errors |

#### Timeline

| Week | Task |
|------|------|
| 1 | Run covariate extraction (`tools/extract_covariates.R`) |
| 2 | Run Phase 3 occupancy models, verify outputs |
| 3 | Generate figures and tables |
| 4 | Write first draft (Methods + Results) |
| 5 | Write Introduction + Discussion |
| 6 | Co-author review, revisions |
| 7 | Submit to *Ecological Applications* |

#### Acceptance Probability

| Factor | Assessment |
|--------|------------|
| **Novelty** | ✅ First tiger occupancy in this landscape |
| **Conservation relevance** | ✅ High (human-carnivore conflict) |
| **Methodological rigor** | ✅ Hierarchical modeling, spatial diagnostics |
| **Data quality** | ✅ 18K detections, 149 stations |
| **Limitation** | ⚠️ Single season (must frame carefully) |
| **Overall** | **60–70% acceptance** (if well-executed) |

---

### Paper B: Spatio-Temporal Risk Partitioning Between Tigers, Prey, and Humans

#### Core Focus

Integrated temporal and spatial overlap modeling combining:
- Tiger-prey overlap
- Tiger-human partitioning
- Lagged return analysis
- Activity kernels
- Spatial context

#### Key Questions

| # | Question | Hypothesis |
|---|----------|------------|
| 1 | When are prey most vulnerable? | Vulnerability peaks during tiger activity peaks |
| 2 | Do tigers temporally avoid humans? | Tigers shift to nocturnality in high-human areas |
| 3 | Are risk windows spatially clustered? | High-risk stations cluster in core habitat |

#### Data Requirements

| Data Type | Status | Source |
|-----------|--------|--------|
| Tiger detections | ✅ Ready (183) | `camera_trap_data_cleaned.csv` |
| Prey detections | ✅ Ready (8,649 combined) | Same |
| Human detections | ✅ Ready (1,356) | Same |
| Station coordinates | ✅ Ready | `station_metadata_refined.xlsx` |
| Temporal data | ✅ Ready | `DateTimeOriginal` |

#### Analysis Pipeline

```r
# Stage 7: Tiger-Prey Risk Windows
library(overlap)
library(survival)
library(circular)

# 1. Activity density curves
tiger_activity <- getDensity(tiger_times, adjust = 1.2)
prey_activity <- getDensity(prey_times, adjust = 1.2)

# 2. Overlap coefficient
delta_1 <- overlapEst(tiger_times, prey_times, type = 1)

# 3. Time-to-return (survival analysis)
surv_obj <- Surv(time = return_time, event = returned)
cox_model <- coxph(surv_obj ~ species + habitat + time_of_day)

# 4. Risk windows
risk_ratio <- post_tiger_prey / expected_prey

# 5. Nocturnality index
NI_tiger_low_human <- sum(tiger_night_low) / sum(tiger_low_human)
NI_tiger_high_human <- sum(tiger_night_high) / sum(tiger_high_human)
nocturnality_shift <- NI_tiger_high_human - NI_tiger_low_human
```

#### Required Outputs

| Output | File | Purpose |
|--------|------|---------|
| Activity density curves | `results/tiger_prey/activity_curves.png` | Main figure |
| Overlap coefficients | `results/tiger_prey/overlap_table.csv` | Main results |
| Time-to-return curves | `results/tiger_prey/survival_curves.png` | Main figure |
| Risk ratios by window | `results/tiger_prey/risk_windows.csv` | Main results |
| Vulnerability index | `results/tiger_prey/vulnerability_by_species.csv` | Main results |
| Nocturnality shift | `results/tiger_human/nocturnality_comparison.csv` | Main results |
| Spatial risk map | `results/tiger_prey/risk_surface.png` | Conservation application |

#### Manuscript Structure

| Section | Content | Word Count |
|---------|---------|------------|
| Abstract | Structured | 250 |
| Introduction | Predator-prey theory, landscape of fear, temporal partitioning | 1,400 |
| Methods | Activity analysis, overlap, survival analysis, risk windows | 1,600 |
| Results | Activity curves, overlap, time-to-return, risk windows, nocturnality | 1,800 + 5 figures |
| Discussion | Risk partitioning mechanisms, coexistence, conservation | 2,200 |
| Acknowledgements, References | — | 500 |
| **Total** | — | **~7,750** |

#### Figures Required

| Figure | Description |
|--------|-------------|
| Fig 1 | Activity density curves (tiger, prey, human) |
| Fig 2 | Overlap coefficient by species pair (forest plot) |
| Fig 3 | Kaplan-Meier survival curves (time-to-return) |
| Fig 4 | Risk ratio by time window (bar plot) |
| Fig 5 | Spatial risk map (hotspots) |

#### Tables Required

| Table | Content |
|-------|---------|
| Table 1 | Species detection summary (n events, stations) |
| Table 2 | Overlap coefficients with 95% CIs |
| Table 3 | Time-to-return (RT50) by species |
| Table 4 | Nocturnality index by human disturbance level |

#### Timeline

| Week | Task |
|------|------|
| 1 | Run BehaviorMap + Tiger-Prey + Tiger-Human stages |
| 2 | Generate activity curves, overlap coefficients |
| 3 | Run survival analysis, risk windows |
| 4 | Create spatial risk map |
| 5 | Write Methods + Results |
| 6 | Write Introduction + Discussion |
| 7 | Co-author review |
| 8 | Submit to *Journal of Animal Ecology* |

#### Acceptance Probability

| Factor | Assessment |
|--------|------------|
| **Novelty** | ✅ Integrates space + time + behavior + disturbance |
| **Theoretical contribution** | ✅ Landscape of fear framework |
| **Methodological integration** | ✅ Activity + survival + overlap |
| **Data quality** | ✅ Strong (183 tiger, 8K prey detections) |
| **Limitation** | ⚠️ Single season (frame as seasonal partitioning) |
| **Overall** | **65–75% acceptance** (strongest Tier 1 candidate) |

---

### Paper C: Multi-Species Occupancy Reveals Community Filtering Along a Disturbance Gradient

#### Core Focus

Multi-species occupancy (MSOM or JSDM) testing:
- Disturbance filtering hypothesis
- Trait-mediated responses
- Latent correlation structure

#### Key Questions

| # | Question | Hypothesis |
|---|----------|------------|
| 1 | Does disturbance restructure community composition? | Species richness declines with HUI |
| 2 | Are carnivores and ungulates responding differently? | Carnivores more sensitive to disturbance |
| 3 | Are correlations driven by shared habitat or disturbance? | Residual correlations indicate biotic interactions |

#### Data Requirements

| Data Type | Status | Source |
|-----------|--------|--------|
| Multi-species detections | ✅ Ready | `camera_trap_data_cleaned.csv` |
| Station coordinates | ✅ Ready | `station_metadata_refined.xlsx` |
| **Elevation** | ⚠️ Needs extraction | `data/external/dem/` |
| **Forest cover** | ⚠️ Needs extraction | `data/external/Land Use Land Cover 2020/` |
| **HUI** | ✅ Can calculate | Human detections / trap-nights |

#### Analysis Pipeline

```r
# Stage 4: Community Models
library(Hmsc)
library(GJAM)
library(spOccupancy)

# 1. Select species (≥300 detections, ≥15 stations)
selected_species <- c("Tiger", "Leopard", "Barking Deer", "Sambar Deer", 
                      "Gaur", "Wild Pig", "Elephant", "Himalayan Serow")

# 2. Create multi-species detection history
det_matrix <- create_multispecies_history(selected_species, sampling_days = 30)

# 3. Fit JSDM
jsdm_model <- Hmsc(
  Y = det_matrix,
  X = covariates,  # elevation, forest, HUI
  studyDesign = data.frame(station = 1:149),
  ranLevels = list(station = HmscRandomEffect(1:149))
)

# 4. MCMC sampling
jsdm_model <- sampleMcmc(jsdm_model, nSamples = 1000, thin = 10)

# 5. Variance partitioning
varpart <- computeVariancePartitioning(jsdm_model)

# 6. Species correlation matrix
cor_matrix <- getCorrelationMatrix(jsdm_model)
```

#### Required Outputs

| Output | File | Purpose |
|--------|------|---------|
| Species correlation matrix | `results/phase4/jsdm_correlations.csv` | Main results |
| Variance partitioning | `results/phase4/variance_partitioning.csv` | Main results |
| Environmental coefficients | `results/phase4/environmental_coefs.csv` | Main results |
| Community composition map | `results/phase4/community_surface.png` | Conservation application |
| Trait-mediated response plot | `results/phase4/trait_response.png` | Theory |

#### Manuscript Structure

| Section | Content | Word Count |
|---------|---------|------------|
| Abstract | Structured | 250 |
| Introduction | Community assembly, disturbance filtering, trait-mediated responses | 1,500 |
| Methods | JSDM framework, species selection, covariates, MCMC | 1,800 |
| Results | Correlation matrix, variance partitioning, environmental responses | 2,000 + 5 figures |
| Discussion | Community filtering, trait mediation, conservation | 2,500 |
| Acknowledgements, References | — | 500 |
| **Total** | — | **~8,550** |

#### Figures Required

| Figure | Description |
|--------|-------------|
| Fig 1 | Conceptual framework (disturbance filtering hypothesis) |
| Fig 2 | Species correlation matrix (heatmap) |
| Fig 3 | Variance partitioning (environment vs. biotic) |
| Fig 4 | Environmental response coefficients (forest plot) |
| Fig 5 | Community composition surface (spatial prediction) |

#### Tables Required

| Table | Content |
|-------|---------|
| Table 1 | Species selection summary (detections, stations) |
| Table 2 | MCMC diagnostics (convergence, effective sample size) |
| Table 3 | Variance partitioning by species group |
| Table 4 | Trait-mediated responses (body mass, diet, habitat) |

#### Timeline

| Week | Task |
|------|------|
| 1 | Run covariate extraction |
| 2 | Run Phase 4 JSDM models (computationally intensive) |
| 3 | Verify MCMC convergence, generate outputs |
| 4 | Create figures and tables |
| 5 | Write Methods + Results |
| 6 | Write Introduction + Discussion |
| 7 | Co-author review |
| 8 | Submit to *Ecography* |

#### Acceptance Probability

| Factor | Assessment |
|--------|------------|
| **Novelty** | ✅ First JSDM for Bhutan mammal community |
| **Theoretical contribution** | ✅ Disturbance filtering framework |
| **Methodological sophistication** | ✅ Hierarchical JSDM with MCMC |
| **Data quality** | ✅ 8 species, 149 stations |
| **Limitation** | ⚠️ MCMC convergence may be challenging |
| **Overall** | **55–65% acceptance** (depends on model fit) |

---

## 🥈 MID-TIER PAPERS (3)

---

### Paper D: Spatial Probability Gradients and Prioritization Under Uncertainty

#### Core Focus

- Spatial occupancy interpolation
- Autocorrelation modeling
- Uncertainty propagation into site ranking

#### Target Journal

*Landscape Ecology* (IF: 4.3) or *Diversity and Distributions* (IF: 4.0)

#### Data Requirements

| Data Type | Status | Source |
|-----------|--------|--------|
| Occupancy estimates | ⏳ From Paper A | `results/phase3/` |
| Station coordinates | ✅ Ready | — |
| **Raster covariates** | ⚠️ Needs extraction | `data/external/` |

#### Analysis Pipeline

```r
# Stage 5: Spatial Analysis
library(spOccupancy)
library(sf)
library(terra)

# 1. Fit spatial occupancy model
spOccup_model <- spOccupancy(
  det = det_history,
  coords = station_coords,
  X = covariates,
  priors = list(),
  n.batch = 100,
  n.threads = 4
)

# 2. Predict to raster grid
predictions <- predict(spOccup_model, X_new = raster_stack)

# 3. Uncertainty quantification
uncertainty_map <- sd(predictions)

# 4. Site prioritization
priority_score <- predictions / uncertainty_map
```

#### Required Outputs

| Output | File | Purpose |
|--------|------|---------|
| Spatial occupancy surface | `results/phase5/occupancy_raster.tif` | Main product |
| Uncertainty map | `results/phase5/uncertainty_raster.tif` | Main product |
| Priority ranking | `results/phase5/priority_sites.csv` | Conservation application |
| Corridor network | `results/phase5/corridors.graphml` | Conservation application |

#### Timeline

| Week | Task |
|------|------|
| 1–2 | Depends on Paper A completion |
| 3–4 | Spatial modeling, prediction |
| 5–6 | Write manuscript |
| 7 | Submit |

#### Acceptance Probability

**50–60%** — Depends on novelty of uncertainty propagation approach.

---

### Paper E: BehaviorMap: Early-Warning Behavioral Indicators from Camera-Trap Data

#### Core Focus

- Composite behavioral index (BEWS)
- Sensitivity testing
- Simulation validation

#### Target Journal

*Methods in Ecology and Evolution* (IF: 6.2) — if validated strongly  
Otherwise: *Ecological Informatics* (IF: 4.0)

#### Data Requirements

| Data Type | Status | Source |
|-----------|--------|--------|
| All detections | ✅ Ready | `camera_trap_data_cleaned.csv` |
| Behavioral data | ✅ Ready | Temporal + spatial patterns |

#### Analysis Pipeline

```r
# Stage 6: BehaviorMap
library(entropy)
library(survival)
library(circular)

# 1. Calculate 5 indicators
PAI <- predator_activity_index()
RT50 <- return_time_50()
dH <- entropy_change()
FDI <- functional_dispersion()
DPG <- displacement_gradient()

# 2. Composite BEWS score
BEWS <- PAI + RT50 + dH + FDI + DPG

# 3. Sensitivity analysis
sensitivity_results <- test_weights(c(1, 0.5, 2))

# 4. Simulation validation
sim_results <- validate_with_simulated_data()
```

#### Required Outputs

| Output | File | Purpose |
|--------|------|---------|
| BEWS composite time series | `results/behaviormap/bews_timeseries.csv` | Main results |
| Alert status | `results/behaviormap/alert_status.csv` | Main results |
| Sensitivity analysis | `results/behaviormap/sensitivity.csv` | Methods validation |
| Simulation validation | `results/behaviormap/simulation_results.csv` | Methods validation |

#### Timeline

| Week | Task |
|------|------|
| 1 | Run BehaviorMap stage |
| 2 | Sensitivity analysis, simulation |
| 3–4 | Write manuscript |
| 5 | Submit |

#### Acceptance Probability

**40–50%** for *MEE* (requires strong validation)  
**60–70%** for *Ecological Informatics*

---

### Paper F: Reproducible Camera-Trap Analytics Pipeline Using targets

#### Core Focus

- Pipeline architecture
- Artifact traceability
- Detection-history reproducibility

#### Target Journal

*Journal of Open Source Software (JOSS)* (IF: 4.0) or *Ecological Informatics* (IF: 4.0)

#### Data Requirements

| Data Type | Status | Source |
|-----------|--------|--------|
| Pipeline code | ✅ Ready | `src/pipelines/_targets.R`, `run_all.R` |
| Test suite | ⚠️ Partial | `tests/` (3 files) |
| Documentation | ✅ Ready | `docs/` |

#### Required Outputs

| Output | File | Purpose |
|--------|------|---------|
| Pipeline diagram | `reports/pipeline_architecture.png` | Paper figure |
| Test coverage report | `reports/test_coverage.md` | Paper table |
| Reproducibility checklist | `reports/reproducibility_checklist.md` | Paper supplement |

#### Timeline

| Week | Task |
|------|------|
| 1 | Add CI/CD (GitHub Actions) |
| 2 | Populate renv.lock, test all stages |
| 3 | Write JOSS paper (2 pages) |
| 4 | Submit |

#### Acceptance Probability

**70–80%** for *JOSS* (software must function correctly)  
**50–60%** for *Ecological Informatics*

---

## 📊 Portfolio Summary

### Paper Status Matrix

| Paper | Title | Tier | Target Journal | Data Ready | Covariates Needed | Timeline |
|-------|-------|-----|----------------|------------|-------------------|----------|
| **A** | Tiger Occupancy + Human Pressure | 🥇 | *Ecological Applications* | 80% | ✅ Yes | 7 weeks |
| **B** | Spatio-Temporal Risk Partitioning | 🥇 | *Journal of Animal Ecology* | 100% | ❌ No | 8 weeks |
| **C** | Community Filtering (JSDM) | 🥇 | *Ecography* | 80% | ✅ Yes | 8 weeks |
| **D** | Spatial Prioritization | 🥈 | *Landscape Ecology* | 60% | ✅ Yes | 7 weeks |
| **E** | BehaviorMap Method | 🥈 | *MEE / Ecol. Informatics* | 100% | ❌ No | 5 weeks |
| **F** | Pipeline Methods | 🥈 | *JOSS* | 90% | ❌ No | 4 weeks |

### Critical Path

```
Week 1: Run covariate extraction (tools/extract_covariates.R)
        ↓
Week 2: Run Phase 3 (Occupancy) + Phase 4 (JSDM)
        ↓
Week 3: Generate figures/tables for Papers A, B, C
        ↓
Week 4–5: Write Papers A + B (parallel)
        ↓
Week 6–7: Write Paper C
        ↓
Week 8: Submit Paper A
        ↓
Week 9: Submit Paper B
        ↓
Week 10: Submit Paper C
```

### Risk Mitigation

| Risk | Mitigation |
|------|------------|
| **Covariate extraction fails** | Use proxy covariates (latitude × 100 for elevation) — acknowledge limitation |
| **JSDM MCMC doesn't converge** | Simplify to MSOM (multi-species occupancy) or reduce species count |
| **Tiger occupancy too uncertain** | Frame as Bayesian occupancy with informative priors |
| **BehaviorMap validation weak** | Target *Ecological Informatics* instead of *MEE* |
| **Pipeline tests fail** | Fix critical tests only for JOSS submission |

---

## 🎯 Strategic Recommendations

### Immediate Actions (This Week)

1. **Run covariate extraction:**
   ```bash
   Rscript tools/extract_covariates.R
   ```

2. **Verify outputs:**
   ```r
   cov <- read.csv("data/interim/station_covariates.csv")
   str(cov)  # Check elevation, land_cover, dist_road, etc.
   ```

3. **Update config:**
   ```yaml
   # config/config.yml
   paths:
     station_metadata_file: data/raw/station_metadata/station_metadata_refined.xlsx
     covariates_file: data/interim/station_covariates.csv
   ```

### Paper Writing Order

**Priority 1 (Tier 1):**
1. Paper B (Risk Partitioning) — strongest candidate, no covariate dependency
2. Paper A (Occupancy) — high conservation relevance
3. Paper C (JSDM) — most theoretically ambitious

**Priority 2 (Mid-Tier):**
4. Paper E (BehaviorMap) — can run independently
5. Paper F (Pipeline) — requires full pipeline run
6. Paper D (Spatial) — depends on Paper A outputs

### PhD Portfolio Alignment

| Paper | Skill Demonstrated | Dissertation Chapter |
|-------|-------------------|---------------------|
| A | Hierarchical modeling | Chapter 2: Species-level inference |
| B | Spatio-temporal analysis | Chapter 3: Interaction ecology |
| C | Community modeling | Chapter 4: Community assembly |
| D | Spatial prediction | Chapter 5: Conservation application |
| E | Method development | Chapter 6: Early-warning systems |
| F | Reproducible science | Appendix: Pipeline documentation |

---

## 📈 Expected Outcomes

### Best Case (All Accepted)

| Metric | Value |
|--------|-------|
| Tier 1 papers | 3 |
| Mid-Tier papers | 3 |
| Total impact factor | ~25 |
| h-index contribution | 6 |
| PhD dissertation | Complete |

### Realistic Case (60% Acceptance)

| Metric | Value |
|--------|-------|
| Tier 1 papers | 2 |
| Mid-Tier papers | 2 |
| Total impact factor | ~15 |
| h-index contribution | 4 |
| PhD dissertation | Strong |

### Minimum Case (40% Acceptance)

| Metric | Value |
|--------|-------|
| Tier 1 papers | 1 |
| Mid-Tier papers | 2 |
| Total impact factor | ~10 |
| h-index contribution | 3 |
| PhD dissertation | Adequate |

---

## 📞 Support Resources

| Resource | Location |
|----------|----------|
| Pipeline documentation | `docs/runbook.md` |
| Data dictionary | `docs/data_dictionary.md` |
| Model registry | `docs/model_registry.md` |
| Manuscript targets | `reports/manuscript/manuscript_targets.md` |
| Data verification | `reports/data_verification_report.md` |
| Concept paper | `reports/concept_paper.md` |
| **Publication strategy** | **`reports/publication_strategy.md`** (this document) |

---

**Last Updated:** 2026-02-19  
**Next Review:** After covariate extraction (Week 1)  
**Target Submission:** Paper B (Week 8), Paper A (Week 9), Paper C (Week 10)
