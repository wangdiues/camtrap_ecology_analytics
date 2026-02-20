# Dataset Integrity Audit — 2026-02-20

**Project:** camtrap_ecology_analytics
**Auditor:** Claude Code (automated)
**Audit date:** 2026-02-20
**Files examined:**
- `data/raw/station_metadata/combined_station_records.csv` (raw input)
- `data/raw/station_metadata/camera_trap_data_cleaned.csv` (canonical cleaned output)
- `config/schemas/cleaned_data.schema.json`
- `config/schemas/record_table.schema.json`
- `config/schemas/station_metadata.schema.json`

---

## 1. Row / Column Counts

| Metric | Value |
|--------|-------|
| Raw file rows (excl. header) | 18,350 |
| Cleaned file rows (excl. header) | 18,348 |
| Rows dropped during cleaning | **2** |
| Columns in cleaned file | 18 |

**Columns present:**
`station`, `Species`, `DateTimeOriginal`, `Date`, `Time`, `delta.time.secs`, `delta.time.mins`, `delta.time.hours`, `delta.time.days`, `Directory`, `FileName`, `n_images`, `latitude`, `longitude`, `setup_date`, `retrieval_date`, `Species_Original`, `DateTimeOriginal_Raw`

**STATUS: PASS** — 2 rows were removed during cleaning. The drop is small (0.01%) and expected for a cleaning stage. The reason for removal is not logged in the cleaned file; recommend verifying in `src/R/analysis/clean_validate.R`.

---

## 2. NA Counts per Column

**STATUS: PASS** — Zero NA values detected in any column of the cleaned file. All 18,348 records are fully populated.

---

## 3. Date Range (DateTimeOriginal)

| Metric | Value |
|--------|-------|
| Format detected | ISO 8601 with Z suffix (`YYYY-MM-DDTHH:MM:SSZ`) |
| Minimum | 2022-01-15 15:30:20 UTC |
| Maximum | 2022-12-30 09:55:42 UTC |
| NA / unparseable | 0 |
| Records parsed successfully | 18,348 / 18,348 |

**STATUS: PASS** — All timestamps parsed successfully. Date range spans the full 2022 calendar year, consistent with the study period configured in pipeline docs.

---

## 4. Species List and Detection Counts

**Total unique Species strings (raw):** 214
**CRITICAL ISSUE: High taxonomic name fragmentation** — the 214 strings collapse to far fewer actual taxa when accounting for capitalisation variants, spelling errors, and hyphenation inconsistencies (see Section 8 below).

Top 10 detections (by raw Species string, aggregated for clarity):

| Species (canonical) | Approx. Detections |
|---------------------|--------------------|
| Barking Deer | 3,168 |
| Sambar Deer | ~2,943 |
| Gaur | ~2,594 |
| Elephant | ~1,594 |
| Human | 1,356 |
| Bird | 1,061 |
| Wild Pig | ~837 |
| Cattle | 310 |
| Leopard Cat | ~255 |
| Common Leopard | ~205 |
| Tiger | 183 |

**STATUS: FAIL (flag only)** — 214 species strings is anomalously high. See Section 8 for the full breakdown of name variants. Downstream models using `Species` as a factor will silently split detections across multiple levels.

---

## 5. Station List and Detection Counts

**Total unique stations:** 149
**Station prefixes observed:** `PWS_` (31 stations + 1 transect station), `RMNP_` (91 stations), `SFD_` (29 stations)
**Station ID format:** All 18,348 records match pattern `^(PWS|RMNP|SFD)_` — no non-standard prefixes.

Detection range across stations: minimum 13 (RMNP_005, SFD_005), maximum 517 (PWS_020_Balukhar).

**STATUS: PASS** — Station identifiers are consistently formatted and no unknown prefixes were found.

**Minor flag:** Station `RMNP_034` and `RMNP_044` are absent from the detection data (the sequence skips from RMNP_033 to RMNP_035, and from RMNP_043 to RMNP_045). This may indicate decommissioned or missing cameras; recommend confirming against deployment records.

---

## 6. Duplicate Records

**Duplicate check key:** (`station`, `Species`, `DateTimeOriginal`)

| Metric | Value |
|--------|-------|
| Duplicate rows found | 0 |

**STATUS: PASS** — No exact duplicate detections (same station + species + timestamp) were found.

---

## 7. Spatial Integrity (Bhutan Bounding Box: 26–28°N, 89–92°E)

| Metric | Value |
|--------|-------|
| NA latitude | 0 |
| NA longitude | 0 |
| Records outside bounding box | 0 |

**STATUS: PASS** — All 18,348 records have valid, non-null coordinates that fall within the expected Bhutan study area bounding box.

---

## 8. Schema Validation (config/schemas/cleaned_data.schema.json)

Required columns per schema: `station`, `Species`, `DateTimeOriginal`, `Date`, `Time`, `latitude`, `longitude`, `setup_date`, `retrieval_date`

| Column | Present? |
|--------|----------|
| station | PRESENT |
| Species | PRESENT |
| DateTimeOriginal | PRESENT |
| Date | PRESENT |
| Time | PRESENT |
| latitude | PRESENT |
| longitude | PRESENT |
| setup_date | PRESENT |
| retrieval_date | PRESENT |

**STATUS: PASS** — All nine schema-required columns are present in the cleaned file.

---

## 9. Species Name Anomalies (Critical Data Quality Flag)

### 9a. Station ID appearing as Species value

**CRITICAL:** The string `RMNP_041_Chapgontop` appears in the `Species` column for 4 records at station `RMNP_041_Chapgontop`. This is clearly a data entry error where the station ID was entered in place of a species name. These 4 records should be investigated and corrected.

### 9b. Case / Spelling Variants (Likely Duplicates)

32 species-level concepts have multiple capitalisation or spelling variants that will be treated as separate species by all downstream models. Combined detection counts below show the true scale:

| Canonical Name | Variants | Combined Detections |
|---------------|----------|---------------------|
| Common Leopard | 5+ variants incl. misspellings | ~205 |
| Himalayan Palm Civet | 2 case variants | ~221 |
| Himalayan Serow | 2 case variants | ~211 |
| Leopard Cat | 2 case variants | ~255 |
| Large Indian Civet | 3 case variants | ~147 |
| Himalayan Black Bear | 2 case variants | ~166 |
| Assamese Macaque | 2 case variants | ~97 |
| Common Palm Civet | 3 case variants | ~96 |
| Himalayan Crestless Porcupine | 2 case variants | ~91 |
| Red Junglefowl | 2 case variants | ~84 |
| Crab Eating Mongoose (no hyphen) | 2 case variants | ~80 |
| Marbled Cat | 2 case variants | ~78 |
| Capped Langur | 2 case variants | ~28 |
| Wild Dog | 2 case variants | ~75 |
| Clouded Leopard | 2 case variants | ~40 |
| Kalij Pheasant | 2 case variants | ~67 |
| Yellow-throated Martin/Marten | multiple variants | ~100+ |
| Asiatic Golden Cat | 3 case variants | ~51 |
| ... (14 more) | | |

**Additionally noted misspellings** (distinct from case variants):
- `Guar` (should be `Gaur`, 45 records)
- `Veichle` / `Vehicle` (55 + 110 records)
- `Samber Deer` / `Samber` (should be `Sambar`, 11+2 records)
- `Himalayan crestless procupine` (should be `porcupine`, 12 records)
- Various mongoose hyphenation inconsistencies (`Crab-eating` vs `Crab eating`)
- `Black strok` / `Black strock` / `Black strok` (should be `Black stork`)

**STATUS: FAIL (flag only)** — Species name normalisation has not been applied in the cleaning stage or is incomplete. Models using `Species` as a grouping variable will produce incorrect results for all taxa with name variants. Recommend implementing a controlled species vocabulary or name-mapping table before any phase2+ analysis.

---

## 10. Summary Pass/Fail Table

| Check | Status | Notes |
|-------|--------|-------|
| Row counts (raw vs cleaned) | PASS | 2 rows dropped, expected |
| NA values per column | PASS | Zero NAs in all 18 columns |
| DateTimeOriginal format & range | PASS | All 18,348 parsed; 2022-01-15 to 2022-12-30 |
| Duplicate records | PASS | Zero exact duplicates |
| Spatial coordinates (Bhutan bbox) | PASS | Zero out-of-bounds or null coordinates |
| Schema required columns | PASS | All 9 required columns present |
| Station ID format | PASS | All records match PWS/RMNP/SFD prefix pattern |
| Missing station IDs in sequence | FLAG | RMNP_034, RMNP_044 absent — verify deployment records |
| Species data entry error (station as species) | CRITICAL FAIL | 4 records at RMNP_041 have station ID as Species |
| Species name normalisation | FAIL | 214 raw strings; 32+ case/spelling variant groups identified |

**Overall: 7 PASS, 1 FLAG, 1 FAIL, 1 CRITICAL FAIL**

---

## Recommendations

1. **URGENT:** Correct the 4 records where `Species = 'RMNP_041_Chapgontop'`. Investigate source images to determine the actual species.
2. **HIGH:** Implement a species name lookup/normalisation table (e.g., `config/species_lookup.csv`) mapping all raw name variants to canonical names. Apply this during the `clean_validate` stage.
3. **MEDIUM:** Document the 2 rows dropped by the cleaning stage — log the reason (e.g., invalid datetime, missing station) in a cleaning report or within `stage_execution_log.csv`.
4. **LOW:** Confirm whether RMNP_034 and RMNP_044 camera stations were deployed. If not, document in `docs/data_dictionary.md`.
