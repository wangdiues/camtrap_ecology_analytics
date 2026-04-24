# Manuscript Writing Instructions

Use this as the local workflow for all six manuscript folders under `07_reports/manuscript/`.

## Core Rule

Everything stays local in `F:\camtrap_ecology_analytics`.

## Local Review Stack

- Skills live in `.claude/skills/`
- Agents live in `.claude/agents/`
- Paper work lives only inside each title-named paper folder

## Required Local Skills

- `manuscript-check` for publication-safety checks
- `repro-check` for reproducibility and environment checks
- `academic-research-verification` for literature, citation, result, and DOCX validation

## Required Local Agents

- `scientific-integrity-reviewer` for analysis-threshold and model-change review
- `reproducibility-auditor` for deterministic-build review
- `literature-citation-verifier` for source-backed literature and citation checking

## Workflow

### Step 1 - Literature and Citation Verification

Use the internet to verify every reference and every in-text citation.

Minimum standard:

- Search primary sources, publisher pages, Crossref, and PubMed when relevant
- Verify author list, year, title, journal, volume, issue, pages, and DOI
- Confirm every in-text citation appears in the reference list
- Confirm every reference entry is cited in the manuscript
- Flag missing or unresolved DOIs

### Step 2 - Result and Figure Validation

Check that every number in the manuscript is traceable to a source file.

Minimum standard:

- Every statistic must match the underlying CSV or R output exactly
- Every figure must exist in the paper folder
- Every table must be traceable to a CSV or generated table file
- Figure captions must match the figure inventory in the plan

### Step 3 - DOCX Export

Generate the manuscript export with embedded figures:

```bash
cd "F:/camtrap_ecology_analytics/07_reports/manuscript/<paper folder>"
pandoc <manuscript>.md -o <manuscript>.docx --from markdown --to docx --resource-path=.
```

Verify after export:

- The DOCX file opens correctly in Word
- Figures are embedded, not linked
- The archive contains `word/media/`
- The number of embedded figures matches the manuscript figure count

### Step 4 - Final Review

Before submission, confirm:

- All citations are real and verified
- All references are complete and consistent
- All figures and tables are source-backed
- All results match pipeline outputs
- The DOCX contains embedded figures
- The paper folder is self-contained and local

## Paper Folders

Work only inside these folders:

- `Tiger Occupancy and Large Ungulate Distribution Along a Human Pressure Gradient in South-Central Bhutan`
- `Spatiotemporal Risk Partitioning Among Tigers, Prey, and Human Activity in South-Central Bhutan`
- `Community Assembly and Environmental Filtering Along a Disturbance-Climate Gradient in a Himalayan Tiger Landscape`
- `Spatial Conservation Prioritisation Under Uncertainty - A Multi-Criteria Framework for Camera-Trap Monitoring Networks in a Himalayan Tiger Landscape`
- `A Behavioural Early Warning System for Camera-Trap Monitoring Networks - Composite Index Construction, Validation, and Application in a Himalayan Tiger Landscape`
- `camtrap_ecology_analytics - A Reproducible Pipeline for Camera-Trap Community Ecology`
