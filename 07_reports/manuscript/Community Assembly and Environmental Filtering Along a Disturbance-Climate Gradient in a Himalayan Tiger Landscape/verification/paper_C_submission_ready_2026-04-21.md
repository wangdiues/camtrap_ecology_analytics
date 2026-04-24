# Paper C Submission Readiness Check

Date: 2026-04-21

## Summary

- Status: PASS
- Scope: Paper C only
- Package rebuilt locally from `paper_C_world_class_manuscript.md` to `paper_C_world_class_manuscript.docx`
- No files outside the Paper C folder were edited

## Validation Results

### Manuscript / Results Consistency

- Co-occurrence summary now matches the source table:
  - 214 significant pairs out of 990
  - 143 positive, 71 negative
- Species accumulation wording now matches the source output:
  - curve flattens beyond about 120 stations
  - 73 species at 149 stations
- Climate-results paragraph now matches the figure and local station summary:
  - bio1 and bio15 are described as positive richness gradients
  - bio12 is described as a weak positive activity gradient
- Figure 5 caption now matches the actual panel structure in the generated image

### Figures and Tables

- Main figure inventory is present in the manuscript:
  - Figures 1-7
- Supporting figures are embedded in a new Supporting Information section:
  - Figure S1a and S1b
  - Figure S2
  - Figure S3
  - Figure S4
- Main manuscript tables remain aligned with local CSV outputs:
  - Table 1 through Table 5
- Supplementary CSV tables remain in the paper folder and are unchanged

### References / Citations

- Reference list count after cleanup: 38
- In-text citation coverage: 38 / 38 reference entries cited
- Uncited references removed:
  - Gibson, 2011
  - Murphy & Romanuk, 2014
  - Thuiller et al., 2005

### DOCX Embedding Check

- DOCX file regenerated successfully with pandoc
- `word/media/` exists in the DOCX archive
- Embedded media count: 12
  - 7 main figures
  - 5 supporting figures / panels

## Representative External Spot Checks

These were used to confirm key citation metadata against authoritative publisher pages:

- [HilleRisLambers et al. 2012](https://www.annualreviews.org/eprint/eMEjqBwWZ7yWIDajmx7H/full/10.1146/annurev-ecolsys-110411-160411)
- [Benitez-Lopez et al. 2010](https://www.sciencedirect.com/science/article/pii/S0006320710000480)
- [Pebesma 2018](https://journal.r-project.org/archive/2018/RJ-2018-009/index.html)
- [Fick & Hijmans 2017](https://doi.org/10.1002/joc.5086)
- [Veech 2013](https://doi.org/10.1111/j.1466-8238.2012.00789.x)
- [Tempa et al. 2019](https://www.sciencedirect.com/science/article/abs/pii/S0006320719305002)

## Changed Files

- `paper_C_world_class_manuscript.md`
- `paper_C_world_class_manuscript.docx`
- `verification/paper_C_submission_ready_2026-04-21.md`
