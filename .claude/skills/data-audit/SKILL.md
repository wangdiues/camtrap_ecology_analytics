# Skill: data-audit

Perform a dataset integrity audit on camera-trap data and write a report to `reports/audit/`.

## Trigger

User says `/data-audit` or asks to "audit the dataset" / "check data integrity".

## Steps

1. Read `config/config.yml` to locate `cfg$paths$cleaned_data_file` and `cfg$paths$raw_data`.
2. Read the cleaned CSV and report:
   - Row count, column names, NA counts per column
   - Date range (`DateTimeOriginal` min/max)
   - Species list and detection counts
   - Station list and detection counts
   - Duplicate records (same station + species + DateTimeOriginal)
   - Rows where `latitude` or `longitude` is NA or outside Bhutan bounding box (~26–28°N, 89–92°E)
3. Validate against JSON schemas in `config/schemas/` using `tests/test-data-contracts.R`.
4. Check `data/raw/station_metadata/combined_station_records.csv` row count vs cleaned file.
5. Write findings to `reports/audit/data_audit_<YYYY-MM-DD>.md` (create dir if needed).
6. Summarize pass/fail status to the user.

## Output

- `reports/audit/data_audit_<YYYY-MM-DD>.md` — detailed findings
- Console summary: counts, any critical issues flagged

## Notes

- Do not modify any file under `data/raw/` or `data/interim/`.
- Flag (do not fix) any anomalies found; let the user decide corrective action.
