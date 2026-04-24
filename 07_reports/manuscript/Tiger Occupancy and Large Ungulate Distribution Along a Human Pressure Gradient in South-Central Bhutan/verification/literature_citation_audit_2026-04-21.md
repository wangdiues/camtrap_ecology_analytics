# Paper A Verification Report

Date: 2026-04-21

## Summary

- Status: PASS
- Scope: Paper A only
- Output checked: `paper_A_world_class_manuscript.md` and regenerated `paper_A_world_class_manuscript.docx`

## What Was Fixed

- Standardized species naming to `Asian Elephant` throughout the manuscript.
- Added missing `Table 1`, `Table 2`, `Table S1`, and `Table S2` blocks to the markdown source.
- Corrected the elephant elevation figure sequence so the manuscript now references `fig2e_prediction_asian_elephant_elev.png` as Figure 2d.
- Added `MacKenzie & Bailey (2004)` to the GOF methods citation.
- Updated bibliography entries with missing DOI metadata.
- Replaced the incorrect Penjor 2021 reference with the correct Ecological Indicators paper.
- Removed uncited references for `Ahumada et al. (2011)` and `Carter et al. (2012)`.

## Citation Audit

| Item | Result |
|---|---|
| In-text citations vs references | Clean after cleanup |
| Uncited references | Removed `Ahumada` and `Carter` |
| Missing DOI metadata | Added for `Dorji`, `MacKenzie & Bailey`, `Meek`, `Sollmann`, `Tempa`, `Thinley`, `Wang` |
| Penjor reference | Corrected to `Vulnerability of mammal communities...` with DOI `10.1016/j.ecolind.2020.107085` |

## Results Consistency

| Check | Result |
|---|---|
| Table 1 survey design | Matches local station-level survey summary |
| Table 2 model summary | Matches local AICc tables (`barking_deer`, `sambar_deer`, `gaur`, `asian_elephant`) |
| Table 3 occupancy estimates | Matches `tables/table3_occupancy_estimates.csv` |
| Table 4 goodness of fit | Matches `tables/table4_goodness_of_fit.csv` |
| Table 5 Moran's I | Matches `tables/table5_moran_i.csv` |
| Table S1/S2 two-species models | Matches `tables/tableS1_two_species_aic.csv` and `tables/tableS2_two_species_coefs.csv` |

## Figure And Table Provenance

| Asset | Result |
|---|---|
| Main-text figures referenced in markdown | 22 |
| Embedded media files in DOCX | 22 |
| Figure embedding check | PASS, `word/media/` is present and populated |
| Legacy unused figure asset | Removed from the folder; no longer present or referenced |

## DOCX Check

- `paper_A_world_class_manuscript.docx` was regenerated with pandoc.
- The archive contains `word/media/`.
- Embedded figure count matches the markdown figure references.

## Changed Files

- `paper_A_world_class_manuscript.md`
- `paper_A_world_class_manuscript.docx`
- `verification/literature_citation_audit_2026-04-21.md`
