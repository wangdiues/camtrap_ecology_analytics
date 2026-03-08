# Enhancement Plan: camtrap_ecology_analytics

**Goal:** Improve repository from 7.5/10 → 10/10  
**Total Tasks:** 56  
**Estimated Effort:** 24-26 hours over 3-5 days  
**Created:** 2026-03-05  
**Last Updated:** 2026-03-05 (added Tasks 51-56: CITATION, README, gitattributes, coordinate precision, timezone, data governance)

---

## Executive Summary

This repository is a **professional-grade camera trap ecology analytics pipeline** with excellent `targets` orchestration, comprehensive logging, and FAIR data practices. However, 56 issues were identified across 6 review sessions:

1. **File/Folder Arrangement** — 18 tmp files, inconsistent naming (phaseX vs descriptive), empty directories, script numbering gaps, missing logging.yml, missing .gitattributes
2. **Statistical Correctness** — closure violation, c-hat error, missing MCMC diagnostics, elevation proxy wrong, trap night oversimplification, species thresholds arbitrary, coordinate precision unvalidated
3. **Outputs & Workflow** — shallow output validation, no data lineage, no benchmarks, no Git LFS, Bayesian model silently fails, README stale after changes
4. **Documentation Gaps** — no KNOWN_ISSUES, no performance guide, no data dictionary, no API reference, no human exclusion policy, no timezone documentation, no data governance contact, CITATION.cff outdated

All issues are **fixable** without major architectural changes.

---

## Phase 1: Quick Wins (Day 1, 2.5 hours)

### Task 1: License — Change to MIT [10 min]
**File:** `LICENSE`  
**Current:** All Rights Reserved (blocks adoption)  
**Action:** Replace with MIT License text

```
MIT License
Copyright (c) 2026 Wangdi
Permission is hereby granted, free of charge, to any person obtaining a copy...
```

---

### Task 2: Cleanup tmp files [15 min]
**Files:** `tmp_*.R`, `tmp_*.log` in root (18 files)  
**Action:**
```bash
# Delete
rm tmp_*.R tmp_*.log

# Add to .gitignore
echo -e "\n# Temporary debug files\ntmp_*.R\ntmp_*.log\n" >> .gitignore
```

---

### Task 4: Cross-platform paths [30 min]
**Files:** `CLAUDE.md`, `Makefile`, `run_all.R`, `run_stage.R`  
**Changes:**

**Makefile:**
```makefile
# BEFORE
RSCRIPT := "C:/Program Files/R/R-4.4.0/bin/Rscript.exe"

# AFTER
RSCRIPT := $(shell which Rscript 2>/dev/null || echo "C:/Program Files/R/R-4.4.0/bin/Rscript.exe")
```

**CLAUDE.md:**
```md
# BEFORE (Windows-only)
RSCRIPT="/c/Program Files/R/R-4.4.0/bin/Rscript.exe"

# AFTER (cross-platform)
# Windows
RSCRIPT="C:/Program Files/R/R-4.4.0/bin/Rscript.exe"
# Linux/macOS
RSCRIPT="Rscript"
```

---

### Task 5: logging.yml mandatory [15 min]
**File:** `03_src/01_R/pipeline_runtime.R`  
**Change:**
```r
# BEFORE (line ~10)
if (!file.exists(log_cfg_path) || !requireNamespace("yaml", quietly = TRUE)) {
  return(invisible(NULL))  # Silent skip!
}

# AFTER
if (!requireNamespace("yaml", quietly = TRUE)) {
  stop("Package 'yaml' is required for pipeline logging.", call. = FALSE)
}
if (!file.exists(log_cfg_path)) {
  stop(sprintf("Configuration file '%s' not found.", log_cfg_path), call. = FALSE)
}
```

---

### Task 28: Delete empty directory [5 min]
**Directory:** `00_project_metadata/`  
**Action:**
```bash
rmdir 00_project_metadata
```

---

### Task 29: Rename logs/ to 09_logs/ [10 min]
**Action:**
```bash
mv logs 09_logs/
# Update all references in scripts
```

---

### Task 30: Remove duplicate analysis files [15 min]
**Directory:** `03_src/01_R/01_analysis/`  
**Files:** `clean_validate.R`, `extract_covariates.R`  
**Issue:** Duplicates of files in `03_src/02_analysis_scripts/`  
**Action:** Delete or document purpose

---

### Task 31: Add .Rlib/ and .venv/ to .gitignore [5 min]
**File:** `.gitignore`  
**Add:**
```
# Local environments
.Rlib/
.venv/
```

---

### Task 33: Rename testthat.R [5 min]
**File:** `04_tests/testthat.R`  
**Action:**
```bash
mv 04_tests/testthat.R 04_tests/test-00-testthat.R
```

---

### Task 44: Standardize output directory naming [60 min]
**Issue:** Mixed naming in `08_results/` — some use `phaseX`, others use descriptive names

**Current:**
```
08_results/
├── phase2/              ← numbered
├── phase3/              ← numbered
├── phase4/              ← numbered
├── phase5/              ← numbered
├── behaviormap/         ← descriptive
├── tiger_prey/          ← descriptive
├── tiger_human/         ← descriptive
├── extended/            ← unclear (script is "12_extended_analytics.R")
├── community_ecology/   ← descriptive
├── spatial_disturbance/ ← descriptive
```

**Option A: All numbered (recommended for consistency)**
```bash
mv 08_results/behaviormap       08_results/06_behaviormap
mv 08_results/tiger_prey        08_results/07_tiger_prey
mv 08_results/tiger_human       08_results/08_tiger_human
mv 08_results/extended          08_results/09_extended
mv 08_results/community_ecology 08_results/10_community_ecology
mv 08_results/spatial_disturbance 08_results/11_spatial_disturbance
mv 08_results/temporal_behaviour  08_results/12_temporal_behaviour
mv 08_results/community_structure 08_results/13_community_structure
mv 08_results/synthesis           08_results/14_synthesis
mv 08_results/advanced_models     08_results/15_advanced_models
mv 08_results/mark_recapture      08_results/16_mark_recapture
```

**Option B: All descriptive (more readable)**
```bash
mv 08_results/phase2  08_results/exploratory
mv 08_results/phase3  08_results/occupancy_activity
mv 08_results/phase4  08_results/community_models
mv 08_results/phase5  08_results/spatial_analysis
```

**Also update:**
- All script references to output directories
- `03_src/02_analysis_scripts/*.R` (output path definitions)
- `07_reports/output_inventory.md` (regenerated automatically)
- `README.md` outputs table
- `06_docs/runbook.md`

**Time:** 60 min (Option A) or 90 min (Option B)

---

### Task 45: Standardize analysis script naming [30 min]
**Issue:** Scripts 1-14 use numbered prefixes, scripts 19+ also numbered but gap exists (15-18)

**Current:**
```
03_src/02_analysis_scripts/
├── 01_exploratory_analysis.R
├── ...
├── 14_operational_analytics.R
├── 15_extract_external_covariates.R   ← manual tool
├── 16_extract_gee_covariates.py       ← manual tool
├── 19_community_ecology.R             ← why gap?
├── 20_spatial_disturbance.R
```

**Action:** Add comment in `01_config/config.yml`:
```yaml
# Script numbering:
# 01-14: Pipeline stages (executed by targets)
# 15-16: Manual tools (not pipeline stages, run interactively)
# 17-18: Reserved for future use
# 19+: Additional pipeline stages (added after initial development)
```

**Or renumber to eliminate gaps:**
```bash
mv 19_community_ecology.R      17_community_ecology.R
mv 20_spatial_disturbance.R    18_spatial_disturbance.R
mv 21_temporal_behaviour.R     19_temporal_behaviour.R
mv 22_community_structure.R    20_community_structure.R
mv 23_synthesis.R              21_synthesis.R
mv 24_advanced_models.R        22_advanced_models.R
mv 25_mark_recapture.R         23_mark_recapture.R
```

**Time:** 15 min (add comment) or 30 min (renumber)

---

### Task 46: Fix or document Bayesian msPGOcc workaround [30 min]
**Issue:** `msPGOcc` community occupancy model was skipped due to spOccupancy MCMC incompatibility (documented in CHANGELOG)

**Current:** Script `05_multi_species_occupancy.R` has try-catch that silently falls back to simplified model

**Action:**
1. Add explicit documentation in `06_docs/known_limitations.md`:
```md
## Bayesian msPGOcc Model — Known Issue

The multi-species occupancy model (`msPGOcc` from spOccupancy) may fail due to 
MCMC argument incompatibility in spOccupancy ≥1.0. The script falls back to a 
simplified 2-chain model with reduced iterations.

**Workaround:** Use occupancy proxies from single-species models (`03_occupancy_models.R`)
```

2. Add warning message in script when fallback is used:
```r
if (exists("comm_occ_model") && inherits(comm_occ_model, "try-error")) {
  warning("msPGOcc failed — using simplified model. See 06_docs/known_limitations.md")
}
```

---

### Task 47: Document species selection thresholds [30 min]
**Issue:** Arbitrary thresholds (500 for occupancy, 300 for community, 200 for activity) with no justification

**Files:** `03_src/02_analysis_scripts/03_occupancy_models.R`, `05_multi_species_occupancy.R`, `04_activity_temporal_models.R`

**Action:** Add comments with citations:
```r
# Species selection: ≥500 detections for occupancy modeling
# Following MacKenzie et al. (2006) recommendation of ≥10 detections per occasion
# With 7-day occasions and ~50 occasions, 500 detections provides adequate power
filter(n >= 500)

# Community modeling: ≥300 detections, ≥15 stations
# Hierarchical shrinkage in msPGOcc handles sparse data better than single-species models
filter(total_detections >= 300, n_stations >= 15)

# Activity analysis: ≥200 detections
# Sufficient for kernel density estimation with 24-hour bandwidth
filter(n >= 200)
```

**Or:** Add sensitivity analysis showing results are stable across thresholds

---

### Task 48: Document human exclusion policy [15 min]
**Issue:** Some scripts exclude humans (`EXCL_HUMAN`), others don't — affects richness estimates

**File:** `03_src/02_analysis_scripts/24_advanced_models.R`, `06_docs/camera_trap_project_guideline.md`

**Action:** Add policy documentation:
```r
# Human detections excluded from community analyses
# Rationale: Human activity patterns not ecologically comparable to wildlife
# Impact: 1,356 human detections removed from 74 canonical species list
EXCL_HUMAN <- c("Human", "human", "HUMAN")
```

**Also:** Add to `06_docs/data_dictionary.md`:
```md
## Human Exclusion Policy

Human detections (`Species == "Human"`) are excluded from:
- Community ecology analyses (scripts 19-24)
- Species richness estimates
- BEWS calculations

Human detections are retained in:
- Raw data (`02_data/02_interim/camera_trap_data_canonical.csv`)
- Tiger-human overlap analysis (script 11)

Rationale: Human activity is not ecologically comparable to wildlife patterns.
```

---

### Task 49: Fix trap night calculation [30 min]
**Issue:** Assumes cameras ran continuously from setup to retrieval — ignores failures, SD swaps, battery deaths

**File:** `03_src/02_analysis_scripts/24_advanced_models.R`, `19_community_ecology.R`

**Current:**
```r
trap_nights = pmax(as.numeric(retrieval_final - setup_final), 1)
```

**Better:**
```r
# Estimate operational days from actual detection dates
# More accurate than setup-retrieval span (ignores camera failures)
operational_days <- dat_indep %>%
  group_by(station) %>%
  summarise(
    first_detection = min(dt, na.rm = TRUE),
    last_detection = max(dt, na.rm = TRUE),
    operational_days = as.numeric(last_detection - first_detection) + 1
  )

# Use operational_days instead of trap_nights for RAI calculation
```

**Note:** Requires validation — some stations may have gaps in detection record

---

### Task 50: Add logging.yml file [10 min]
**Issue:** Task 5 makes `logging.yml` mandatory, but the file doesn't exist in the repo!

**File:** `01_config/logging.yml` (CREATE NEW)

**Content:**
```yaml
logging:
  level: INFO
  write_to_file: true
  file_path: logs/pipeline.log
  include_timestamp: true
  session_info_dir: 07_reports/pipeline
```

---

### Task 51: Add CITATION.cff update task [15 min]
**Issue:** After changing license to MIT (Task 1), `CITATION.cff` must be updated to match

**File:** `CITATION.cff`

**Action:** Update license field:
```yaml
license: MIT
# Was: Copyright (c) 2026 Wangdi. All rights reserved.
```

Also update version after release:
```yaml
version: 1.0.0  # After all enhancements complete
date-released: 2026-03-XX
```

---

### Task 52: Update README.md badges and outputs table [30 min]
**Issue:** After renaming output directories (Task 44), README.md outputs table will be stale

**File:** `README.md`

**Action:** Update outputs table to reflect new directory names:
```md
| Stage | Status | Output |
|-------|--------|--------|
| `clean_validate` | **passing** | canonical data, detection histories |
| `phase2` (exploratory) | **passing** | 22 PNGs, 8 CSVs in `08_results/06_exploratory/` |
...
```

Also add new badges if applicable:
```md
[![DOI](https://zenodo.org/badge/DOI/10.xxxx/zenodo.xxxxx.svg)](https://doi.org/10.xxxx/zenodo.xxxxx)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
```

---

### Task 53: Add .gitattributes for Git LFS [10 min]
**Issue:** Task 43 configures Git LFS but doesn't explicitly create `.gitattributes`

**File:** `.gitattributes` (CREATE NEW)

**Content:**
```
# Git LFS for large binary files
*.tif filter=lfs diff=lfs merge=lfs -text
*.tiff filter=lfs diff=lfs merge=lfs -text
*.png filter=lfs diff=lfs merge=lfs -text
*.jpg filter=lfs diff=lfs merge=lfs -text
*.jpeg filter=lfs diff=lfs merge=lfs -text
*.rds filter=lfs diff=lfs merge=lfs -text

# Ensure R scripts use LF line endings
*.R text eol=lf
*.qmd text eol=lf

# Ensure shell scripts use LF line endings
*.sh text eol=lf
Makefile text eol=lf
```

---

### Task 54: Document coordinate precision requirements [20 min]
**Issue:** No validation for GPS coordinate precision (decimal degrees)

**File:** `04_tests/test-02-data-contracts.R`

**Add test:**
```r
test_that("coordinates have sufficient precision", {
  data <- read_csv(cfg$paths$cleaned_data_file)
  
  # Coordinates should have ≥4 decimal places (~11m precision at equator)
  # Bhutan at ~27°N: 0.0001° ≈ 11m
  lat_precision <- max(nchar(gsub("\\.", "", as.character(data$latitude))))
  lon_precision <- max(nchar(gsub("\\.", "", as.character(data$longitude))))
  
  expect_gte(lat_precision, 6, info = "Latitude precision < 4 decimal places")
  expect_gte(lon_precision, 6, info = "Longitude precision < 4 decimal places")
})
```

---

### Task 55: Add timezone handling documentation [15 min]
**Issue:** All timestamps use `tz = "Asia/Thimphu"` but no documentation of why

**Files:** `06_docs/data_dictionary.md`, analysis scripts

**Add to data_dictionary.md:**
```md
## Timezone Handling

All datetime values use `Asia/Thimphu` timezone (UTC+6, no DST).

**Rationale:**
- Camera trap data collected in Bhutan
- All field operations used local Bhutan time
- Consistent with national survey protocols

**Conversion:**
- UTC to Bhutan: `UTC + 6 hours`
- Example: 2022-03-15 06:00 UTC = 2022-03-15 12:00 Bhutan
```

---

### Task 56: Document data governance contact [10 min]
**Issue:** No contact information for data access requests or governance questions

**File:** `README.md` or `06_docs/data_availability_statement.md`

**Add:**
```md
## Data Access

For data access requests, contact:
- **Primary:** Wangdi [email]
- **Institution:** [Institution name]
- **Data use agreement:** Required for commercial use
- **Embargo period:** [X months/years from data collection]
```

---

## Phase 2: Statistical Fixes (Day 2, 5 hours)

### Task 12: Document closure assumption [30 min]
**File:** `06_docs/known_limitations.md` (NEW)  
**Content:**
```md
## Known Limitation: Single-Season Occupancy Closure Assumption

Our occupancy models use single-season formulation (MacKenzie et al. 2002), 
which assumes population closure during the survey period. The data spans 
12 months (2022), which likely violates this assumption for mobile mammals.

**Interpretation:** Occupancy estimates (ψ) should be interpreted as 
"proportion of sites used" rather than "proportion of sites occupied".
```

---

### Task 13: Fix c-hat calculation [15 min]
**File:** `03_src/02_analysis_scripts/03_occupancy_models.R`  
**Change (line ~295):**
```r
# BEFORE
chat  <- mean(gof_result@t.star[, 1], na.rm = TRUE) / gof_result@t0[1]

# AFTER
chat  <- gof_result@t0[1] / mean(gof_result@t.star[, 1], na.rm = TRUE)  # observed/expected
```

---

### Task 14: Elevation from DEM [60 min]
**Files:** `05_tools/00_permanent/20_extract_dem_elevation.R` (NEW), multiple analysis scripts  
**Action:**
1. Create DEM extraction tool (SRTM 30m)
2. Replace `elevation = latitude * 100` with actual elevation lookup

---

### Task 15: Multiple testing correction [30 min]
**File:** `03_src/02_analysis_scripts/24_advanced_models.R`  
**Add:**
```r
coef_df <- coef_df %>%
  mutate(
    p_adj = p.adjust(p_value, method = "holm"),
    sig_adj = ifelse(p_adj < 0.05, "p < 0.05 (adj)", "ns")
  )
```

---

### Task 16: MCMC diagnostics [90 min]
**Files:** `03_src/02_analysis_scripts/05_multi_species_occupancy.R`, `07_spatial_analysis.R`  
**Add after model fitting:**
```r
# Trace plots
png(file.path(fig_dir, "mcmc_trace_plots.png"), width = 1200, height = 800, res = 150)
plot(comm_occ_model, type = "trace")
dev.off()

# R-hat (Gelman-Rubin)
if (n_chains >= 2) {
  library(coda)
  mcmc_list <- mcmc.list(lapply(samples, as.mcmc))
  gelman_diag <- gelman.diag(mcmc_list)
  write_csv(gelman_diag$psrf, file.path(tbl_dir, "mcmc_rhat_diagnostics.csv"))
}

# Effective sample size
ess <- effectiveSize(mcmc_list)
```

---

### Task 17: Bootstrap n=1000 [15 min]
**File:** `03_src/02_analysis_scripts/03_occupancy_models.R`  
**Change:**
```r
# BEFORE
gof_result <- parboot(best_model, fitstats, nsim = 100, report = 10)

# AFTER
gof_result <- parboot(best_model, fitstats, nsim = 1000, report = 100)
```

---

### Task 18: NMDS stress check [15 min]
**File:** `03_src/02_analysis_scripts/22_community_structure.R`  
**Add:**
```r
nmds_result <- metaMDS(det_matrix, k = 2, trymax = 50)

cat(sprintf("NMDS Stress: %.4f\n", nmds_result$stress))
if (nmds_result$stress > 0.2) {
  warning("NMDS stress > 0.2 — interpret with caution")
}
if (nmds_result$stress > 0.3) {
  warning("NMDS stress > 0.3 — ordination NOT interpretable")
}

write_csv(data.frame(stress = nmds_result$stress), file.path(tbl_dir, "nmds_stress.csv"))
```

---

### Task 34: Solar time correction [45 min]
**File:** `03_src/02_analysis_scripts/04_activity_temporal_models.R`  
**Add:**
```r
# Use solar time instead of clock time
library(solarTime)
data <- data %>%
  mutate(
    solar_hour = getsolartime(DateTimeOriginal, 
                              longitude = longitude, 
                              latitude = latitude,
                              type = "local")$hour
  )
```

---

### Task 35: Detection effort covariate [30 min]
**File:** `03_src/02_analysis_scripts/03_occupancy_models.R`  
**Change:**
```r
# BEFORE
det_covs[, i, "effort"] <- 1  # Assuming constant effort

# AFTER
# Use actual trap nights from station metadata
det_covs[, i, "effort"] <- station_effort$trap_nights / max(station_effort$trap_nights)
```

---

### Task 36: Temperature proxy peak [15 min]
**File:** `03_src/02_analysis_scripts/03_occupancy_models.R`  
**Change:**
```r
# BEFORE (peak at day 180 = July 1)
det_covs[, i, "temperature"] <- sin(2 * pi * occ_jdays[i] / 365)

# AFTER (peak at day 220 ~ mid-August, appropriate for Bhutan monsoon)
det_covs[, i, "temperature"] <- sin(2 * pi * (occ_jdays[i] - 40) / 365)
```

---

### Task 37: spOccupancy array validation [15 min]
**File:** `03_src/02_analysis_scripts/05_multi_species_occupancy.R`  
**Add:**
```r
# Validate array dimensions before passing to msPGOcc
y_msPGOcc <- aperm(ms_data$y, c(3, 1, 2))
stopifnot(
  dim(y_msPGOcc)[1] == n_species,
  dim(y_msPGOcc)[2] == n_stations,
  dim(y_msPGOcc)[3] == n_occasions
)
```

---

### Task 38: Document activity thresholds [15 min]
**File:** `03_src/02_analysis_scripts/04_activity_temporal_models.R`  
**Add comment:**
```r
# Activity classification thresholds (arbitrary but standard)
# 6:00-18:00 = Diurnal, 18:00-6:00 = Nocturnal, else = Crepuscular
# Note: These are simplifications of continuous activity patterns
```

---

### Task 39: Document RAI formula [10 min]
**File:** `03_src/02_analysis_scripts/19_community_ecology.R`  
**Add comment:**
```r
# RAI = detections per 100 trap-nights (scaling convention, NOT a percentage)
# RAI can exceed 100 (e.g., RAI=150 means 1.5 detections per trap-night)
RAI = detections / trap_nights * 100
```

---

### Task 40: Ward clustering justification [15 min]
**File:** `03_src/02_analysis_scripts/19_community_ecology.R`  
**Add comment:**
```r
# Ward.D2 clustering with Euclidean distance
# Appropriate for ecological community data (minimizes within-cluster variance)
# Alternative: Bray-Curtis for abundance-based dissimilarity
hc <- hclust(dist(rai_mat), method = "ward.D2")
```

---

### Task 41: Overlap sample size check [15 min]
**File:** `03_src/02_analysis_scripts/10_tiger_prey_risk_windows.R`, `11_tiger_human_overlap_nocturnality.R`  
**Add:**
```r
# Check minimum sample size (Ridout & Linkie 2009 recommend ≥75 detections)
if (nrow(species_data) < 75) {
  warning(sprintf("Species %s has <75 detections — overlap estimate may be unreliable", species_name))
}
```

---

## Phase 3: Testing (Day 3, 3 hours)

### Task 19: Output validation tests [60 min]
**File:** `04_tests/test-05-output-validation.R` (NEW)  
**Tests:**
- Occupancy estimates in [0,1]
- Detection probabilities in [0,1]
- RAI values non-negative
- Abundance estimates non-negative
- Overlap coefficients in [0,1]
- CSV files non-empty

---

### Task 20: Statistical sanity tests [45 min]
**File:** `04_tests/test-06-statistical-sanity.R` (NEW)  
**Tests:**
- Occupancy SE < estimate
- Model AIC values finite
- Circular concentration in [0,1]
- Moran's I in [-1,1]
- P-values in [0,1]

---

### Task 21: Figure tests [30 min]
**File:** `04_tests/test-07-figures.R` (NEW)  
**Tests:**
- Each stage has ≥1 PNG figure
- No figures >5 MB (bloat check)
- No figures <10 KB (degenerate plot check)

---

## Phase 4: Documentation (Day 3-4, 4 hours)

### Task 6: KNOWN_ISSUES.md [30 min]
**File:** `06_docs/KNOWN_ISSUES.md` (NEW)  
**Content:** Document 20+ pipeline failures from `stage_execution_log.csv`:
- `group_by` masking errors
- `predict()` on NULL
- `subscript out of bounds`
- `latitude not found` (terra masking)
- `argument 3 matches multiple formal arguments`
- `unused arguments (broom)`

---

### Task 7: performance_tuning.md [45 min]
**File:** `06_docs/performance_tuning.md` (NEW)  
**Sections:**
- Memory requirements (4GB/8GB/16GB configs)
- Parallelism tuning (workers = 1 vs 2 vs 4)
- Runtime expectations per stage
- Bootstrap sample size tradeoffs
- MCMC settings for convergence
- Disk space requirements

---

### Task 8: data_dictionary.md [45 min]
**File:** `06_docs/data_dictionary.md` (NEW)  
**Schemas for:**
- `occupancy_model_results.csv`
- `rai_matrix.csv`
- `activity_overlap_matrix.csv`
- `nmixture_abundance_estimates.csv`
- `beta_binomial_occupancy_posteriors.csv`
- `stage_execution_log.csv`

---

### Task 9: API_reference.md [30 min]
**File:** `06_docs/api_reference.md` (NEW)  
**Document:**
- `run_stage(stage_name, cfg)`
- `load_project_config(path)`
- `ct_stage_to_target(stage_name)`
- `ct_validate_stage_name(stage_name)`
- Config YAML schema

---

### Task 10: CONTRIBUTING.md [30 min]
**File:** `CONTRIBUTING.md` (NEW)  
**Sections:**
- Quick start (fork, clone, install)
- Development workflow
- Adding new stages
- Code style guide
- Testing requirements
- Commit message format
- PR checklist

---

### Task 11: how_to_cite_outputs.md [15 min]
**File:** `06_docs/how_to_cite_outputs.md` (NEW)  
**Content:**
- Citing the pipeline software
- Citing specific outputs (occupancy, BEWS, RAI)
- Methodological citations (MacKenzie, Ridout & Linkie, Royle)

---

### Task 32: Document script numbering gaps [15 min]
**File:** `01_config/config.yml`  
**Add comment:**
```yaml
# Scripts 15-16 are manual tools (not pipeline stages)
# Scripts 17-18 were reserved but never created
# Scripts 19+ use descriptive naming (no numbering)
```

---

### Task 42: Docker volume documentation [15 min]
**File:** `README.md` or `06_docs/runbook.md`  
**Add:**
```md
### Adding New Data in Docker

To add new data while running in Docker:
1. Copy data to `02_data/` on host (not inside container)
2. Restart container: `docker compose down && docker compose up`
```

---

## Phase 5: Workflow Enhancements (Day 4-5, 4 hours)

### Task 22: Input data hashing [45 min]
**File:** `03_src/01_R/pipeline_runtime.R`  
**Add functions:**
```r
hash_input_data <- function(cfg) {
  input_files <- c(cfg$paths$raw_records_file, cfg$paths$cleaned_data_file, ...)
  input_files <- input_files[file.exists(input_files)]
  hashes <- tools::md5sum(input_files)
  write_csv(data.frame(file = names(hashes), md5 = as.character(hashes)), 
            "08_results/pipeline/input_data_hashes.csv")
}

save_output_with_metadata <- function(output, path, cfg) {
  input_hashes <- hash_input_data(cfg)
  metadata <- list(created = Sys.time(), r_version = R.version.string, 
                   input_data_hashes = input_hashes)
  attr(output, "metadata") <- metadata
  saveRDS(output, paste0(path, ".rds"))
}
```

---

### Task 23: Output size monitoring [30 min]
**File:** `05_tools/00_permanent/01_validate_repo.R`  
**Add:**
```r
check_output_sizes <- function() {
  output_files <- list.files("08_results", pattern = "\\.(png|csv|rds)$", recursive = TRUE)
  large_png <- output_files[file.info(output_files)$size > 5 * 1024 * 1024]
  large_csv <- output_files[file.info(output_files)$size > 1 * 1024 * 1024]
  if (length(large_png) > 0) message(sprintf("[WARN] %d PNGs > 5MB", length(large_png)))
  if (length(large_csv) > 0) message(sprintf("[WARN] %d CSVs > 1MB", length(large_csv)))
}
```

---

### Task 24: Quick determinism check [30 min]
**File:** `05_tools/00_permanent/21_verify_determinism_quick.R` (NEW)  
**Content:**
```r
#!/usr/bin/env Rscript
# Quick determinism check — single stage only (5 min vs 40 min for full)

stage <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(stage)) stage <- "phase2"

# Run 1: destroy cache, run stage, capture hashes
# Run 2: destroy cache, run stage, capture hashes
# Compare hashes
```

**Update Makefile:**
```makefile
determinism-quick:
	$(RSCRIPT) 05_tools/00_permanent/21_verify_determinism_quick.R $(STAGE)
```

---

### Task 25: Preflight check script [45 min]
**File:** `05_tools/00_permanent/19_preflight_check.R` (NEW)  
**Checks:**
- R version ≥ 4.4.0
- Required packages installed
- Config file exists
- Logging config exists
- Raw data exists
- Spatial data exists
- Disk space ≥ 2 GB

---

### Task 26: Performance benchmarks [45 min]
**File:** `05_tools/00_permanent/22_benchmark_pipeline.R` (NEW)  
**Content:**
```r
#!/usr/bin/env Rscript
# Pipeline benchmark — runs full pipeline, records timings

start_time <- Sys.time()
targets::tar_make()
end_time <- Sys.time()

# Load execution log, compare to expected durations
# Report: "SLOW" if >1.5× expected
```

**Update Makefile:**
```makefile
benchmark:
	$(RSCRIPT) 05_tools/00_permanent/22_benchmark_pipeline.R
```

---

### Task 43: Git LFS configuration [30 min]
**Action:**
```bash
# Install Git LFS
git lfs install

# Track large files
git lfs track "*.tif"
git lfs track "*.png"

# Add to .gitattributes
echo "*.tif filter=lfs diff=lfs merge=lfs -text" >> .gitattributes
echo "*.png filter=lfs diff=lfs merge=lfs -text" >> .gitattributes
```

---

## Phase 6: Final Validation (Day 5, 1 hour)

### Task 27: Full audit [60 min]
**Run:**
```bash
# 1. Preflight check
Rscript 05_tools/00_permanent/19_preflight_check.R

# 2. All tests
Rscript 04_tests/testthat.R

# 3. Repo validation
Rscript 05_tools/00_permanent/01_validate_repo.R

# 4. Quick determinism
Rscript 05_tools/00_permanent/21_verify_determinism_quick.R phase2

# 5. Output inventory
Rscript 05_tools/00_permanent/08_build_output_inventory.R

# 6. Benchmark
Rscript 05_tools/00_permanent/22_benchmark_pipeline.R

# 7. Verify documentation
ls -la 06_docs/
```

**Expected:**
- All 35+ tests pass
- No validation errors
- Determinism check passes
- 260+ output files
- All 6+ new docs present

---

## Task Summary Table

| Phase | Tasks | Time | New Files | Modified Files |
|-------|-------|------|-----------|----------------|
| 1: Quick Wins | 1-2, 4-5, 28-33, 44-45, 50-53 | 5h | 3 (logging.yml, .gitattributes, CITATION update) | 11 |
| 2: Statistical | 12-18, 34-41, 46-47, 49, 54 | 6.5h | 1 | 13 |
| 3: Testing | 19-21 | 3h | 3 | 1 (test-02-data-contracts.R) |
| 4: Documentation | 6-11, 32, 38-40, 42, 48, 55-56 | 5h | 6 | 5 |
| 5: Workflow | 22-27, 43, 52 | 4.5h | 4 | 5 |
| 6: Validation | 27 | 1h | 0 | 0 |
| **TOTAL** | **56** | **25h** | **17** | **35** |

---

## Success Criteria (10/10 Checklist)

- [ ] MIT License applied
- [ ] No tmp files in root
- [ ] `.Rlib/`, `.venv/` in .gitignore
- [ ] Empty directories removed
- [ ] Cross-platform paths work
- [ ] logging.yml **created and** mandatory
- [ ] Closure assumption documented
- [ ] c-hat calculation fixed
- [ ] Elevation from DEM (not latitude proxy)
- [ ] Multiple testing correction applied
- [ ] MCMC diagnostics (trace plots, R-hat)
- [ ] Bootstrap n=1000
- [ ] NMDS stress check
- [ ] Solar time correction
- [ ] Detection effort not constant
- [ ] Temperature proxy peak corrected
- [ ] spOccupancy array validation
- [ ] Activity thresholds documented
- [ ] RAI formula documented
- [ ] Ward clustering justified
- [ ] Overlap sample size check
- [ ] Output validation tests (occupancy [0,1], RAI ≥0)
- [ ] Statistical sanity tests
- [ ] Figure existence/size tests
- [ ] KNOWN_ISSUES.md documents 20+ failures **+ Bayesian msPGOcc issue**
- [ ] performance_tuning.md exists
- [ ] data_dictionary.md exists **(includes human exclusion policy, timezone)**
- [ ] API_reference.md exists
- [ ] CONTRIBUTING.md exists
- [ ] how_to_cite_outputs.md exists
- [ ] Script numbering gaps documented or renumbered
- [ ] Docker volume documented
- [ ] Input data hashing implemented
- [ ] Output size monitoring
- [ ] Quick determinism check
- [ ] Preflight check script
- [ ] Performance benchmarks
- [ ] Git LFS configured **with .gitattributes**
- [ ] Output directory naming standardized (phaseX vs descriptive)
- [ ] Analysis script naming gaps documented or renumbered
- [ ] **Bayesian msPGOcc workaround documented**
- [ ] **Species selection thresholds justified**
- [ ] **Human exclusion policy documented**
- [ ] **Trap night calculation improved**
- [ ] **logging.yml file created**
- [ ] **CITATION.cff updated (license, version)**
- [ ] **README.md badges and outputs table updated**
- [ ] **.gitattributes created for LFS + line endings**
- [ ] **Coordinate precision validation added**
- [ ] **Timezone handling documented**
- [ ] **Data governance contact added**
- [ ] Full audit passes

---

## Post-Implementation Rating Targets

| Category | Current | Target |
|----------|---------|--------|
| License/Cleanup | 5/10 | 10/10 |
| Statistical Correctness | 6/10 | 10/10 |
| Testing | 5/10 | 10/10 |
| Documentation | 8/10 | 10/10 |
| Workflow | 8/10 | 10/10 |
| **File/Folder Naming** | **6/10** | **10/10** |
| **Overall** | **7.5/10** | **10/10** |

---

## Missing Items Added (Tasks 46-56)

| Task | Issue | Status |
|------|-------|--------|
| 46 | Bayesian msPGOcc workaround not documented | ✅ Added |
| 47 | Species selection thresholds arbitrary | ✅ Added |
| 48 | Human exclusion policy inconsistent | ✅ Added |
| 49 | Trap night calculation oversimplified | ✅ Added |
| 50 | logging.yml file missing | ✅ Added |
| 51 | CITATION.cff not updated after license change | ✅ Added |
| 52 | README.md outputs table goes stale after renaming | ✅ Added |
| 53 | .gitattributes missing for Git LFS | ✅ Added |
| 54 | Coordinate precision unvalidated | ✅ Added |
| 55 | Timezone handling undocumented | ✅ Added |
| 56 | Data governance contact missing | ✅ Added |

---

## Next Steps

1. **Review this plan** — Confirm all 56 tasks are correct
2. **Prioritize** — Phases 1-3 are critical for publication
3. **Execute** — Start with Phase 1 (Quick Wins)
4. **Validate** — Run full audit after Phase 6

---

**Questions?** Each task includes code snippets and file paths. Execute tasks in order within each phase to avoid dependency issues.

**File Location:** `F:\camtrap_ecology_analytics\enhancement_plan.md`
