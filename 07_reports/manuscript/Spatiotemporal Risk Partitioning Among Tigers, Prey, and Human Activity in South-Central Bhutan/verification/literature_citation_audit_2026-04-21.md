# Paper B Verification Report

**Paper:** Spatiotemporal Risk Partitioning Among Tigers, Prey, and Human Activity in South-Central Bhutan  
**Folder scope:** Paper B only  
**Run date:** 2026-04-21  
**Status:** PASS

## Summary

- Rebuilt `paper_B_world_class_manuscript.docx` from the updated markdown draft.
- Confirmed the DOCX contains embedded figures in `word/media/`.
- Corrected the only manuscript-vs-local-summary mismatch I found in Table 1:
  - Wild Boar stations: `92` -> `110`
  - Himalayan Serow stations: `48` -> `55`
- Aligned package-version citations with `renv.lock`:
  - `circular` `0.4-95` -> `0.5-2`
  - `overlap` `0.3.2` -> `0.3.9`
  - `renv` `1.0.7` -> `1.1.7`

## Local Result Consistency

| Item | Source | Check |
|---|---|---|
| Table 1 | `tables/table1_survey_summary.csv` | PASS after correcting Wild Boar and Himalayan Serow station counts |
| Table 2 | `tables/table2_dhat4_overlap.csv` | PASS |
| Table 3 | `tables/table3_return_times.csv` | PASS |
| Table 4 | `tables/table4_nocturnality.csv` | PASS |
| Table 5 | `tables/table5_conditional_overlap.csv` | PASS |
| Table S1 | `tables/tableS1_tiger_human_overlap.csv` | PASS |
| Table S2 | `tables/tableS2_moon_phase.csv` | PASS |
| Figures 1-6 | `figures/fig1_study_area.png` .. `figures/fig6_moon_phase.png` | PASS |

## DOCX Embedding Check

| Check | Result |
|---|---|
| DOCX archive readable | PASS |
| `word/media/` present | PASS |
| Embedded image count | `6` |
| Expected figure count in manuscript | `6` |
| Embedded figures match manuscript figures | PASS |

## Citation Audit

I reviewed the bibliography entries against primary sources and official metadata pages. The following checks were confirmed directly:

| Reference | Source used | Result |
|---|---|---|
| Carter et al. 2012 | PubMed / PMC: https://pubmed.ncbi.nlm.nih.gov/22949642/ | PASS |
| Carter et al. 2015 | ScienceDirect / SESYNC page: https://www.sciencedirect.com/science/article/pii/S2351989414000833 | PASS |
| Gaynor et al. 2018 | Science Explorer / repository pages: https://scixplorer.org/abs/2018Sci...360.1232G/abstract ; https://scholarworks.boisestate.edu/hes_facpubs/33/ | PASS |
| Ridout & Linkie 2009 | Kent Academic Repository: https://kar.kent.ac.uk/24237/ | PASS |
| MacKenzie et al. 2002 | USGS Publications Warehouse: https://www.usgs.gov/publications/estimating-site-occupancy-rates-when-detection-probabilities-are-less-one | PASS |
| Ferrari & Cribari-Neto 2004 | Taylor & Francis: https://www.tandfonline.com/doi/abs/10.1080/0266476042000214501 | PASS |
| Cribari-Neto & Zeileis 2010 | JSS: https://www.jstatsoft.org/article/view/v034i02 | PASS |
| Frid & Dill 2002 | Ecology and Society / DOAJ: https://www.ecologyandsociety.org/vol6/iss1/art11/main.html ; https://doaj.org/article/f358037e8d39463ab93f483d03570aa0 | PASS |
| Laundre et al. 2010 | Open Ecology Journal / repository page: https://www.researchgate.net/publication/236325388_The_Landscape_of_Fear_Ecological_Implications_of_Being_Afraid | PASS |
| Sollmann 2018 | African Journal of Ecology metadata / DOI page: https://www.researchgate.net/publication/329284361_A_gentle_introduction_to_camera-trap_data_analysis ; https://colab.ws/articles/10.1111%2Faje.12557 | PASS |
| Tempa et al. 2019 | University of Montana / ScienceDirect: https://umimpact.umt.edu/en/publications/the-spatial-distribution-and-population-density-of-tigers-in-moun ; https://www.sciencedirect.com/science/article/abs/pii/S0006320719305002 | PASS |
| Karanth & Nichols 1998 | USGS Publications Warehouse: https://pubs.usgs.gov/publication/5223315 | PASS |
| Rovero & Zimmermann 2016 | Publisher page: https://pelagicpublishing.com/collections/data-in-the-wild/products/camera-trapping-for-wildlife-research | PASS |
| Landau 2021 | JOSS: https://joss.theoj.org/papers/10.21105/joss.02959 | PASS |

### Notes on package citations

- `circular` package citation updated to match `renv.lock` version `0.5-2`.
- `overlap` package citation updated to match `renv.lock` version `0.3.9`.
- `renv` package citation updated to match `renv.lock` version `1.1.7`.

## Final Recommendation

**PASS.** The manuscript is internally consistent with the local tables, figures, and regenerated DOCX, and the embedded figures check passes.
