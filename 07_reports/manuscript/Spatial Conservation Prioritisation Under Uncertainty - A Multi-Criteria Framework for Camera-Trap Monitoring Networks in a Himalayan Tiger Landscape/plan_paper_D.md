# Paper D: Spatial Conservation Prioritisation Under Uncertainty: A Multi-Criteria Framework for Camera-Trap Monitoring Networks in a Himalayan Tiger Landscape

**Target Journal:** *Landscape Ecology* (IF 4.3)
**Priority:** 5
**Status:** Submission-ready locally validated (paper_D_world_class_manuscript.md + .docx)
**Estimated word count:** ~6,750
**Acceptance probability:** 55–65%
**Dissertation chapter:** Chapter 5 — Conservation Application

---

## 1. Central Narrative

We develop a **composite conservation priority scoring system** that integrates species richness, tiger presence, prey availability, behavioural stress indicators, and human–wildlife conflict risk into a single spatially-explicit framework. A greedy station optimisation analysis shows that **12 stations capture 90 % of species** and **15 stations capture 95 %**, providing evidence-based guidance for monitoring network design. Disturbance gradients along roads, buildings, and watercourses further constrain management-relevant priority zones. Detection-corrected richness reveals systematic underestimation of +0.14 expected false absences per station.

**Scale ownership:** Spatial conservation planning (shared as supporting context in Papers A and C only).

---

## 2. Core Analyses and Pipeline Sources

| Analysis | Method | Key Result | Pipeline Source |
|----------|--------|------------|-----------------|
| Conservation priority composite | z-score: richness + tiger_RAI + prey_RAI − BEWS − conflict_risk | Top station: RMNP_075_Gayhati (15.56) | `synthesis/conservation_priority_enhanced.csv` |
| Station optimisation (SAC) | Greedy species accumulation | 12 → 90 %, 15 → 95 % | `advanced_models/station_optimisation_order.csv`, `advanced_models/station_optimisation_curve.png` |
| Disturbance gradient (road) | RAI vs distance to nearest road | Significant negative gradient | `spatial_disturbance/disturbance_gradient_road.png` |
| Disturbance gradient (building) | Megafauna RAI vs building distance | Species-specific responses | `spatial_disturbance/disturbance_building_megafauna.png` |
| Water distance | Euclidean distance to nearest water source | Per-station metrics | `spatial_disturbance/station_water_distance.csv` |
| Riparian corridor | Detection RAI by distance-to-water quartile | 68 in / 81 outside 500 m buffer; higher RAI near water | `spatial_disturbance/riparian_corridor_richness.png` |
| Conflict risk map | Integrated human–wildlife hazard scoring | Station-level risk scores | `spatial_disturbance/conflict_risk_map.png`, `spatial_disturbance/conflict_risk_scores.csv` |
| Road crossing hotspots | Stations near road intersections | 20 stations identified | `spatial_disturbance/road_crossing_stations.csv` |
| Detection-corrected richness | ψ × (1 − p)^K adjustment | +0.14 expected false absences / station | `advanced_models/detection_corrected_richness.csv` |
| SDM predictions | Species distribution model ensemble | Predicted habitat suitability | `spatial_analysis/models/species_distribution_models.rds` (4.47 GB) |
| Biodiversity hotspots | Multi-criteria spatial analysis | Hotspot ranking | `spatial_analysis/tables/biodiversity_hotspots_analysis.csv` |
| Station metric correlations | 11 × 11 Pearson correlation matrix | Variable independence structure | `synthesis/station_metric_correlation_matrix.png` |

---

## 3. Hypotheses

| # | Hypothesis | Statistical Test | Pipeline Source |
|---|-----------|-----------------|-----------------|
| H1 | Multi-criteria composite outperforms single-metric ranking | Rank correlation between composite and richness-only | `synthesis/conservation_priority_enhanced.csv` |
| H2 | Road distance is the dominant disturbance axis | Regression: RAI ~ dist_road + dist_building + dist_water | `spatial_disturbance/station_disturbance_metrics.csv` |
| H3 | 12–15 stations are sufficient for ≥ 90 % species coverage | Species accumulation curve (greedy) | `advanced_models/station_optimisation_curve.png` |
| H4 | Detection-corrected richness reveals systematic false absences | Comparison: naive vs corrected richness per station | `advanced_models/detection_corrected_richness.csv` |
| H5 | Riparian corridors concentrate wildlife activity | RAI comparison: ≤ 500 m vs > 500 m from water | `spatial_disturbance/riparian_corridor_richness.png` |
| H6 | High-priority stations overlap with high-conflict zones | Spatial concordance analysis | `synthesis/conservation_priority_enhanced.csv` + `spatial_disturbance/conflict_risk_scores.csv` |

---

## 4. Complete Figure Plan

| Fig # | Description | Source | Status |
|-------|------------|--------|--------|
| 1 | Study area map with stations, PA boundaries, elevation | `figures/fig1_study_area_map.png` | Ready |
| 2 | Conservation priority map (composite z-score, spatial) | `synthesis/conservation_priority_map.png` (397 KB) | Ready |
| 3 | Station optimisation curve (SAC: stations vs species) | `advanced_models/station_optimisation_curve.png` | Ready |
| 4 | Disturbance gradient: RAI vs road distance | `spatial_disturbance/disturbance_gradient_road.png` (602 KB) | Ready |
| 5 | Conflict risk map | `spatial_disturbance/conflict_risk_map.png` (368 KB) | Ready |
| 6 | Riparian corridor richness (boxplot) | `spatial_disturbance/riparian_corridor_richness.png` (79 KB) | Ready |
| 7 | Biodiversity hotspots map with AOI | `spatial_analysis/figures/biodiversity_hotspots_map_with_aoi.png` (1.12 MB) | Ready |
| 8 | Station metric correlation matrix (11 × 11) | `synthesis/station_metric_correlation_matrix.png` (327 KB) | Ready |
| S1 | Building distance vs megafauna RAI | `spatial_disturbance/disturbance_building_megafauna.png` (272 KB) | Ready |
| S2 | Water distance boxplot | `spatial_disturbance/water_distance_boxplot.png` (86 KB) | Ready |
| S3 | Water distance ungulate scatter | `spatial_disturbance/water_distance_ungulate_scatter.png` (248 KB) | Ready |
| S4 | Road crossing hotspot map | `spatial_disturbance/road_crossing_hotspots.png` (234 KB) | Ready |
| S5 | Detection-corrected richness comparison | `advanced_models/detection_corrected_richness.png` | Ready |
| S6 | Priority vs uncertainty | `spatial_analysis/figures/priority_vs_uncertainty.png` (168 KB) | Ready |
| S7 | Environmental layers with AOI | `spatial_analysis/figures/environmental_layers_with_aoi.png` (1.34 MB) | Ready |
| S8 | Conservation priority ranking (bar chart) | `spatial_analysis/figures/conservation_priority_ranking.png` (164 KB) | Ready |
| S9 | Multi-criteria decision matrix | `spatial_analysis/figures/multicriteria_decision_matrix.png` (167 KB) | Ready |
| S10 | Moran's I spatial autocorrelation summary | `figures/figS10_moran_autocorrelation.png` | Ready |

**Total:** 8 main + 10 supplementary = 18 figures. All are ready.

---

## 5. Complete Table Plan

| Table # | Content | Source | Status |
|---------|---------|--------|--------|
| 1 | Master station summary (key columns from 149 × 25) | `tables/table1_master_station.csv` | Ready |
| 2 | Conservation priority: top 20 stations with component scores | `synthesis/conservation_priority_enhanced.csv` | Sort and filter |
| 3 | Station optimisation order (greedy): top 15 with cumulative species | `advanced_models/station_optimisation_order.csv` | Ready |
| 4 | Disturbance metrics summary (mean, sd, range per metric) | `tables/table4_disturbance_metrics.csv` | Ready |
| 5 | Conflict risk: top 20 stations | `spatial_disturbance/conflict_risk_scores.csv` | Sort and filter |
| 6 | Corridor analysis results | `tables/table6_corridor_analysis.csv` | Ready |
| 7 | Detection-corrected vs naive richness | `advanced_models/detection_corrected_richness.csv` | Ready |
| S1 | Full conservation priority rankings (all 149 stations) | `synthesis/conservation_priority_enhanced.csv` | Ready (33.7 KB) |
| S2 | Biodiversity hotspots analysis | `spatial_analysis/tables/biodiversity_hotspots_analysis.csv` | Ready (10.3 KB) |
| S3 | Uncertainty analysis | `spatial_analysis/tables/uncertainty_analysis.csv` | Ready (8.8 KB) |
| S4 | Spatial conservation priorities (detailed) | `spatial_analysis/tables/spatial_conservation_priorities.csv` | Ready (15.8 KB) |
| S5 | Conservation recommendations (text) | `spatial_analysis/tables/conservation_recommendations.txt` | Ready |
| S6 | Road crossing stations | `spatial_disturbance/road_crossing_stations.csv` | Ready |

---

## 6. Section-by-Section Writing Guide

### Abstract (250 words)

- Composite priority scoring integrating 5 criteria (richness, tiger RAI, prey RAI, BEWS, conflict risk)
- Station optimisation: 12 stations = 90 % species coverage, 15 = 95 %
- Riparian corridors and road crossings as management focal points
- Detection-corrected richness reveals systematic underestimation

### Introduction (1,200 words)

| Para | Content | Key Citations |
|------|---------|---------------|
| 1 | Spatial conservation planning — systematic approaches | Margules & Pressey 2000; Moilanen et al. 2009 |
| 2 | Camera-trap networks as spatial planning tools | Ahumada et al. 2011; Wearn & Glover-Kapfer 2017 |
| 3 | Multi-criteria approaches — why richness alone fails | Moilanen et al. 2005; Wilson et al. 2006 |
| 4 | Uncertainty in occupancy — false absences problem | MacKenzie et al. 2006; Guillera-Arroita et al. 2015 |
| 5 | Bhutan's conservation landscape — PA connectivity and corridors | Tempa et al. 2019; Penjor et al. 2021 |
| 6 | Research objectives — composite scoring, optimisation, disturbance assessment | — |

### Methods (1,500 words)

| Subsection | Content |
|-----------|---------|
| Composite scoring | z-score standardisation of 5 metrics; weighted sum; justification of metrics |
| Station optimisation | Greedy species accumulation curve algorithm; coverage thresholds |
| Detection correction | ψ × (1 − p)^K false absence rate from occupancy models |
| Disturbance gradients | Distance-to-road, -building, -water; regression analysis |
| Conflict risk | Multi-criteria hazard mapping; human–wildlife encounter hotspot identification |
| Riparian analysis | 500 m buffer classification; RAI comparison (Wilcoxon or t-test) |
| SDMs | Species distribution model ensemble (if applicable) |
| Spatial autocorrelation | Moran's I on priority scores and residuals |
| Software | R 4.4.0, sf, terra, spdep, renv.lock |

### Results (1,500 words)

| Subsection | Key Numbers |
|-----------|-------------|
| Priority rankings | Top station RMNP_075_Gayhati (15.56); spatial distribution |
| Optimisation | 12 stations → 90 %, 15 → 95 % (cite specific station names) |
| Disturbance effects | RAI declines with road proximity; building distance varies by species |
| Riparian corridors | Higher detection rates within 500 m (68 stations) vs outside (81) |
| Conflict hotspots | 20 road-crossing stations; overlap with high-priority zones |
| Detection correction | +0.14 mean false absences per station — systematic underestimation |
| Metric correlations | Which metrics covary and which are independent |
| Uncertainty | Priority vs uncertainty scatter interpretation |

### Discussion (1,800 words)

| Para | Theme |
|------|-------|
| 1 | Composite approach advantages — why single metrics mislead |
| 2 | Optimal monitoring network — cost-effectiveness implications for Bhutan |
| 3 | Roads as primary disturbance axis — actionable management recommendation |
| 4 | Riparian corridors — water access as key habitat for ungulates |
| 5 | Conflict risk zones — proactive vs reactive management |
| 6 | Detection correction — honest reporting of survey limitations |
| 7 | Limitations — single-year, composite weighting sensitivity, spatial resolution |
| 8 | Management recommendations — specific, actionable guidance for RMNP/PWS/SFD |

---

## 7. Key Citations Needed (~50)

| Topic | Key References |
|-------|---------------|
| Spatial conservation planning | Margules & Pressey 2000; Moilanen et al. 2005, 2009; Wilson et al. 2006 |
| Multi-criteria decision | Geneletti 2004; Noss et al. 2002 |
| Camera-trap monitoring design | Ahumada et al. 2011; Wearn & Glover-Kapfer 2017; O'Brien et al. 2003 |
| Occupancy-based planning | Guillera-Arroita et al. 2015; MacKenzie et al. 2006 |
| Species accumulation | Colwell et al. 2012; Gotelli & Colwell 2001 |
| Disturbance ecology | Benitez-Lopez et al. 2010; Laurance et al. 2009 |
| Riparian corridors | Naiman et al. 2005; Hilty & Merenlender 2004 |
| Conflict mapping | Dickman 2010; Karanth et al. 2013 |
| Bhutan conservation | Tempa et al. 2019; Penjor et al. 2021 |
| Uncertainty propagation | Grantham et al. 2010; Regan et al. 2005 |

---

## 8. Landscape Ecology Formatting

| Requirement | Specification |
|-------------|--------------|
| Article type | Research articles (no strict word limit; ~6,000–8,000 typical) |
| Abstract | ≤ 250 words |
| Figures | High quality, colour accepted |
| Data / Code | Must be archived |
| References | Author-date style |
| Emphasis | Spatial patterns and landscape processes |
| Cover letter | Required |

---

## 9. Risk Register

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Composite weighting sensitivity | High | Medium | Sensitivity analysis with equal weights vs information-theoretic weights |
| Reviewer wants formal Zonation / Marxan | Medium | High | Acknowledge; frame as lighter alternative for data-limited contexts |
| Single-year data limits temporal replication | Medium | Medium | Frame as baseline spatial assessment |
| SDM quality questioned | Medium | Medium | Report ensemble uncertainty; compare SDM vs occupancy-based ranking |
| Overlap with Paper A (occupancy) | Low | High | Scale separation: D = spatial planning, A = occupancy mechanism |
| Overlap with Paper E (BEWS) | Low | Medium | BEWS enters D only as composite input, not primary finding |
| Small study area limits generalisability | Medium | Low | Discuss transferability; emphasise replicable methodology |

---

## 10. Writing Timeline

| Week | Dates | Task | Deliverable |
|------|-------|------|-------------|
| 1 | Jul 7–13 | Generate study area map; compile priority tables | Figures + tables ready |
| 2 | Jul 14–20 | Write Methods section | ~1,500 words |
| 3 | Jul 21–27 | Write Results section | ~1,500 words |
| 4 | Jul 28–Aug 3 | Write Introduction + Discussion | Full draft (~6,750 words) |
| 5 | Aug 4–10 | Internal review; revise | Revised draft |
| 6 | Aug 11–17 | Co-author review | Feedback incorporated |
| 7 | Aug 18–24 | Final formatting; cover letter | Submission package |
| 8 | Aug 25–31 | **Submit to *Landscape Ecology*** | **Submitted** |

---

## 11. Data Dependencies

| Input | File | Verified |
|-------|------|----------|
| Canonical detections | `02_data/02_interim/camera_trap_data_canonical.csv` | Yes |
| Station elevation | `02_data/02_interim/station_elevation.csv` | Yes |
| Station bioclim | `02_data/02_interim/station_bioclim.csv` | Yes |
| Spatial data | `02_data/01_external/spatial_data.gpkg` | Yes |
| Conservation priority | `08_results/synthesis/conservation_priority_enhanced.csv` | Yes (33.7 KB) |
| Master station table | `08_results/synthesis/master_station_table.csv` | Yes (48.9 KB) |
| Station optimisation | `08_results/advanced_models/station_optimisation_order.csv` | Yes |
| Disturbance metrics | `08_results/spatial_disturbance/station_disturbance_metrics.csv` | Yes |
| Conflict risk scores | `08_results/spatial_disturbance/conflict_risk_scores.csv` | Yes |
| Water distance | `08_results/spatial_disturbance/station_water_distance.csv` | Yes |
| Road crossings | `08_results/spatial_disturbance/road_crossing_stations.csv` | Yes |
| Detection-corrected richness | `08_results/advanced_models/detection_corrected_richness.csv` | Yes |
| SDM models | `08_results/spatial_analysis/models/species_distribution_models.rds` | Yes (4.47 GB) |
| Biodiversity hotspots | `08_results/spatial_analysis/tables/biodiversity_hotspots_analysis.csv` | Yes |
| Uncertainty analysis | `08_results/spatial_analysis/tables/uncertainty_analysis.csv` | Yes |
| Metric correlations | `08_results/synthesis/station_metric_correlations.csv` | Yes |
