# Manuscript Targets

**Project:** camtrap_ecology_analytics  
**Study Area:** South-Central Bhutan  
**Data Type:** Camera-trap detections (single season baseline)  
**Pipeline Version:** 0.1.0  
**Last Updated:** 2026-02-19

---

## Strategy

This portfolio is intentionally non-fragmented and hypothesis-driven:
1. **Tier 1 A:** species-level mechanism (tiger occupancy filtering)
2. **Tier 1 B:** interaction-level mechanism (tiger-prey-human risk partitioning)
3. **Tier 1 C:** community-level mechanism (disturbance filtering and assembly)
4. Three complementary mid-tier papers for spatial planning, methods, and reproducibility.

**Critical framing constraint:** all inference is **single-season baseline probabilistic inference**, not long-term population trend/change.

---

## Manuscript Portfolio (3 Top-Tier + 3 Mid-Tier)

### 1) Tier 1 Paper A
**Title:** Hierarchical Occupancy and Human Pressure Filtering of Tigers  
**Core Focus:** Single-season hierarchical occupancy with detection submodel.  
**Primary Hypotheses:**
1. Human pressure reduces tiger occupancy probability.
2. Disturbance influences detection probability (not just true occupancy).
3. Residual spatial structure remains after covariate adjustment.

**Primary Covariates:**
1. Human disturbance: distance to roads, settlements/buildings, night lights.
2. Habitat: elevation, land-cover/forest class.
3. Detection: effort proxies, sampling period, temporal terms.

**Pipeline Inputs:**
1. `clean_validate`
2. `phase3`
3. Optional covariates from `run_covariates.R` and `extract_gee_covariates.py`

**Journal Targets:**
1. *Ecological Applications*
2. *Biological Conservation*
3. *Journal of Applied Ecology*

---

### 2) Tier 1 Paper B
**Title:** Spatio-Temporal Risk Partitioning Between Tigers, Prey, and Humans  
**Core Focus:** Integrated temporal overlap + lagged return + spatial context.  
**Primary Hypotheses:**
1. Prey vulnerability is concentrated in specific post-tiger risk windows.
2. Tigers temporally partition activity relative to humans.
3. Risk windows are spatially clustered, not randomly distributed.

**Integrated Components:**
1. Tiger-prey overlap and lag-to-return (`tiger_prey`)
2. Tiger-human overlap/nocturnality (`tiger_human`)
3. Spatial clustering and covariate context (`phase5`, covariates)

**Journal Targets:**
1. *Journal of Animal Ecology*
2. *Conservation Biology*
3. *Ecography*

---

### 3) Tier 1 Paper C
**Title:** Multi-Species Occupancy Reveals Community Filtering Along a Disturbance Gradient  
**Core Focus:** MSOM/JSDM community restructuring under disturbance gradients.  
**Primary Hypotheses:**
1. Disturbance filters community composition and occupancy.
2. Carnivores and ungulates differ in disturbance-response magnitude/direction.
3. Residual interspecific correlations persist after shared habitat/disturbance effects.

**Primary Components:**
1. `phase4_multi_species_occupancy.r`
2. `phase4_advanced_community_models.r`
3. Disturbance covariates from local GIS + optional GEE layers

**Journal Targets:**
1. *Ecography*
2. *Journal of Animal Ecology*
3. *Global Ecology and Biogeography* (if gradient framing is strong)

---

### 4) Mid Paper A
**Title:** Spatial Probability Gradients and Conservation Prioritization Under Uncertainty  
**Focus:** Spatial occupancy interpolation, autocorrelation, uncertainty propagation to site ranking.  
**Primary Inputs:** `phase5_spatial`, `phase5_integrated`, extracted covariates.  
**Journal Targets:** *Landscape Ecology*, *Diversity and Distributions*.

---

### 5) Mid Paper B
**Title:** BehaviorMap: Early-Warning Behavioral Indicators from Camera-Trap Data  
**Focus:** Composite behavioral index construction, sensitivity analysis, validation framework.  
**Primary Inputs:** `BehaviorMap-Early-Warning System from Camera-Trap Data.R`.  
**Journal Targets:** *Methods in Ecology and Evolution* (if validation is strong), otherwise Tier 2 methods journal.

---

### 6) Mid Paper C
**Title:** Reproducible Camera-Trap Analytics Pipeline Using targets  
**Focus:** Architecture, orchestration, artifact traceability, schema tests, and reproducible stage execution.  
**Primary Inputs:** `run_all.R`, `run_stage.R`, `src/pipelines/_targets.R`, tests/docs.  
**Journal Targets:** *Journal of Open Source Software (JOSS)*, *Ecological Informatics*.

---

## Scale Separation and Non-Overlap Rules

To avoid fragmented outputs, each top-tier paper owns one ecological scale:
1. **Paper A:** species-level occupancy mechanism.
2. **Paper B:** interaction-level risk dynamics (space + time + behavior).
3. **Paper C:** community-level filtering and assembly.

**Content boundary rules:**
1. Tiger-human and tiger-prey overlap figures are owned by Paper B.
2. Occupancy covariate coefficients for tiger are owned by Paper A.
3. Multi-species latent correlation/trait filtering is owned by Paper C.
4. Spatial prioritization maps used in A/B/C must point to a single shared methods source (Mid Paper A).

---

## Shared Data and Model Backbone

All papers should use one harmonized preprocessing and covariate backbone:
1. Canonical cleaned detections: `camera_trap_data_cleaned.csv`
2. Station covariates: `data/interim/covariates/station_covariates_extracted.csv`
3. Optional monthly GEE covariates: `data/interim/gee_covariates/monthly_covariates.csv`
4. Common disturbance definitions and species naming dictionary.

This prevents model drift and contradictory estimates across manuscripts.

---

## Priority Sequence (Recommended)

1. Tier 1 A (fastest high-impact path with current single-season data)
2. Tier 1 B (highest novelty via integration)
3. Tier 1 C (heaviest model complexity and interpretation)
4. Mid A, Mid B, Mid C in parallel/after core Tier 1 submissions

---

## Realistic Acceptance Potential (if executed well)

| Paper | Tier Potential |
|------|----------------|
| Tier 1 A (Occupancy filtering) | High Tier 1 potential |
| Tier 1 B (Risk partitioning) | Strong Tier 1 potential |
| Tier 1 C (Community filtering) | Tier 1 possible |
| Mid A (Spatial prioritization) | Solid Tier 2 |
| Mid B (BehaviorMap) | Tier 2, Tier 1 methods possible with strong validation |
| Mid C (Pipeline reproducibility) | Low-risk methods/software publication |

---

## Submission Readiness Checklist

### All Papers
- [ ] Reproducible run path documented and executed
- [ ] Final `renv.lock` populated
- [ ] Data and model assumptions explicitly stated for single-season inference
- [ ] Uncertainty and sensitivity analyses reported
- [ ] Publication-quality figures and reproducible table scripts

### Tier 1 Papers
- [ ] Predefined hypotheses and model formulas fixed before final runs
- [ ] Collinearity and identifiability checks completed
- [ ] Posterior/fit diagnostics completed
- [ ] External technical review of inference claims

---

## Notes

1. This portfolio is designed to maximize doctoral impact across theory, application, and reproducibility.
2. Do not frame any manuscript as trend/change inference until multi-year data exist.
3. Reuse the same disturbance gradient definitions across A/B/C.

---

**Document Maintained By:** Pipeline Development Team  
**Next Review:** After Tier 1 A first full draft
