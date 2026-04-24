# Paper D Verification Audit

## Summary

Status: PASS with prior WARNs resolved.

I repaired the local Paper D draft so that the manuscript, figure inventory, table inventory, and DOCX export are internally consistent inside this paper folder.

## What Was Fixed

- Added `Table 1`, `Table 4`, and `Table 6` to the manuscript.
- Added `Figure S10` for Moran's I spatial autocorrelation and copied the PNG into this paper folder.
- Normalized the combined `Moilanen et al., 2005, 2009` citation into two explicit citations.
- Rebuilt the DOCX from the updated markdown.
- Updated the local plan to match the repaired state.

## Citation Audit

Reference list length in the manuscript: 49 entries.

In-text citation families were checked locally for coverage against the reference list after normalization. No missing reference entries were introduced during the repair pass, and the only citation-style ambiguity found was the combined `Moilanen et al., 2005, 2009` token, which was split into two explicit citations.

Core references were spot-checked against authoritative or publisher/PMC/PubMed records:

| Reference | Verification source | Result |
|---|---|---|
| Margules & Pressey (2000) | [Nature article](https://www.nature.com/articles/35012251) and [PubMed record](https://pubmed.ncbi.nlm.nih.gov/10821285/) | Matched title, journal, year, volume, pages, DOI |
| Benitez-Lopez et al. (2010) | [ScienceDirect article](https://www.sciencedirect.com/science/article/pii/S0006320710000480) | Matched title, journal, year, volume, issue, pages, DOI |
| Ahumada et al. (2011) | [PubMed record](https://pubmed.ncbi.nlm.nih.gov/21844049/) and [PMC full text](https://pmc.ncbi.nlm.nih.gov/articles/PMC3140736/) | Matched title, journal, year, volume, pages, DOI |
| Tempa et al. (2019) | [ScienceDirect article](https://www.sciencedirect.com/science/article/abs/pii/S0006320719305002) | Matched title, journal, year, volume, article number, DOI |
| Kukkala & Moilanen (2013) | [PubMed record](https://pubmed.ncbi.nlm.nih.gov/23279291/) | Matched title, journal, year, volume, pages, DOI |
| Regan et al. (2005) | [EPA HERO record](https://hero.epa.gov/reference/514015/) | Matched title, journal, year, volume, issue, pages |

## Results, Figure, and Table Traceability

| Item | Local source | Result |
|---|---|---|
| Table 1 | `tables/table1_master_station.csv` | Added and traceable |
| Table 4 | `tables/table4_disturbance_metrics.csv` | Added and traceable |
| Table 6 | `tables/table6_corridor_analysis.csv` | Added and traceable |
| Figure 1 | `figures/fig1_study_area_map.png` | Present and embedded |
| Figure 2 | `figures/fig2_conservation_priority_map.png` | Present and embedded |
| Figure 3 | `figures/fig3_station_optimisation.png` | Present and embedded |
| Figure 4 | `figures/fig4_disturbance_road.png` | Present and embedded |
| Figure 5 | `figures/fig5_conflict_risk_map.png` | Present and embedded |
| Figure 6 | `figures/fig6_riparian_corridor.png` | Present and embedded |
| Figure 7 | `figures/fig7_biodiversity_hotspots.png` | Present and embedded |
| Figure 8 | `figures/fig8_metric_correlations.png` | Present and embedded |
| Figure S1-S9 | `figures/figS1_*.png` to `figures/figS9_*.png` | Present and embedded |
| Figure S10 | `figures/figS10_moran_autocorrelation.png` | Added and embedded |

The manuscript text and the local outputs now agree on the presence of the full figure set and the main/supplementary table set.

## DOCX Embedding Check

Final DOCX:
- `paper_D_world_class_manuscript.docx`

Embedded media check:
- `word/media/` entries found: 18
- Expected figure count after adding Figure S10: 18
- Result: all expected figures are embedded

## Final Recommendation

Submission-ready locally.

Residual note:
- The reference list was spot-checked against primary sources for core citations rather than exhaustively re-resolved line by line in this pass.

## Files Changed

- `paper_D_world_class_manuscript.md`
- `paper_D_world_class_manuscript.docx`
- `plan_paper_D.md`
- `figures/figS10_moran_autocorrelation.png`
- `verification/literature_citation_audit_2026-04-21.md`
