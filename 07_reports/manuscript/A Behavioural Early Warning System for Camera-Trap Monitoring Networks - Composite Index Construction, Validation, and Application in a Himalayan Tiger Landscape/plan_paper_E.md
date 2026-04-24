# Paper E: A Behavioural Early Warning System for Camera-Trap Monitoring Networks: Composite Index Construction, Validation, and Application in a Himalayan Tiger Landscape

**Target Journal:** *Methods in Ecology and Evolution* (IF 6.2) — backup: *Ecological Informatics* (IF 5.8)
**Priority:** 4
**Status:** Full draft complete (paper_E_world_class_manuscript.md + .docx); validations passed (permutation p=0.010, subsampling rho=0.824 at 60%)
**Estimated word count:** ~6,500
**Acceptance probability:** 40–55 % (MEE); 65–75 % (Ecological Informatics)
**Dissertation chapter:** Chapter 6 — Methodological Innovation

---

## 1. Central Narrative

We introduce the **Behavioural Early Warning System (BEWS)** — a composite index derived from five camera-trap behavioural indicators that quantifies community stress at individual monitoring stations. Applied to 149 stations in south-central Bhutan, the index reveals spatial variation in community health, correlates with established ecological metrics (richness, occupancy stability), and demonstrates operational utility for protected area monitoring. The method is designed to be transferable to any camera-trap network with sufficient temporal resolution.

**Scale ownership:** Behavioural early-warning method (shared as supporting context in Paper B only).

---

## 2. BEWS Index — Component Definitions

| Component | Abbrev. | Ecological Meaning | Calculation | Expected Direction |
|-----------|---------|-------------------|-------------|-------------------|
| Predator Activity Index | PAI | Top predator presence and activity | Tiger + leopard RAI per station | Higher = healthier |
| Return Time (median) | RT50 | Community turnover speed | Median inter-detection interval across species | Lower = more active |
| Shannon Diversity (temporal) | dH | Temporal evenness of detections | Shannon H across 24 hourly bins | Higher = more even |
| Functional Diversity Index | FDI | Guild representation completeness | Number of guilds detected / total guilds | Higher = more complete |
| Diel Partitioning Gap | DPG | Temporal niche separation | Mean pairwise Dhat4 complement (1 − Dhat4) | Higher = more partitioned |

**Composite formula:** Weighted mean of non-NA z-scores across 5 indicators.
- `scale_na()` returns `rep(0, n)` for constant vectors (e.g., RT50 is global — sd = 0)
- Robust to missing per-station metrics via non-NA weighted mean

**Station score range:** −6 to +2 (negative = stressed community, positive = healthy community)

---

## 3. Hypotheses

| # | Hypothesis | Test | Pipeline Source | Status |
|---|-----------|------|-----------------|--------|
| H1 | BEWS captures spatial variation in community health | Spatial distribution of scores; variance decomposition | `behaviormap/behaviormap_station_metrics.csv` | Data ready |
| H2 | BEWS correlates with established ecological metrics | Pearson / Spearman: BEWS vs richness, RAI, occupancy stability | `synthesis/bews_vs_ecology_metrics.png`, `synthesis/bews_occupancy_stability_table.csv` | Data ready |
| H3 | BEWS is associated with environmental disturbance covariates | Environmental correlates heatmap; regression | `synthesis/environmental_correlates_heatmap.png`, `synthesis/environmental_correlates.csv` | Data ready |
| H4 | BEWS is robust to data reduction (subsampling) | Remove 20/40/60/80 % detections → recompute → rank correlation | Implemented | Complete |
| H5 | BEWS degrades under temporal randomisation | Permutation test: shuffle station-level component z-scores → null distribution | Implemented | Complete |
| H6 | BEWS can be predicted from environmental covariates (LOO-CV) | GLM/GAM: BEWS ~ covariates; LOO RMSE, R² | Implemented | Complete |

---

## 4. Key Results Available

- **BEWS spatial distribution:** 149 stations scored; range −6 to +2; clear spatial gradient across PA boundaries
- **BEWS map:** `behaviormap/behaviormap_bews_map_with_aoi.png` (352 KB, 300 DPI)
- **Environmental correlates:** 10 predictors × 7 diversity metrics; 11 / 70 pairs significant (p < 0.05)
- **BEWS vs richness:** Correlation direction and strength available
- **BEWS vs occupancy stability:** Per-species relationship
- **BEWS vs conflict risk:** Scatter relationship
- **Temporal co-occurrence network:** 41 species, 201 edges (Dhat4 > 0.75 threshold)
- **Station metrics:** 149 × 11 columns (PAI, RT50, dH, FDI, DPG, composite, sub-indices)

---

## 5. Complete Figure Plan

| Fig # | Description | Source | Status |
|-------|------------|--------|--------|
| 1 | BEWS spatial map with AOI overlay | `behaviormap/behaviormap_bews_map_with_aoi.png` (352 KB) | Ready |
| 2 | BEWS bar chart (all 149 stations, ranked) | `behaviormap/behaviormap_bews_scores_with_aoi.png` (1.7 MB) | Ready |
| 3 | BEWS vs species richness + BEWS vs conflict risk | `synthesis/bews_vs_ecology_metrics.png` (401 KB) | Ready |
| 4 | Environmental correlates heatmap (10 pred × 7 metrics) | `synthesis/environmental_correlates_heatmap.png` (253 KB) | Ready |
| 5 | BEWS vs occupancy stability by species | `synthesis/bews_vs_occupancy_stability.png` (188 KB) | Ready |
| 6 | Temporal co-occurrence network (41 spp, 201 edges) | `advanced_models/temporal_cooccurrence_network.png` (885 KB) | Ready |
| 7 | Subsampling sensitivity curve | **TO GENERATE** | **CRITICAL** |
| 8 | Permutation null distribution | **TO GENERATE** | **CRITICAL** |
| S1 | BEWS component correlation matrix (5 × 5) | **TO GENERATE** from `behaviormap_station_metrics.csv` | Pending |
| S2 | Individual BEWS component spatial maps (5-panel) | **TO GENERATE** from `behaviormap_station_metrics.csv` | Pending |
| S3 | LOO-CV predicted vs observed BEWS | **TO GENERATE** | Pending |

---

## 6. Complete Table Plan

| Table # | Content | Source | Status |
|---------|---------|--------|--------|
| 1 | BEWS component definitions, ecological rationale, units | Manual | Write |
| 2 | Station BEWS scores — top 10 and bottom 10 with component values | `behaviormap/behaviormap_station_metrics.csv` | Filter / sort |
| 3 | Environmental correlates (r, p for each predictor–metric pair) | `synthesis/environmental_correlates.csv` | Ready |
| 4 | BEWS vs established metrics: correlation table | `synthesis/bews_occupancy_stability_table.csv` | Ready |
| 5 | Subsampling sensitivity: rank correlation at each removal level | **TO GENERATE** | **CRITICAL** |
| 6 | Permutation test: observed vs null variance, p-value | **TO GENERATE** | **CRITICAL** |
| S1 | Full 149-station BEWS scores and all components | `behaviormap/behaviormap_station_metrics.csv` (23.9 KB) | Ready |
| S2 | Temporal co-occurrence network centrality metrics | `advanced_models/temporal_network_centrality.csv` | Ready |

---

## 7. Validation Framework

The three validation analyses below were implemented and passed. The section is retained as a compact record of the validation logic used in the manuscript and supporting scripts.

The **weakest aspect** for MEE submission was the validation package, so the manuscript now documents all three checks explicitly.

### Validation 1: Permutation Test (CRITICAL)

**Purpose:** Show BEWS captures real behavioural structure, not noise.

```r
# Algorithm:
# 1. For each iteration, shuffle station-level component z-scores across stations
# 2. Recompute BEWS from the shuffled components
# 3. Compute station-level BEWS variance across 149 stations
# 4. Repeat 999 times → null distribution of BEWS variance
# 5. Compare observed BEWS variance to null → p-value
#
# Expected: Observed BEWS variance > 95th percentile of null → p < 0.05
#
# Script: 05_tools/03_workarounds/validate_bews_permutation.R (implemented)
# Estimated runtime: ~2 h (999 permutations × 149 stations × 5 components)
# Output: paper_e_permutation_null.csv, paper_e_permutation_plot.png
```

### Validation 2: Subsampling Sensitivity (CRITICAL)

**Purpose:** Show BEWS rankings are stable under data reduction.

```r
# Algorithm:
# 1. For removal_pct in [20, 40, 60, 80]:
#    a. Randomly remove removal_pct % of detections (stratified by station)
#    b. Recompute BEWS for all 149 stations
#    c. Compute Spearman rank correlation with full-data BEWS
#    d. Repeat 100 times → mean and 95% CI of rank correlation
# 2. Plot: removal_pct vs mean Spearman r with error bars
#
# Decision criteria:
#   r > 0.7 at 60% removal = robust (proceed with MEE)
#   r < 0.5 at 40% removal = fragile (downgrade to Ecological Informatics)
#
# Script: 05_tools/03_workarounds/validate_bews_subsampling.R (implemented)
# Estimated runtime: ~3 h (4 levels × 100 replicates)
# Output: paper_e_subsampling_results.csv, paper_e_subsampling_curve.png
```

### Validation 3: Leave-One-Out Cross-Validation (SECONDARY)

**Purpose:** Test whether BEWS can be predicted from environmental covariates.

```r
# Algorithm:
# 1. Fit GLM: BEWS ~ dist_road + elevation + bio1 + bio12 + trap_nights
# 2. For each station i:
#    a. Fit model excluding station i
#    b. Predict BEWS for station i
# 3. Compute RMSE, R², residual spatial pattern
#
# Interpretation:
#   R² > 0.3: Environment partly explains BEWS → useful for spatial prediction
#   R² < 0.1: BEWS captures community signal beyond environment → unique information
#
# Script: 05_tools/03_workarounds/validate_bews_loocv.R (implemented)
# Estimated runtime: ~30 min
# Output: paper_e_loocv_results.csv, paper_e_loocv_scatter.png
```

### Decision Point

After all three validations:
- If permutation p < 0.05 AND subsampling r > 0.7 at 60 % → **submit to MEE**
- If either fails → **submit to *Ecological Informatics*** (less methodological rigour required)

---

## 8. Section-by-Section Writing Guide

### Abstract (250 words)

- Novel composite index for community health monitoring using camera-trap behavioural data
- 5 components (PAI, RT50, dH, FDI, DPG), 149 stations, south-central Bhutan
- Spatial variation, environmental associations, validation via permutation + subsampling + LOO-CV
- Transferable to any camera-trap network with temporal resolution

### Introduction (1,200 words)

| Para | Content | Key Citations |
|------|---------|---------------|
| 1 | Need for early warning indicators in wildlife monitoring | Scheffer et al. 2009; Dakos et al. 2012 |
| 2 | Behavioural metrics from camera traps — underutilised potential | Caravaggi et al. 2017; Sollmann 2018 |
| 3 | Existing indices (Shannon, Simpson, occupancy) — what they miss | — |
| 4 | Rationale for composite behavioural approach — multi-indicator robustness | Noss 1990 (indicator species critique) |
| 5 | Study system and objectives | — |

### Methods (1,500 words)

| Subsection | Content |
|-----------|---------|
| Index construction | 5 components defined; z-score standardisation; weighted mean of non-NA values |
| Data requirements | Minimum detection threshold per station; species filtering criteria |
| Spatial mapping | Station-level BEWS scores; spatial autocorrelation (Moran's I) |
| Environmental associations | Pearson / Spearman correlations; environmental correlates heatmap |
| Permutation validation | 999 permutations of station-level component z-scores; variance comparison |
| Subsampling sensitivity | 20/40/60/80 % removal × 100 replicates; Spearman rank stability |
| LOO cross-validation | GLM prediction; RMSE, R² |
| Comparison to established metrics | BEWS vs Shannon H, richness, occupancy stability |

### Results (1,200 words)

| Subsection | Key Numbers |
|-----------|-------------|
| Spatial distribution | Range −6 to +2; gradient across RMNP / PWS / SFD boundaries |
| Environmental correlates | 11 / 70 pairs significant; strongest predictors |
| Established metric comparison | r values for BEWS vs richness, RAI, stability |
| Permutation test | Observed variance vs null distribution; p-value |
| Subsampling | Spearman r at each removal level; stability assessment |
| LOO-CV | R², RMSE; interpretation of environmental predictability |
| Top / bottom stations | Management-relevant station identification |

### Discussion (1,800 words)

| Para | Theme |
|------|-------|
| 1 | BEWS as operational monitoring tool — what it adds beyond richness |
| 2 | Component interpretation — which indicators drive the spatial pattern |
| 3 | Environmental associations — implications for habitat management |
| 4 | Validation results — robustness assessment and confidence level |
| 5 | Comparison to existing indices — complementary information |
| 6 | Transferability — requirements for applying BEWS to other networks |
| 7 | Limitations — single-site, single-year, weighting sensitivity, component independence |
| 8 | Future directions — multi-year BEWS tracking, threshold calibration, alert systems |

---

## 9. MEE Formatting

| Requirement | Specification |
|-------------|--------------|
| Article type | Applications / Research / Practical Tools |
| Abstract | ≤ 300 words |
| Main text | No strict limit (~6,000–8,000 typical for Applications) |
| Figures | High quality, colour preferred |
| Code | Must be deposited (GitHub + archived DOI) |
| Data | Must be deposited (Zenodo / Dryad) |
| Supporting Information | Appendix numbering |
| Emphasis | Methodological novelty and generalisability |

---

## 10. Key Citations Needed (~40–50)

| Topic | Key References |
|-------|---------------|
| Early warning indicators | Scheffer et al. 2009; Dakos et al. 2012; Lenton et al. 2008 |
| Behavioural monitoring | Caravaggi et al. 2017; Sollmann 2018; Berger-Tal et al. 2011 |
| Composite indices | Noss 1990; Karr 1981 (IBI); Gregory et al. 2005 (bird indicators) |
| Camera-trap ecology | Rovero & Zimmermann 2016; O'Brien et al. 2003 |
| Temporal overlap | Ridout & Linkie 2009; Meredith & Ridout 2014 |
| Permutation tests | Anderson 2001; Manly 2006 |
| Community health | Magurran 2004; Jost 2006 (diversity partitioning) |
| Bhutan ecology | Tempa et al. 2019; Wang et al. 2015 |
| Z-score composites | Brown et al. 2014; Halpern et al. 2008 (ocean health index) |

---

## 11. Risk Register

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Validation package incomplete for MEE | Low | Medium | Validations implemented; retain *Ecological Informatics* only as fallback if reviewer concerns arise |
| Reviewer questions weighting scheme | High | Medium | Equal-weight sensitivity analysis; discuss weight selection |
| Index novelty insufficient (just z-scores) | Medium | High | Emphasise: operational utility + camera-trap integration + validation framework |
| Component correlation issues (multicollinearity) | Medium | Medium | Report VIF; discuss which components are independent |
| Single-site limits generalisability | High | Medium | Frame as proof-of-concept; discuss transferability requirements |
| BEWS range dominated by few outlier stations | Medium | Medium | Report distribution; consider robust z-scores (median / MAD) |
| Reviewer wants comparison to existing EWS | Medium | Medium | Compare to IBI, LPI, community temperature index |

---

## 12. Writing Timeline

| Week | Dates | Task | Deliverable |
|------|-------|------|-------------|
| 1 | Apr 14–20 | Implement permutation validation script | Script + results |
| 2 | Apr 21–27 | Implement subsampling sensitivity script | Script + results |
| 3 | Apr 28–May 4 | Implement LOO-CV; generate Figs 7, 8, S1–S3; **decision: MEE** | Validation complete |
| 4 | May 5–11 | Write Methods + Results | ~2,700 words |
| 5 | May 12–18 | Write Introduction + Discussion | Full draft (~6,500 words) |
| 6 | May 19–25 | Internal review; revise | Revised draft |
| 7 | May 26–Jun 1 | Co-author review | Feedback incorporated |
| 8 | Jun 2–8 | Final formatting; cover letter | Submission package |
| 9 | Jun 9–15 | **Submit to *MEE* or *Ecological Informatics*** | **Submitted** |

---

## 13. Data Dependencies

| Input | File | Verified |
|-------|------|----------|
| Canonical detections | `02_data/02_interim/camera_trap_data_canonical.csv` | Yes |
| BEWS station metrics | `08_results/behaviormap/behaviormap_station_metrics.csv` | Yes (23.9 KB) |
| BEWS map | `08_results/behaviormap/behaviormap_bews_map_with_aoi.png` | Yes |
| BEWS scores chart | `08_results/behaviormap/behaviormap_bews_scores_with_aoi.png` | Yes |
| Environmental correlates | `08_results/synthesis/environmental_correlates.csv` | Yes |
| Correlates heatmap | `08_results/synthesis/environmental_correlates_heatmap.png` | Yes |
| BEWS vs ecology | `08_results/synthesis/bews_vs_ecology_metrics.png` | Yes |
| BEWS vs stability | `08_results/synthesis/bews_vs_occupancy_stability.png` | Yes |
| Stability table | `08_results/synthesis/bews_occupancy_stability_table.csv` | Yes |
| Co-occurrence network | `08_results/advanced_models/temporal_cooccurrence_network.png` | Yes |
| Network centrality | `08_results/advanced_models/temporal_network_centrality.csv` | Yes |
| Station disturbance | `08_results/spatial_disturbance/station_disturbance_metrics.csv` | Yes |
| Station elevation | `02_data/02_interim/station_elevation.csv` | Yes |
| Station bioclim | `02_data/02_interim/station_bioclim.csv` | Yes |
