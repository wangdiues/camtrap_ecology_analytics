# Paper C: Community Assembly and Environmental Filtering Along a Disturbance-Climate Gradient in a Himalayan Tiger Landscape

**Target Journal:** *Ecography* (IF 5.4)
**Priority:** 3
**Status:** Data ready, no draft started
**Estimated word count:** ~8,500
**Acceptance probability:** 50–60%
**Dissertation chapter:** Chapter 4 — Community Assembly

---

## 1. Central Narrative

Community composition in south-central Bhutan is structured by **climate gradients** (temperature, precipitation) and **human disturbance** (road proximity, building density), with residual species associations revealing biotic interactions beyond shared habitat responses. NMDS ordination separates stations along climate axes, co-occurrence null models identify 214 significant species pairs out of 990 tested, and guild-specific analyses reveal differential filtering of carnivores versus ungulates. The absence of a mesopredator release signal despite tiger–leopard spatial overlap suggests that competitive release is not occurring at detectable levels.

**Scale ownership:** Community assembly / filtering (shared as supporting context in Papers A and D only).

---

## 2. Hypotheses — Detailed Analytical Framework

| # | Hypothesis | Statistical Test | Key Statistic | Pipeline Source | Expected Result |
|---|-----------|-----------------|---------------|-----------------|-----------------|
| H1 | Disturbance filters community composition | NMDS ordination + envfit: dist_road, dist_building | envfit r², p-value | `community_structure/nmds_envfit_results.csv`, `community_structure/nmds_station_ordination.png` | Significant envfit vectors for dist_road |
| H2 | Carnivores and ungulates differ in disturbance response | Guild-specific RAI across LULC types | Mean RAI by guild × LULC | `community_ecology/lulc_guild_rai_table.csv` | Carnivores more sensitive |
| H3 | Residual species associations persist after habitat filtering | Probabilistic co-occurrence (SES null model, 990 pairs) | Number of significant pairs (|SES| > 1.96) | `community_structure/species_cooccurrence_pairs.csv` | 214 significant pairs |
| H4 | Climate gradients structure community composition | bio1 / bio12 / bio15 envfit vectors | bio1 r² = 0.311, bio12 r² = 0.366 | `community_structure/nmds_envfit_results.csv`, `community_ecology/station_climate_diversity.csv` | Strong climate structuring |
| H5 | Mesopredator release signal absent | Tiger–leopard and tiger–dhole RAI correlations | Pearson r, p-value | `community_ecology/mesopredator_tiger_leopard_scatter.png` | tiger–leopard r = -0.07 (ns), tiger–dhole r = -0.17 (p = 0.084) |
| H6 | Species richness approaches asymptote at current sampling effort | Species accumulation curve shape; Chao1 estimator | Curve shape, estimated total richness | `community_ecology/species_accumulation_curve.png`, `extended/station_richness_chao1.csv` | Near-asymptotic at 149 stations |

---

## 3. Key Results Available

- **NMDS:** Stress = 0.208 (acceptable for community data); envfit: bio1 r² = 0.311***, bio12 r² = 0.366***, bio15 r² = 0.075**, dist_road significant
- **Co-occurrence:** 990 pairwise tests, 214 significant (21.6 %); distribution of positive vs negative associations
- **Station clustering:** k = 2 optimal (avg silhouette = 0.128) — weak but ecologically interpretable
- **RAI heatmap:** 42 × 42 Dhat4 overlap matrix, Ward-clustered; top 20 species × 149 stations
- **Species accumulation:** Curve approaches asymptote at 149 stations (73 species)
- **Mesopredator release:** tiger–leopard r = -0.07 (ns), tiger–dhole r = -0.17 (p = 0.084) — no evidence
- **Climate gradient:** Richness vs bio1 and RAI vs bio12 with loess smooths
- **Guild × LULC:** Mean RAI by guild (carnivore / ungulate / primate / bird) × land-cover type
- **Phenological heatmap:** 8 survey months; clear Mar–May ungulate peak
- **Activity overlap:** 42 × 42 pairwise Dhat4 matrix (guild-ordered)

---

## 4. Complete Figure Plan

| Fig # | Description | Source | Size | Status |
|-------|------------|--------|------|--------|
| 1 | NMDS ordination with envfit vectors (bio1, bio12, dist_road) | `community_structure/nmds_station_ordination.png` | 365 KB | Ready |
| 2 | Species co-occurrence network (SES, significant pairs) | `community_structure/species_cooccurrence_network.png` | 1.52 MB | Ready |
| 3 | RAI heatmap — top 20 species × stations (Ward-clustered) | `community_ecology/rai_heatmap_top20.png` | 1.07 MB | Ready |
| 4 | Activity overlap heatmap (42 × 42 Dhat4) | `community_ecology/activity_overlap_heatmap.png` | 524 KB | Ready |
| 5 | Climate gradient: richness/RAI vs bio1/bio12 | `community_ecology/climate_gradient_community.png` | 661 KB | Ready |
| 6 | Species accumulation curve | `community_ecology/species_accumulation_curve.png` | 135 KB | Ready |
| 7 | Station cluster map (k = 2) with indicator species | `community_structure/station_clusters_map.png` | 307 KB | Ready |
| S1 | Mesopredator release scatters (tiger–leopard, tiger–dhole) | `community_ecology/mesopredator_tiger_leopard_scatter.png` + `*_dhole_scatter.png` | 151 + 156 KB | Ready |
| S2 | Guild × LULC RAI barplot | `community_ecology/lulc_guild_rai_barplot.png` | 128 KB | Ready |
| S3 | Phenological heatmap (8 months × species) | `community_ecology/phenological_heatmap.png` | 187 KB | Ready |
| S4 | Mesopredator activity overlap comparison | `community_ecology/mesopredator_activity_overlap_comparison.png` | 65 KB | Ready |
| S5 | Species trait space PCA | `community_models/figures/species_trait_space_pca.png` | 173 KB | Ready |
| S6 | Species co-occurrence heatmap (alternative view) | `community_models/figures/species_cooccurrence_heatmap.png` | 240 KB | Ready |
| S7 | Dynamic occupancy patterns | `community_models/figures/dynamic_occupancy_patterns.png` | 541 KB | Ready |

**Total:** 7 main + 7 supplementary = 14 figures, **all ready**.

---

## 5. Complete Table Plan

| Table # | Content | Source | Status |
|---------|---------|--------|--------|
| 1 | Species list: detections, stations, coverage, guild | `community_models/tables/selected_community_species.csv` | Ready |
| 2 | NMDS envfit results (r², p for all environmental vectors) | `community_structure/nmds_envfit_results.csv` | Ready |
| 3 | Co-occurrence summary: top 20 positive + top 20 negative SES | `community_structure/species_cooccurrence_pairs.csv` | Filter from 990 pairs |
| 4 | Station cluster indicator species | `community_structure/indicator_species_table.csv` | Ready |
| 5 | LULC × guild mean RAI | `community_ecology/lulc_guild_rai_table.csv` | Ready |
| 6 | Climate diversity metrics by station cluster | `community_ecology/station_climate_diversity.csv` | Ready |
| S1 | Full co-occurrence matrix (all 990 pairs with SES, p) | `community_structure/species_cooccurrence_pairs.csv` | Ready (51 KB) |
| S2 | NMDS station scores (Axis 1 and 2) | `community_structure/nmds_scores.csv` | Ready (9.4 KB) |
| S3 | Jaccard similarity matrix | `community_models/tables/jaccard_similarity_matrix.csv` | Ready |
| S4 | Comprehensive species traits | `community_models/tables/comprehensive_species_traits.csv` | Ready |
| S5 | Activity overlap matrix (42 × 42 Dhat4) | `community_ecology/activity_overlap_matrix.csv` | Ready (33.6 KB) |

---

## 6. Section-by-Section Writing Guide

### Abstract (250 words)

- Community assembly along disturbance–climate gradient; NMDS, co-occurrence, guild-specific responses
- 73 species, 149 stations, 18,350 detections
- Key results: bio12 r² = 0.366 strongest driver; 214 significant co-occurrence pairs; k = 2 station clusters; no mesopredator release signal

### Introduction (1,500 words)

| Para | Content | Key Citations |
|------|---------|---------------|
| 1 | Community assembly theory — environmental filtering vs biotic interactions | HilleRisLambers et al. 2012; Kraft et al. 2015 |
| 2 | Disturbance as community filter — roads, settlements, edge effects | Benitez-Lopez et al. 2010; Newbold et al. 2015 |
| 3 | Climate as broad-scale structuring force — elevation, temperature, precipitation | Blois et al. 2013; Chen et al. 2011 |
| 4 | Camera traps for community assessment — advantages and limitations | Ahumada et al. 2011; Rovero et al. 2014 |
| 5 | Guild-specific responses — why carnivores and ungulates may differ | Cardillo et al. 2005; Ripple et al. 2014 |
| 6 | Co-occurrence as biotic interaction proxy — null model approaches | Gotelli 2000; Veech 2013 |
| 7 | Bhutan context + research questions | Tempa et al. 2019; Penjor et al. 2021 |

### Methods (1,800 words)

| Subsection | Content |
|-----------|---------|
| Study area | Shared paragraph (RMNP + PWS + SFD, 149 stations, 2022) |
| Community matrix | RAI (detections / 100 trap-nights); 42-species × 149-station matrix; minimum detection threshold |
| NMDS ordination | `metaMDS` (vegan), Bray-Curtis dissimilarity, k = 2 dimensions, `envfit` with environmental vectors |
| Co-occurrence null model | Probabilistic model (EcoSimR or custom), 990 pairwise tests, SES threshold ± 1.96 |
| Station clustering | Ward hierarchical on Bray-Curtis; optimal k via silhouette; `indicspecies` for indicator species |
| Activity overlap | Dhat4 42 × 42 matrix; kernel density estimation; guild-ordered presentation |
| LULC analysis | `st_nearest_feature` join to LULC 2020 polygons; guild-level aggregation of RAI |
| Climate analysis | bio1 / bio12 / bio15 Pearson correlations with richness and total RAI |
| Mesopredator release | Log1p-transformed RAI correlations between apex and meso-carnivores; effort-corrected |
| Species accumulation | Randomised accumulation curve; Chao1 estimator for total richness |

### Results (2,000 words)

| Subsection | Key Numbers |
|-----------|-------------|
| NMDS ordination | Stress = 0.208; bio1 r² = 0.311***, bio12 r² = 0.366***, bio15 r² = 0.075** |
| Co-occurrence | 214 / 990 significant (21.6 %); describe top positive and negative pairs |
| Clustering | k = 2, avg silhouette = 0.128; cluster characterisation |
| RAI patterns | Guild × LULC interactions; carnivore sensitivity to disturbed habitats |
| Activity overlap | High within-guild Dhat4; low between-guild; temporal partitioning structure |
| Climate gradient | Richness increases with bio12; negative RAI–bio1 pattern |
| Mesopredator release | tiger–leopard r = -0.07 (ns); tiger–dhole r = -0.17 (p = 0.084) — no evidence |
| Species accumulation | Near-asymptotic; Chao1 estimate vs observed 73 |
| Phenology | Mar–May ungulate peak; 8-month survey window adequate |

### Discussion (2,500 words)

| Para | Theme |
|------|-------|
| 1 | Dual filtering — climate sets broad template, disturbance creates local departures |
| 2 | NMDS envfit interpretation — what bio12 and dist_road mean ecologically |
| 3 | Co-occurrence patterns — biotic interactions vs shared habitat preferences |
| 4 | Guild differences — carnivore sensitivity (territory size, home range) |
| 5 | Mesopredator release — null result and ecological interpretation |
| 6 | Climate vulnerability — what bio1 / bio12 gradients imply under climate change |
| 7 | NMDS stress interpretation — 0.208 is acceptable but not excellent |
| 8 | Low silhouette (0.128) — weak clustering reflects continuous gradient rather than discrete communities |
| 9 | Conservation implications — maintaining gradient connectivity, corridor design |
| 10 | Limitations: single year, RAI ≠ abundance, null model assumptions |

---

## 7. Key Citations Needed (~60)

| Topic | Key References |
|-------|---------------|
| Community assembly | HilleRisLambers et al. 2012; Kraft et al. 2015; Cavender-Bares et al. 2009 |
| Disturbance filtering | Benitez-Lopez et al. 2010; Newbold et al. 2015; Murphy & Romanuk 2014 |
| Co-occurrence | Gotelli 2000; Veech 2013; Blanchet et al. 2020 |
| NMDS / ordination | Oksanen et al. 2022 (vegan); Clarke 1993; Legendre & Legendre 2012 |
| JSDMs / boral | Warton et al. 2015; Hui et al. 2015; Ovaskainen et al. 2017 |
| Tropical mammal communities | Ahumada et al. 2011; Rovero et al. 2014; Tobler et al. 2008 |
| Mesopredator release | Soule et al. 1988; Prugh et al. 2009; Ritchie & Johnson 2009 |
| Climate–community | Blois et al. 2013; Chen et al. 2011; Thuiller et al. 2005 |
| Activity overlap | Ridout & Linkie 2009; Meredith & Ridout 2014 |
| Bhutan wildlife | Tempa et al. 2019; Penjor et al. 2021; Wang et al. 2015 |
| Species accumulation | Colwell et al. 2012; Gotelli & Colwell 2001; Chao 1984 |
| Land-cover effects | Newbold et al. 2015; Gibson et al. 2011 |

---

## 8. Ecography Formatting

| Requirement | Specification |
|-------------|--------------|
| Article type | Research articles (no strict word limit; ~8,000–10,000 typical) |
| Abstract | ≤ 300 words, unstructured |
| Figures | No strict limit; 300+ DPI |
| Data | Dryad or Zenodo required |
| Code | Must be archived |
| References | Numbered in-text citations |
| Supporting Information | Appendix format |
| Emphasis | Macroecological patterns; spatial / biogeographic context |

---

## 9. Risk Register

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| NMDS stress too high (0.208) | Medium | Medium | Report transparently; cite Clarke 1993 (stress < 0.2 "good", < 0.3 "usable") |
| Low silhouette (0.128) questioned | Medium | Medium | Frame as continuous gradient; cluster is heuristic, not hypothesis |
| msPGOcc community model not available | Medium | High | Use boral JSDM + single-species occupancy as proxies; explain in Methods |
| Co-occurrence null model criticised | Medium | Medium | Cite Veech 2013; discuss assumptions; offer alternative SES thresholds |
| Overlap with Paper A content | Low | High | Scale separation: C = community assembly, A = species-level occupancy |
| 42-species matrix too sparse | Low | Medium | Report detection thresholds; sensitivity with 20-species subset |
| Reviewer demands phylogenetic analysis | Medium | Low | Discuss as future work; no phylogeny currently available |

---

## 10. Writing Timeline

| Week | Dates | Task | Deliverable |
|------|-------|------|-------------|
| 1 | Jun 2–8 | Finalise figure selection; compile all tables from CSVs | Figures + tables ready |
| 2 | Jun 9–15 | Write Methods section | ~1,800 words |
| 3 | Jun 16–22 | Write Results section | ~2,000 words |
| 4 | Jun 23–29 | Write Introduction | ~1,500 words |
| 5 | Jun 30–Jul 6 | Write Discussion | ~2,500 words |
| 6 | Jul 7–13 | Internal review; revise | Revised full draft |
| 7 | Jul 14–20 | Co-author review cycle | Feedback incorporated |
| 8 | Jul 21–27 | Final formatting; cover letter | Submission package |
| 9 | Jul 28–Aug 3 | **Submit to *Ecography*** | **Submitted** |

---

## 11. Data Dependencies

| Input | File | Verified |
|-------|------|----------|
| Canonical detections | `02_data/02_interim/camera_trap_data_canonical.csv` | Yes |
| Station bioclim | `02_data/02_interim/station_bioclim.csv` | Yes |
| Station elevation | `02_data/02_interim/station_elevation.csv` | Yes |
| LULC polygons | `02_data/01_external/spatial_data.gpkg` (lulc_2020 layer) | Yes |
| NMDS envfit | `08_results/community_structure/nmds_envfit_results.csv` | Yes |
| NMDS scores | `08_results/community_structure/nmds_scores.csv` | Yes |
| Co-occurrence pairs | `08_results/community_structure/species_cooccurrence_pairs.csv` | Yes |
| Indicator species | `08_results/community_structure/indicator_species_table.csv` | Yes |
| RAI matrix | `08_results/community_ecology/rai_matrix.csv` | Yes |
| Activity overlap | `08_results/community_ecology/activity_overlap_matrix.csv` | Yes |
| LULC guild RAI | `08_results/community_ecology/lulc_guild_rai_table.csv` | Yes |
| Climate diversity | `08_results/community_ecology/station_climate_diversity.csv` | Yes |
| Species accumulation | `08_results/community_ecology/species_accumulation.csv` | Yes |
| Boral model | `08_results/community_models/models/boral_community_model.rds` | Yes (22.4 MB) |
| Species traits | `08_results/community_models/tables/comprehensive_species_traits.csv` | Yes |
| Chao1 richness | `08_results/extended/station_richness_chao1.csv` | Yes |
