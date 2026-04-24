# Paper B: Spatiotemporal Risk Partitioning Among Tigers, Prey, and Human Activity in South-Central Bhutan

**Target Journal:** *Journal of Animal Ecology* (IF 4.8)
**Priority:** 1 (WRITE FIRST)
**Status:** Full draft complete (`paper_B_world_class_manuscript.md`)
**Current word count:** ~7,500 (within JAE 8,000 limit)
**Acceptance probability:** 65–75% (high novelty, strong data)
**Dissertation chapter:** Chapter 3 — Interaction Ecology

---

## 1. Central Narrative

Tigers, prey, and humans coexist through temporal partitioning — but this partitioning is **species-specific** and **multi-dimensional**. The paper demonstrates that:

- Prey vulnerability cannot be reduced to a single metric (overlap OR return time — you need both)
- Tiger–human temporal separation is strong (Dhat4 = 0.40), suggesting behavioural avoidance
- Human activity may compress tiger activity into nocturnal periods (marginal beta regression)
- Conditional diel shifts are modest for ungulates but notable for dhole (carnivore competition)

**Scale ownership:** Interaction-level risk dynamics (shared as supporting context in Papers A and E only).

---

## 2. Hypotheses — Detailed Analytical Framework

| # | Hypothesis | Statistical Test | Effect Size | Pipeline Source | Result |
|---|-----------|-----------------|-------------|-----------------|--------|
| H1 | Prey vulnerability peaks during tiger activity windows | Dhat4 overlap + bootstrap 95 % CI; RT50 median return; proportion of sequences < 6 h | Wild Boar: Dhat4 = 0.67, RT50 = 271.9 min | `tiger_prey/tiger_prey_vulnerability_index.csv`, `tiger_prey/tiger_prey_time_to_return_species.csv` | **Supported** — Wild boar most vulnerable, gaur least |
| H2 | Tigers shift to nocturnality in high-human areas | Beta regression: nocturnality ~ human_rate; pseudo-R²; z-test | beta = 0.0869, p = 0.088, pseudo-R² = 0.19 | `tiger_human/station_nocturnality_human.csv`, `tiger_human/beta_reg_nocturnality_human.txt` | **Marginal** — direction consistent, n = 13 stations limits power |
| H3 | Risk windows are spatially structured | Visual inspection of risk-window profiles; station-level variation | 5 species, varying profiles | `tiger_prey/risk_windows.png`, `tiger_prey/tiger_prey_risk_windows.csv` | **Supported** — species-specific lag profiles |
| H4 | Prey behaviourally respond to tiger presence | Dhat4 overlap at tiger-present vs absent stations; per-species comparison | Dhole = 0.81, Sambar = 0.94 | `temporal_behaviour/conditional_diel_overlap_table.csv` | **Partially supported** — dhole shows strongest conditional shift |

---

## 3. Key Results Summary

- **Tiger–prey overlap (Dhat4):** Wild Boar 0.67, Barking Deer 0.84, Sambar 0.82, Serow 0.83, Gaur 0.91
- **Vulnerability index:** Wild Boar highest (0.67), Gaur lowest (0.33)
- **Return intervals (RT50):** Wild Boar 271.9 min → Serow 434.5 → Barking Deer 438.8 → Sambar 458.6 → Gaur 582.2
- **Tiger nocturnality:** 51 tiger-detection stations; nocturnality range 0.2–0.8; n = 13 stations with ≥ 5 detections
- **Tiger–human overlap:** Dhat4 = 0.397 (95 % CI 0.370–0.490)
- **Conditional diel shifts:** Leopard 0.904, Dhole 0.809, Barking Deer 0.871, Sambar 0.939, Gaur 0.899
- **Moon phase:** Weak correlations; strongest for leopard (rho = 0.204, p = 0.131)
- **Seasonal shift:** Shannon H dry = 2.77 (73 spp) vs monsoon = 2.67 (43 spp)

---

## 4. Complete Figure Inventory

| Fig # | Description | Source File | Size | DPI | Status | Notes |
|-------|------------|-------------|------|-----|--------|-------|
| 1 | Study area map with 149 stations + AOI + PA boundaries | `exploratory/figures/species_spatial_distributions_with_aoi.png` | 1.62 MB | 300 | Ready | May need redraw with PA labels for JAE |
| 2 | Tiger–prey risk windows (post-tiger detection sequences) | `tiger_prey/risk_windows.png` | 112 KB | 300 | Ready | Core result figure |
| 3 | Tiger–human diel activity overlap | `tiger_human/tiger_human_activity_overlap.png` | 138 KB | 300 | Ready | Shaded kernel overlap |
| 4 | Nocturnality vs human-use rate (beta regression) | `tiger_human/nocturnality_vs_human_rate.png` | 105 KB | 300 | Ready | n = 13 stations; note in caption |
| 5 | Conditional diel activity (tiger-present vs absent) | `temporal_behaviour/conditional_diel_activity.png` | 522 KB | 300 | Ready | Multi-panel, 5 species |
| 6 | Moon phase vs nocturnal detections | `temporal_behaviour/moon_phase_detections.png` | 563 KB | 300 | Supplementary | Supporting analysis |
| S1 | Overlap coefficient forest plot by species pair | **TO GENERATE** from `tiger_prey_vulnerability_index.csv` | — | 300 | **Pending** | Use `generate_paper_b_figures.R` |

**Figure generation script:** `07_reports/manuscript/generate_paper_b_figures.R` (3.4 KB, exists)

---

## 5. Complete Table Inventory

| Table # | Content | Rows × Cols | Source File | Status |
|---------|---------|-------------|-------------|--------|
| 1 | Survey effort summary (stations, trap-nights, detections by focal species) | ~10 × 5 | `synthesis/species_summary_table1.csv` (73 spp × 17 cols) | Ready — filter to focal species |
| 2 | Pairwise Dhat4 overlap coefficients with 95 % bootstrap CIs | 5 × 6 | `tiger_prey/tiger_prey_vulnerability_index.csv` | Ready |
| 3 | RT50 (median return time) + proportion short-lag by species | 5 × 4 | `tiger_prey/tiger_prey_time_to_return_species.csv` | Ready |
| 4 | Station nocturnality vs human-use rate | 13 × 4 | `tiger_human/station_nocturnality_human.csv` | Ready |
| 5 | Conditional Dhat4: tiger-present vs absent stations | 5 × 3 | `temporal_behaviour/conditional_diel_overlap_table.csv` | Ready |
| S1 | Tiger–human overlap summary | 1 × 4 | `tiger_human/tiger_human_overlap_results.csv` | Ready |
| S2 | Moon-phase Spearman correlations for nocturnal species | ~8 × 4 | `temporal_behaviour/moon_phase_correlation.csv` | Ready |

---

## 6. Section-by-Section Writing Guide

### Abstract (250 words — COMPLETE)

- Structured: Background → Methods → Results → Conclusions
- Lead with "predators and people structure animal behaviour on different axes"
- Key numbers: 149 stations, 12,835 trap-nights, Dhat4 range 0.67–0.91, RT50 range 272–582 min
- Close with "behavioural baseline for multi-season monitoring"

### Introduction (1,400 words — COMPLETE)

| Para | Content | Key Citations |
|------|---------|---------------|
| 1 | Landscape of fear framework | Frid & Dill 2002; Laundre et al. 2010 |
| 2 | Camera-trap temporal overlap — what it can and cannot tell us | Ridout & Linkie 2009; Schliep et al. 2018 |
| 3 | Human disturbance as second risk axis | Gaynor et al. 2018; Carter et al. 2012 |
| 4 | Tiger landscapes as ideal test case | Carter et al. 2015; Botts et al. 2020 |
| 5 | South-central Bhutan study system | — |
| 6 | Four research questions with directional predictions | — |

### Methods (1,600 words — COMPLETE)

| Subsection | Content | Key Details |
|-----------|---------|-------------|
| Study area | Geography, stations, survey period | 149 stations, RMNP + PWS + SFD, 64–2552 m, 2022 |
| Event processing | Independence threshold | 20-min within species × station |
| Tiger–prey overlap | Dhat4, overlap package, same-station sequences | 48 h window, 5 focal prey |
| Tiger–human overlap | Beta regression | Nocturnality = 18:00–06:00, min 5 detections |
| Conditional diel | Tiger-present/absent classification | Per-species Dhat4 |
| Moon phase | Synodic approximation, Spearman | Jan 3 2022 new moon reference |
| Reproducibility | R 4.4.0, renv, targets, set.seed(42) | — |

### Results (1,800 words — COMPLETE)

| Subsection | Key Numbers |
|-----------|-------------|
| Survey context | 51 tiger stations; focal prey at 105–145 stations |
| Tiger–prey overlap | Wild Boar 0.671 (0.611–0.750); Gaur 0.909 (0.842–0.939) |
| Return intervals | Wild Boar RT50 = 271.9 min; Gaur = 582.2 min |
| Tiger–human overlap | Dhat4 = 0.397 (0.370–0.490) — broad diel separation |
| Nocturnality regression | beta = 0.0869, p = 0.088, n = 13 stations |
| Conditional diel | Dhole lowest (0.809); Sambar highest (0.939) |
| Moon phase | Leopard strongest (rho = 0.204, p = 0.131) — weak overall |

### Discussion (2,200 words — COMPLETE)

| Para | Theme |
|------|-------|
| 1 | Multi-dimensional risk partitioning — overlap + return time together |
| 2 | Wild boar as most temporally vulnerable prey |
| 3 | Nocturnality evidence — weak but consistent with Gaynor et al. |
| 4 | Conditional overlap — ungulates don't switch, dhole does |
| 5 | Moon phase as minor influence — useful null result |
| 6 | Limitations (single-season, detection ≠ encounter, small n) |
| 7 | Conservation implications — preserving behavioural space |

---

## 7. Literature Gap Analysis

| Topic | Current Refs | Needed Additions | Suggested Sources |
|-------|-------------|-----------------|-------------------|
| Landscape of fear | 2 | 2–3 more | Brown et al. 1999, Zanette et al. 2011 |
| Tiger–prey temporal | 2 | 4–5 more | Karanth & Sunquist 1995, Harihar et al. 2011, Kafley et al. 2019 |
| Human-induced nocturnality | 2 | 2–3 more | Bennie et al. 2014, Ditchkoff et al. 2006 |
| Dhat4 methodology | 1 | 2–3 more | Meredith & Ridout 2014, Lira-Torres & Briones-Salas 2012 |
| Bhutan ecology | 0 | 3–4 | Wang et al. 2015, Tempa et al. 2019, DoFPS reports |
| Conditional activity | 1 | 2–3 more | Tambling et al. 2015, Palmer et al. 2022 |
| Beta regression | 0 | 1–2 | Ferrari & Cribari-Neto 2004, Smithson & Verkuilen 2006 |
| Camera-trap methods | 1 | 2–3 more | Sollmann 2018, Rovero & Zimmermann 2016 |
| **Total current:** | 11 | **Target:** ~50–60 | |

---

## 8. JAE Formatting Requirements

| Requirement | Specification |
|-------------|--------------|
| Main text | ≤ 8,000 words (Abstract through Discussion, excluding References) |
| Abstract | ≤ 350 words, numbered structure (1. Background, 2. Methods, 3. Analysis, 4. Results, 5. Synthesis) |
| Figures | Max 8 in main text; additional in Supporting Information |
| Tables | Landscape preferred; caption above table |
| References | Author-date (Harvard) style |
| Data | Must deposit in public repository (Zenodo / Dryad) |
| Supporting Info | Appendix S1, Figure S1, Table S1 numbering |
| Line numbering | Continuous throughout manuscript |
| Spacing | Double-spaced for review submission |
| Cover letter | Required; suggest 3 reviewers |

---

## 9. Remaining Tasks

| # | Task | Priority | Est. Time | Dependency | Owner |
|---|------|----------|-----------|------------|-------|
| 1 | Generate Fig S1 (overlap forest plot) | Medium | 1 h | `generate_paper_b_figures.R` | Student |
| 2 | Create study area map with PA boundary labels | High | 2 h | GeoPackage spatial data | Student |
| 3 | Format Tables 1–5 in JAE style | Medium | 2 h | CSVs ready | Student |
| 4 | Add permit / ethics numbers to Methods | High | — | Co-author input needed | PI |
| 5 | Insert repository URL + Zenodo DOI in Data Availability | High | — | After archival | Student |
| 6 | Final word count check (< 8,000 main text) | Low | 30 min | — | Student |
| 7 | Co-author review cycle | High | 2 weeks | Draft sent | All |
| 8 | Expand reference list to ~50–60 (currently 11) | High | 4 h | Literature search | Student |
| 9 | Write cover letter to editors | Medium | 1 h | After final draft | Student |
| 10 | Prepare response-to-reviewers template | Low | 30 min | Pre-submission | Student |
| 11 | Convert to JAE LaTeX/Word template | Medium | 2 h | After co-author review | Student |
| 12 | TIFF figure conversion for final submission | Low | 1 h | After acceptance | Student |

---

## 10. Risk Register

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Reviewer demands multi-year data | High | Medium | Frame as "baseline behavioural snapshot"; cite MacKenzie et al. 2002 closure assumption |
| Beta regression n = 13 too small | High | Medium | Report as "suggestive"; supplement with raw scatter; discuss power limitation explicitly |
| Reviewer questions 20-min independence threshold | Medium | Low | Cite O'Brien et al. 2003, Meek et al. 2014; offer sensitivity test at 30/60 min |
| Dhat4 CI interpretation challenged | Low | Medium | Bootstrap CIs already computed; cite Meredith & Ridout 2014 |
| Requested comparison to other tiger landscapes | Medium | Low | Add quantitative comparison table in Discussion |
| Study area description insufficient | Low | High | Detailed map with PA boundaries; permit numbers from PI |
| Overlap with Paper A content | Low | High | Strict scale separation: B = temporal interaction, A = occupancy mechanism |

---

## 11. Writing Timeline

| Week | Dates | Task | Deliverable |
|------|-------|------|-------------|
| 1 | Mar 10–16 | Generate Fig S1; compile final tables in JAE format | Figures + tables ready |
| 2 | Mar 17–23 | Expand reference list to ~50–60 citations | Updated bibliography |
| 3 | Mar 24–30 | Co-author review cycle begins | Draft circulated |
| 4 | Mar 31–Apr 6 | Incorporate co-author feedback; final revisions | Revised draft |
| 5 | Apr 7–13 | Format in JAE template; write cover letter | Submission package |
| 6 | Apr 14–20 | **Submit to *Journal of Animal Ecology*** | **Submitted** |

---

## 12. Working Files

| File | Path | Description |
|------|------|-------------|
| Manuscript draft (MD) | `paper_B_world_class_manuscript.md` | Full text |
| Manuscript draft (DOCX) | `paper_B_world_class_manuscript.docx` | Word format |
| Refined JAE version | `paper_B_world_class_manuscript_jae_refined.docx` | JAE-formatted |
| Title page | `paper_B_title_page.md` | Author info |
| Figure generator | `generate_paper_b_figures.R` | R script |
| JAE guidelines | `JAE_Guidelines.txt` | Submission rules |
| Figures directory | `figures/` | 6 PNG files |
| Tables directory | `tables/` | 7 CSV files |
