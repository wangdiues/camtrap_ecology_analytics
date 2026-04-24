# Skill: academic-research-verification

Verify manuscript literature, citations, references, figures, tables, and reported results using internet-backed source checks.

## Trigger

User asks for literature research, citation verification, reference auditing, source validation, or a "world class" manuscript package.

## Scope

Use this skill for manuscript folders under `07_reports/manuscript/` only. Keep all reports and working notes inside the active paper folder.

## Steps

1. Read the paper plan and manuscript draft in the active paper folder.
2. Extract every in-text citation and every reference entry.
3. Verify each citation against authoritative sources:
   - Crossref REST API and publisher metadata pages for DOI, title, authors, journal, volume, issue, and pages.
   - PubMed / NCBI E-utilities when Crossref is incomplete or when the topic is clearly indexed there.
   - Publisher landing pages for final confirmation when needed.
4. Flag any mismatch in:
   - author list
   - year
   - title
   - journal
   - volume / issue / pages
   - DOI
   - in-text citation not present in references
   - reference entry not cited in text
5. Verify manuscript claims against local source files:
   - numbers in text match CSV / R output values exactly
   - figure and table labels match the manuscript and plan
   - no invented statistics or unsupported claims
6. Verify figure and table provenance:
   - each figure exists
   - each table source is named
   - main-text figures are embedded in the DOCX
   - supplementary figures/tables are labeled consistently
7. Verify the final DOCX:
   - confirm the archive contains `word/media/`
   - confirm every expected figure is embedded
   - confirm figure count matches the manuscript figure inventory
8. Write a report inside the active paper folder, ideally under `verification/`, with:
   - citation audit table
   - results consistency table
   - figure/table provenance table
   - DOCX embedding check
   - final PASS / WARN / FAIL summary

## Output

- `verification/literature_citation_audit_<YYYY-MM-DD>.md`
- Optional support files such as extracted metadata tables or DOI lookup logs

## Notes

- This skill is read-only.
- Prefer primary sources and publisher metadata over secondary summaries.
- If a citation cannot be validated confidently, flag it rather than guessing.
- Treat missing DOIs as a finding, not as an error to silently ignore.
