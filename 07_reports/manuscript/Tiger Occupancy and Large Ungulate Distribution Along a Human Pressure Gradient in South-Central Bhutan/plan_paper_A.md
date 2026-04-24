# Paper A: Tiger Occupancy and Large Ungulate Distribution Along a Human Pressure Gradient in South-Central Bhutan: A Hierarchical Detection-Occupancy Approach

**Target Journal:** *Ecological Applications* (IF 4.7)
**Priority:** 2
**Status:** Full draft complete (paper_A_world_class_manuscript.md + .docx)
**Estimated word count:** ~7,000
**Acceptance probability:** 55–65%
**Dissertation chapter:** Chapter 2 — Species-Level Inference

---

## 1. Central Narrative

Single-season occupancy modelling reveals that **human infrastructure** (roads, buildings) and **climate gradients** (temperature, precipitation) jointly filter tiger and large ungulate distribution across south-central Bhutan. Detection probability is effort-dependent and must be modelled explicitly — naive occupancy overestimates true occupancy. Spatial autocorrelation persists after covariate adjustment, implying unmeasured spatial processes. Two-species occupancy shows tiger presence negatively affects gaur occupancy.

**Scale ownership:** Species-level occupancy mechanism (shared as supporting context in Papers B and C only).

---

## 2. Hypotheses — Detailed Analytical Framework

| # | Hypothesis | Statistical Test | Key Statistic | Pipeline Source | Expected Result |
|---|-----------|-----------------|---------------|-----------------|-----------------|
| H1 | Human pressure (dist_road, dist_building) reduces tiger occupancy | Occupancy covariate coefficients (`unmarked::occu`) | Beta ± SE, p-value | `occupancy_activity/tables/occupancy_model_results.csv` | Negative coefficient for dist_road |
| H2 | Disturbance affects detection (p) independently of occupancy | Detection sub-model: p ~ trap_nights + temporal | AIC comparison: p(.) vs p(effort) | `occupancy_activity/tables/model_selection_*.csv` | p(effort) preferred by AIC |
| H3 | Spatial autocorrelation persists after covariate adjustment | Moran's I on model residuals (`spdep`, k = 5 kNN) | I-statistic, p-value | `advanced_models/moran_spatial_autocorrelation.csv` | Significant positive I |
| H4 | Climate covariates (bio1, bio12) improve occupancy prediction | AIC comparison: null vs elevation vs climate vs full | ΔAIC between models | `occupancy_activity/tables/model_selection_*.csv` | Climate model within ΔAIC < 2 of full |
| H5 | Two-species occupancy reveals tiger effect on ungulates | `unmarked` two-species model: gaur ~ tiger RAI | Coefficient, p-value | `advanced_models/two_species_occ_tiger_coefs.csv` | Tiger RAI negatively affects Gaur (p < 0.05) |

---

## 3. Key Results Available

- **Occupancy estimates (ψ):** Barking Deer 0.973, Sambar 0.759, Gaur 0.705, Elephant 0.619
- **Detection probabilities (p):** 0.08–0.15 range across species
- **Moran's I:** Positive spatial clustering (p < 0.05) for richness, wildlife_RAI, BEWS
- **Bioclim models:** 5 climate occupancy models fitted (psi_temp_clim, psi_precip, psi_prec_season, psi_climate, psi_elev_climate)
- **Two-species occupancy:** Tiger RAI negatively affects Gaur occupancy (p < 0.05)
- **Covariates available:** DEM elevation (64–2552 m), bio1 (11.6–23.7 °C), bio12 (1545–5154 mm), dist_road, dist_building
- **GOF:** c-hat values from 1000-iteration parametric bootstrap

---

## 4. Complete Figure Plan

| Fig # | Description | Source | Status | Generation Notes |
|-------|------------|--------|--------|-----------------|
| 1 | Study area map with 149 stations, PA boundaries, elevation gradient | GeoPackage `study_area` layer + `station_elevation.csv` | **TO GENERATE** | sf + ggplot2 + ggspatial; colour by elevation; label RMNP / PWS / SFD |
| 2a–e | Occupancy prediction surfaces (5 species × elevation) | `occupancy_activity/figures/prediction_*_elev_std.png` | Ready | Combine into 5-panel figure |
| 3 | Covariate coefficient forest plot with 95 % CIs | **TO GENERATE** from `model_selection_*.csv` | **TO GENERATE** | ggplot2 `geom_pointrange`; group by species × covariate |
| 4 | AIC model comparison (dot-whisker or heatmap) | **TO GENERATE** from `model_selection_*.csv` | **TO GENERATE** | Rank models by ΔAIC; highlight best per species |
| 5 | Moran's I spatial correlogram | `advanced_models/moran_autocorrelation.png` | Ready | Already 300 DPI |
| 6 | Disturbance gradient: RAI vs distance to road | `spatial_disturbance/disturbance_gradient_road.png` | Ready | 602 KB, 300 DPI |
| 7 | Two-species occupancy: tiger effect on gaur | `advanced_models/two_species_occ_tiger_effect.png` | Ready | |
| S1 | GOF c-hat distribution (parametric bootstrap) | **TO GENERATE** from `goodness_of_fit_results.csv` | **TO GENERATE** | Histogram of t.star with t0 line |
| S2 | Climate covariate maps (bio1, bio12 across stations) | **TO GENERATE** from `station_bioclim.csv` | **TO GENERATE** | Spatial point maps with colour scales |
| S3 | Detection probability vs trap-nights | **TO GENERATE** from model outputs | **TO GENERATE** | Logistic-scaled curve |
| S4 | Occupancy vs detection scatter | `occupancy_activity/figures/occupancy_vs_detection.png` | Ready | 115 KB |

### Figure generation specifications

```r
# Fig 1: Study area map
# Input: spatial_data.gpkg (study_area, road_network), station_elevation.csv
# Output: paper_a_fig1_study_area.png (2400 x 2400, 300 DPI)
# Libraries: sf, ggplot2, ggspatial

# Fig 3: Covariate coefficient forest plot
# Input: model_selection_*.csv (5 species)
# Output: paper_a_fig3_coefficients.png (2400 x 1800, 300 DPI)
# Libraries: ggplot2, forcats, dplyr

# Fig 4: AIC model comparison
# Input: model_selection_*.csv
# Output: paper_a_fig4_aic_comparison.png (2400 x 1200, 300 DPI)

# Fig S1: GOF bootstrap histogram
# Input: goodness_of_fit_results.csv
# Output: paper_a_figS1_gof.png (2400 x 1800, 300 DPI)

# Fig S2: Climate covariate spatial maps
# Input: station_bioclim.csv + station coords
# Output: paper_a_figS2_climate_maps.png (3600 x 1200, 300 DPI)
```

---

## 5. Complete Table Plan

| Table # | Content | Source | Dimensions | Status |
|---------|---------|--------|------------|--------|
| 1 | Survey design: stations per management unit, trap-nights, elevation, species count | `synthesis/master_station_table.csv` | ~5 rows (by unit) × 6 cols | Aggregate |
| 2 | AIC model selection per species (null, elev, climate, disturbance, full) | `occupancy_activity/tables/model_selection_*.csv` | 5 spp × ~8 models × 5 cols (model, K, AIC, ΔAIC, w) | Compile across species |
| 3 | Occupancy (ψ) and detection (p) estimates with 95 % CIs | `occupancy_activity/tables/occupancy_model_results.csv` | ~5 spp × 6 cols | Ready |
| 4 | Goodness-of-fit: c-hat, p-value, nsim per species | `occupancy_activity/tables/goodness_of_fit_results.csv` | 5 spp × 4 cols | Ready |
| 5 | Moran's I for spatial variables | `advanced_models/moran_spatial_autocorrelation.csv` | ~6 vars × 4 cols | Ready |
| 6 | Covariate summary statistics | `station_elevation.csv` + `station_bioclim.csv` + `station_disturbance_metrics.csv` | ~10 covariates × 5 cols | **TO GENERATE** |
| S1 | Two-species occupancy AIC table | `advanced_models/two_species_occ_aic_table.csv` | Ready | |
| S2 | Full model coefficient table (all covariates, all species) | Extract from `model_selection_*.csv` | **TO GENERATE** | |

---

## 6. Section-by-Section Writing Guide

### Abstract (250 words)

- Frame: single-season hierarchical occupancy across human-use gradient
- Key numbers: 149 stations, 5 species, elevation 64–2552 m, bio1 11.6–23.7 °C
- Lead result: human infrastructure and climate jointly filter occupancy
- Close: detection-adjusted estimates essential; spatial structure persists

### Introduction (1,200 words)

| Para | Content | Key Citations |
|------|---------|---------------|
| 1 | Human–carnivore coexistence challenge globally | Treves & Karanth 2003; Ripple et al. 2014 |
| 2 | Occupancy modelling framework — why detection matters | MacKenzie et al. 2002, 2006 |
| 3 | Single-season limitations and what can still be inferred | MacKenzie closure assumption |
| 4 | Climate and elevation as structural drivers | Tingley et al. 2009; Zipkin et al. 2010 |
| 5 | Bhutan conservation landscape — tiger density, growing human footprint | Tempa et al. 2019; Wang et al. 2015 |
| 6 | Research questions — 5 hypotheses with predictions | — |

### Methods (1,500 words)

| Subsection | Content |
|-----------|---------|
| Study area | Geography, climate, protected area status, land-use context |
| Camera-trap design | 149 stations, deployment protocol, 2022 survey period |
| Data processing | Independence threshold, species ID, quality control |
| Occupancy modelling | `unmarked::occu`, single-season closure assumption |
| — Site covariates | dist_road, dist_building, elevation, bio1, bio12, bio15 |
| — Detection covariates | trap_nights (scaled), temporal proxy (monsoon-shifted) |
| — Model set | ~8 candidate models per species (null → full) |
| — GOF | Parametric bootstrap (nsim = 1000), c-hat = t0 / mean(t.star) |
| Spatial diagnostics | Moran's I on occupancy residuals, k = 5 kNN |
| Two-species model | Tiger RAI as covariate in gaur occupancy |
| Software | R 4.4.0, unmarked, spdep, renv.lock |

### Results (1,500 words)

| Subsection | Key Numbers |
|-----------|-------------|
| Model selection | Best model per species, ΔAIC rankings |
| Occupancy estimates | ψ with CIs for 5 focal species (Barking Deer 0.973 → Elephant 0.619) |
| Detection estimates | Effort effect on p; comparison to null detection model |
| Covariate effects | Direction and significance of dist_road, elevation, bio1, bio12 |
| GOF | c-hat values, bootstrap p-values — model adequacy |
| Spatial autocorrelation | Moran's I significant for richness, RAI, BEWS |
| Two-species | Tiger RAI negative effect on Gaur (p < 0.05) |
| Climate models | AIC comparison showing climate model performance vs null |

### Discussion (2,000 words)

| Para | Theme |
|------|-------|
| 1 | Human infrastructure filters occupancy — roads as proxy for accessibility |
| 2 | Climate gradient effects — elevation and precipitation as broad-scale drivers |
| 3 | Detection probability — why naive occupancy misleads; effort matters |
| 4 | Spatial autocorrelation — unmeasured spatial processes, home range effects |
| 5 | Two-species dynamics — tiger presence influences ungulate occupancy |
| 6 | Single-season limitation — what we can and cannot infer about dynamics |
| 7 | Conservation implications — road development, PA buffers, climate vulnerability |
| 8 | Future directions — multi-year monitoring, dynamic occupancy, SDMs |

---

## 7. Key Citations Needed (~50–60 total)

| Topic | Key References |
|-------|---------------|
| Occupancy modelling | MacKenzie et al. 2002, 2006; Fiske & Chandler 2011 (unmarked); Kery & Royle 2016 |
| Tiger occupancy | Karanth et al. 2011; Tempa et al. 2019; Dorji et al. 2019; Srivathsa et al. 2023 |
| Human–wildlife coexistence | Treves & Karanth 2003; Carter et al. 2012; Barlow et al. 2009 |
| Spatial autocorrelation | Bivand et al. 2013 (spdep); Dormann et al. 2007 |
| Climate–occupancy | Tingley et al. 2009; Zipkin et al. 2010; Fick & Hijmans 2017 (WorldClim) |
| Bhutan ecology | Wang et al. 2015; Tempa et al. 2019; Penjor et al. 2021 |
| GOF / model validation | Burnham & Anderson 2002; MacKenzie & Bailey 2004 |
| Camera-trap design | O'Brien et al. 2003; Rovero & Zimmermann 2016; Sollmann 2018 |
| Two-species occupancy | Richmond et al. 2010; Rota et al. 2016 |

---

## 8. Ecological Applications Formatting

| Requirement | Specification |
|-------------|--------------|
| Main text | ≤ 10,000 words (flexible for research articles) |
| Abstract | ≤ 350 words, unstructured |
| Figures / Tables | No strict limit; each must be cited in text |
| References | Author-date (ESA style) |
| Data | Code and data must be archived (Zenodo / Dryad / EDI) |
| Supporting Information | Appendix S1 numbering |
| Cover letter | Required; suggest 3 reviewers |

---

## 9. Risk Register

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Single-season framing rejected | Medium | High | Cite MacKenzie 2002 closure; frame as "baseline probabilistic inference" |
| Reviewer wants dynamic occupancy | Medium | Medium | Explain single-year data (2022); discuss as future work |
| c-hat values questioned | Low | Medium | Report transparently; 1000 bootstrap iterations; Burnham & Anderson 2002 |
| Overlap with Paper B content | Low | High | Strict scale separation: A = occupancy mechanism, B = temporal interaction |
| Spatial autocorrelation unresolved | Medium | Medium | Acknowledge; suggest spatially-explicit models for future work |
| Climate covariates 250 m resolution | Low | Low | WorldClim standard; cite Fick & Hijmans 2017 |
| Naive occupancy comparison questioned | Low | Low | Standard practice in occupancy literature |

---

## 10. Writing Timeline

| Week | Dates | Task | Deliverable |
|------|-------|------|-------------|
| 1 | Apr 7–13 | Generate 4 missing figures (study area, coefficients, AIC, GOF) | Figure set complete |
| 2 | Apr 14–20 | Compile all tables; generate covariate summary | Tables ready |
| 3 | Apr 21–27 | Write Methods + Results sections | 3,000 words draft |
| 4 | Apr 28–May 4 | Write Introduction + Discussion | Full draft (~7,000 words) |
| 5 | May 5–11 | Internal review; revise | Revised draft |
| 6 | May 12–18 | Co-author review cycle | Feedback incorporated |
| 7 | May 19–25 | Final formatting; cover letter | Submission package |
| 8 | May 26–31 | **Submit to *Ecological Applications*** | **Submitted** |

---

## 11. Data and Output Dependencies

| Input | File | Size | Verified |
|-------|------|------|----------|
| Canonical detections | `02_data/02_interim/camera_trap_data_canonical.csv` | 5.5 MB | Yes |
| Station elevation | `02_data/02_interim/station_elevation.csv` | 3.7 KB | Yes (149 stations) |
| Station bioclim | `02_data/02_interim/station_bioclim.csv` | 49 KB | Yes (147/149, 2 imputed) |
| Spatial data | `02_data/01_external/spatial_data.gpkg` | — | Yes (8 layers) |
| Occupancy results | `08_results/occupancy_activity/tables/occupancy_model_results.csv` | — | Yes |
| Model selection (5 spp) | `08_results/occupancy_activity/tables/model_selection_*.csv` | — | Yes |
| GOF results | `08_results/occupancy_activity/tables/goodness_of_fit_results.csv` | — | Yes |
| Moran's I | `08_results/advanced_models/moran_spatial_autocorrelation.csv` | — | Yes |
| Two-species coefficients | `08_results/advanced_models/two_species_occ_tiger_coefs.csv` | — | Yes |
| Disturbance metrics | `08_results/spatial_disturbance/station_disturbance_metrics.csv` | — | Yes |
| Master station table | `08_results/synthesis/master_station_table.csv` | 48.9 KB | Yes (149 × 25) |
