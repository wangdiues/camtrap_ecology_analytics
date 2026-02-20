# Skill: manuscript-check

Validate that the pipeline is publication-safe: all outputs are script-derived, no manual edits, no suppressed errors.

## Trigger

User says `/manuscript-check` or asks to "check publication readiness" / "pre-submission check".

## Steps

1. **Silent error suppression** — grep `src/` for `tryCatch` blocks lacking a `message` or `warning` or log call inside the handler. Flag each hit.
2. **Hard-coded numeric thresholds** — grep `src/analysis_scripts/` for bare numeric literals in filter/subset calls (e.g., `> 0.5`, `< 30`). List them for human review; do not change.
3. **Output file provenance** — for each file in `results/` modified in the last 7 days, verify it was produced by a pipeline script (not edited directly). Check git blame or mtime vs last pipeline run log (`results/pipeline/stage_execution_log.csv`).
4. **Figure/table integrity** — confirm no `.png`, `.pdf`, `.csv`, or `.xlsx` under `results/` is tracked in git without a corresponding generating script in `config/config.yml`.
5. **renv.lock consistency** — run `Rscript -e "renv::status()"` and confirm no packages are out of sync.
6. **Manifest smoke test** — run `Rscript -e "targets::tar_manifest(script='src/pipelines/_targets.R')"` and confirm it exits 0.
7. Write report to `reports/manuscript/manuscript_check_<YYYY-MM-DD>.md`.

## Output

- `reports/manuscript/manuscript_check_<YYYY-MM-DD>.md`
- Console: PASS / WARN / FAIL per check with file:line references

## Notes

- This skill is read-only. It reports findings; it does not modify scientific code.
- Suppressed errors are a FAIL for publication readiness.
