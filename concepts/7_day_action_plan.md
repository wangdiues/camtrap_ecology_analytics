# 7-Day Action Plan: Launch Tier 1 Publications

**Goal:** Complete covariate extraction and initiate 3 Tier 1 papers in 7 days  
**Start Date:** 2026-02-19  
**Target Date:** 2026-02-26

---

## 📅 Day-by-Day Breakdown

---

### **Day 1 (Feb 19): Covariate Extraction**

#### Morning (9:00–12:00)

**Task 1.1:** Verify external data layers

```powershell
# Check all 9 external folders exist
dir data\external\

# Expected output:
# dem/
# Land Use Land Cover 2020/
# bio_clim_historical_Bhutan1986_2015/
# road_network_bhutan/
# rivers_streams/
# water_sources/
# NCRP_building_footprints/
# cadastral_2022/
# study_area/
```

**Task 1.2:** Check R package dependencies

```r
# Run in R or RStudio
required_packages <- c("sf", "terra", "dplyr", "readxl", "units")
installed <- required_packages %in% installed.packages()[, "Package"]
data.frame(
  Package = required_packages,
  Installed = installed
)

# Install missing packages
install.packages(required_packages[!installed])
```

#### Afternoon (13:00–17:00)

**Task 1.3:** Run covariate extraction

```powershell
Rscript tools/extract_covariates.R
```

**Expected output:**
```
Loading station metadata...
Loaded 149 stations

Processing DEM...
  - Elevation: min = 250 m, max = 2450 m
  - Slope: min = 0°, max = 65°

Processing Land Use Land Cover...
  - Land cover classes: 8

Processing Bioclim variables...
  - Extracted 19 bioclim variables

Processing vector layers...
  - Distance to road: min = 0.05 km, max = 12.3 km
  - Distance to water: min = 15 m, max = 4500 m
  - Distance to building: min = 50 m, max = 8200 m

Saving covariate table...

✅ Covariate extraction complete!
Output: data/interim/station_covariates.csv
Stations: 149
Covariates: 32
```

**Task 1.4:** Verify output

```r
cov <- read.csv("data/interim/station_covariates.csv")
str(cov)
summary(cov)

# Check for NAs
colSums(is.na(cov))

# Expected: < 5% NA for most covariates
```

#### Deliverables

- [ ] `data/interim/station_covariates.csv` created
- [ ] 149 stations × 32 covariates
- [ ] < 5% missing values
- [ ] Screenshot of summary statistics

---

### **Day 2 (Feb 20): Update Configuration + Test Pipeline**

#### Morning (9:00–12:00)

**Task 2.1:** Update `config/config.yml`

```yaml
# ADD these lines to paths section:
paths:
  data_dir: data
  raw_dir: data/raw
  interim_dir: data/interim
  processed_dir: data/processed
  results_dir: results
  scripts_dir: src/analysis_scripts
  raw_records_file: data/raw/station_metadata/combined_station_records.csv
  cleaned_data_file: data/raw/station_metadata/camera_trap_data_cleaned.csv
  station_metadata_file: data/raw/station_metadata/station_metadata_refined.xlsx  # UPDATED
  covariates_file: data/interim/station_covariates.csv  # NEW
```

**Task 2.2:** Expand species name mapping

Edit `src/R/analysis/clean_validate.R`:

```r
ct_standardize_species <- function(data_raw) {
  species_mapping <- c(
    # Existing mappings...
    
    # ADD these (80+ variants):
    
    # Common Leopard variants
    "Common Leoprd" = "Common Leopard",
    "Commom Leopard" = "Common Leopard",
    "Common-Leopard" = "Common Leopard",
    "common leopard" = "Common Leopard",
    "COMMON LEOPARD" = "Common Leopard",
    
    # Gaur variants
    "Guar" = "Gaur",
    "gaur" = "Gaur",
    "GAUR" = "Gaur",
    "Bos gaurus" = "Gaur",
    
    # Himalayan Serow variants
    "Himalyan Serow" = "Himalayan Serow",
    "Himlayan serow" = "Himalayan Serow",
    "Serow" = "Himalayan Serow",
    "serow" = "Himalayan Serow",
    "Capricornis thar" = "Himalayan Serow",
    
    # Wild Pig variants
    "Wild Boar" = "Wild Pig",
    "Wild boar" = "Wild Pig",
    "wild pig" = "Wild Pig",
    "WILD PIG" = "Wild Pig",
    "Sus scrofa" = "Wild Pig",
    
    # ... continue for all 80+ variants
  )
  
  # Rest of function...
}
```

#### Afternoon (13:00–17:00)

**Task 2.3:** Test pipeline (single stage)

```powershell
# Test Phase 2 (Exploratory Analysis)
Rscript run_stage.R phase2

# Check outputs
dir results\phase2\
```

**Expected outputs:**
- `results/phase2/species_summary.csv`
- `results/phase2/station_summary.csv`
- `results/phase2/temporal_patterns.png`
- `results/phase2/activity_histograms.png`

**Task 2.4:** Verify species name cleanup

```r
# Check species name changes
changes <- read.csv("results/clean_validate/species_name_changes.csv")
print(changes)

# Expected: 50+ name variants consolidated
```

#### Deliverables

- [ ] `config/config.yml` updated
- [ ] Species mapping expanded to 80+ variants
- [ ] Phase 2 runs without errors
- [ ] Species name changes documented

---

### **Day 3 (Feb 21): Run Phase 3 (Occupancy Models)**

#### Morning (9:00–12:00)

**Task 3.1:** Run Phase 3 stage

```powershell
Rscript run_stage.R phase3
```

**Expected runtime:** 30–60 minutes (depending on species count)

**Expected outputs:**
- `results/phase3/occupancy_estimates.csv`
- `results/phase3/model_selection.csv`
- `results/phase3/detection_probabilities.csv`
- `results/phase3/activity_curves/` (multiple PNG files)

#### Afternoon (13:00–17:00)

**Task 3.2:** Verify occupancy outputs

```r
# Load occupancy estimates
occ <- read.csv("results/phase3/occupancy_estimates.csv")
print(occ)

# Check model selection
models <- read.csv("results/phase3/model_selection.csv")
print(models)

# Verify top 5 species
# Expected: Barking Deer, Sambar Deer, Gaur, Elephant, Wild Pig
```

**Task 3.3:** Extract tiger-specific results

```r
# Tiger occupancy (Bayesian)
tiger_bayes <- read.csv("results/bayesian/beta_binomial_occupancy_posteriors.csv")
tiger_row <- tiger_bayes[tiger_bayes$Species == "Tiger", ]
print(tiger_row)

# Expected:
# post_mean ≈ 0.28
# ci_2_5 ≈ 0.19
# ci_97_5 ≈ 0.38
```

#### Deliverables

- [ ] Phase 3 completes without errors
- [ ] Occupancy estimates for 5 species
- [ ] Tiger Bayesian occupancy extracted
- [ ] Model selection table saved

---

### **Day 4 (Feb 22): Run Behavior + Tiger Stages**

#### Morning (9:00–12:00)

**Task 4.1:** Run BehaviorMap stage

```powershell
Rscript run_stage.R behaviormap
```

**Expected outputs:**
- `results/behaviormap/BEWS_composite.csv`
- `results/behaviormap/alert_status.csv`
- `results/behaviormap/activity_entropy.csv`

**Task 4.2:** Run Tiger-Prey stage

```powershell
Rscript run_stage.R tiger_prey
```

**Expected outputs:**
- `results/tiger_prey/risk_windows.csv`
- `results/tiger_prey/time_to_return.csv`
- `results/tiger_prey/vulnerability_index.csv`

#### Afternoon (13:00–17:00)

**Task 4.3:** Run Tiger-Human stage

```powershell
Rscript run_stage.R tiger_human
```

**Expected outputs:**
- `results/tiger_human/overlap_coefficient.csv`
- `results/tiger_human/nocturnality_index.csv`
- `results/tiger_human/human_use_intensity.csv`

**Task 4.4:** Consolidate Paper B data

```r
# Paper B: Risk Partitioning
risk <- read.csv("results/tiger_prey/risk_windows.csv")
ttr <- read.csv("results/tiger_prey/time_to_return.csv")
vuln <- read.csv("results/tiger_prey/vulnerability_index.csv")
overlap <- read.csv("results/tiger_human/overlap_coefficient.csv")
noct <- read.csv("results/tiger_human/nocturnality_index.csv")

# Create master dataset
paper_b_data <- list(
  risk_windows = risk,
  time_to_return = ttr,
  vulnerability = vuln,
  overlap = overlap,
  nocturnality = noct
)

saveRDS(paper_b_data, "reports/paper_b_data.rds")
```

#### Deliverables

- [ ] BehaviorMap stage complete
- [ ] Tiger-Prey stage complete
- [ ] Tiger-Human stage complete
- [ ] Paper B master dataset saved

---

### **Day 5 (Feb 23): Run Phase 4 (JSDM) + Phase 6**

#### Morning (9:00–12:00)

**Task 5.1:** Run Phase 4 JSDM stage

```powershell
Rscript run_stage.R phase4
```

**Expected runtime:** 2–4 hours (JSDM is computationally intensive)

**Expected outputs:**
- `results/phase4/jsdm_correlations.csv`
- `results/phase4/variance_partitioning.csv`
- `results/phase4/abundance_estimates.csv`

#### Afternoon (13:00–17:00)

**Task 5.2:** Run Phase 6 Extended Analytics

```powershell
Rscript run_stage.R extensions
```

**Expected outputs:**
- `results/extended/conservation_priority_sites.csv`
- `results/extended/station_turnover_summary.csv`
- `results/extended/analysis_readiness_matrix.csv`

**Task 5.3:** Consolidate Paper C data

```r
# Paper C: Community Filtering
jsdm <- read.csv("results/phase4/jsdm_correlations.csv")
varpart <- read.csv("results/phase4/variance_partitioning.csv")
priority <- read.csv("results/extended/conservation_priority_sites.csv")

paper_c_data <- list(
  jsdm_correlations = jsdm,
  variance_partitioning = varpart,
  priority_sites = priority
)

saveRDS(paper_c_data, "reports/paper_c_data.rds")
```

#### Deliverables

- [ ] Phase 4 JSDM complete
- [ ] Phase 6 Extended Analytics complete
- [ ] Paper C master dataset saved

---

### **Day 6 (Feb 24): Generate Figures + Tables**

#### Morning (9:00–12:00)

**Task 6.1:** Create Paper A figures

```r
# Paper A: Occupancy + Human Pressure
library(ggplot2)
library(viridis)

# Figure 1: Study area map
# (Use existing map from data/external/study_area/)

# Figure 2: Occupancy probability surface
occ <- read.csv("results/phase3/occupancy_estimates.csv")
ggplot(occ, aes(x = longitude, y = latitude, fill = occupancy)) +
  geom_raster() +
  scale_fill_viridis() +
  theme_minimal()
ggsave("reports/paper_a_fig2_occupancy_surface.png", width = 8, height = 6)

# Figure 3: Covariate effect plots
# (Plot ψ vs. HUI, elevation, forest)

# Figure 4: Spatial residual correlogram
# (Moran's I by distance class)
```

**Task 6.2:** Create Paper A tables

```r
# Table 1: Survey effort summary
effort_table <- data.frame(
  Metric = c("Total stations", "Trap-nights", "Total detections", 
             "Tiger detections", "Survey duration"),
  Value = c(149, 10430, 18350, 183, "350 days")
)
write.csv(effort_table, "reports/paper_a_table1.csv", row.names = FALSE)

# Table 2: Model selection table
models <- read.csv("results/phase3/model_selection.csv")
write.csv(models, "reports/paper_a_table2.csv", row.names = FALSE)

# Table 3: Occupancy estimates
occ_est <- read.csv("results/phase3/occupancy_estimates.csv")
write.csv(occ_est, "reports/paper_a_table3.csv", row.names = FALSE)
```

#### Afternoon (13:00–17:00)

**Task 6.3:** Create Paper B figures

```r
# Paper B: Risk Partitioning

# Figure 1: Activity density curves
# (Use overlap package plotting functions)

# Figure 2: Overlap coefficient forest plot
overlap <- read.csv("results/tiger_human/overlap_coefficient.csv")
ggplot(overlap, aes(x = species_pair, y = delta_1)) +
  geom_point() +
  geom_errorbar(aes(ymin = ci_lower, ymax = ci_upper)) +
  theme_minimal()
ggsave("reports/paper_b_fig2_overlap.png", width = 8, height = 6)

# Figure 3: Kaplan-Meier survival curves
# (Use survival package plotting)

# Figure 4: Risk ratio by time window
# (Bar plot with error bars)

# Figure 5: Spatial risk map
# (Raster prediction of risk)
```

**Task 6.4:** Create Paper B tables

```r
# Table 1: Detection summary
# Table 2: Overlap coefficients
# Table 3: Time-to-return (RT50)
# Table 4: Nocturnality index
```

#### Deliverables

- [ ] Paper A: 4 figures + 4 tables
- [ ] Paper B: 5 figures + 4 tables
- [ ] All files saved to `reports/paper_a_figs/`, `reports/paper_b_figs/`

---

### **Day 7 (Feb 25): Write First Drafts**

#### Morning (9:00–12:00)

**Task 7.1:** Write Paper A Methods + Results

**File:** `manuscripts/paper_a_draft.md`

**Methods Section (1,500 words):**
- Study area description
- Camera-trap survey design
- Hierarchical occupancy models
- Covariate extraction
- Model selection approach
- Spatial diagnostics

**Results Section (1,500 words):**
- Survey effort summary
- Model selection results
- Occupancy estimates (ψ, p)
- Covariate effects
- Spatial autocorrelation diagnostics

#### Afternoon (13:00–17:00)

**Task 7.2:** Write Paper B Methods + Results

**File:** `manuscripts/paper_b_draft.md`

**Methods Section (1,600 words):**
- Activity pattern analysis
- Overlap coefficient estimation
- Survival analysis (time-to-return)
- Risk window calculation
- Nocturnality index

**Results Section (1,800 words):**
- Activity curves
- Overlap coefficients
- Time-to-return estimates
- Risk ratios by window
- Nocturnality shift

#### Evening (19:00–21:00)

**Task 7.3:** Create writing tracker

```markdown
# Writing Progress Tracker

## Paper A (Occupancy + Human Pressure)
- [ ] Abstract (250 words)
- [ ] Introduction (1,200 words) — Due: Day 8
- [x] Methods (1,500 words) — Complete: Day 7
- [x] Results (1,500 words) — Complete: Day 7
- [ ] Discussion (2,000 words) — Due: Day 9
- [ ] References — Due: Day 10

## Paper B (Risk Partitioning)
- [ ] Abstract (250 words)
- [ ] Introduction (1,400 words) — Due: Day 8
- [x] Methods (1,600 words) — Complete: Day 7
- [x] Results (1,800 words) — Complete: Day 7
- [ ] Discussion (2,200 words) — Due: Day 9
- [ ] References — Due: Day 10
```

#### Deliverables

- [ ] Paper A: Methods + Results draft (3,000 words)
- [ ] Paper B: Methods + Results draft (3,400 words)
- [ ] Writing tracker created
- [ ] Day 8–10 schedule planned

---

## 📊 Success Metrics

| Day | Deliverable | Success Criteria |
|-----|-------------|------------------|
| 1 | Covariate extraction | 149 stations × 32 covariates, < 5% NA |
| 2 | Config + species mapping | Phase 2 runs without errors |
| 3 | Phase 3 occupancy | 5 species occupancy estimates |
| 4 | Behavior + Tiger stages | BEWS, risk windows, overlap coefficients |
| 5 | Phase 4 JSDM + Phase 6 | Correlation matrix, variance partitioning |
| 6 | Figures + tables | 9 figures + 8 tables for Papers A + B |
| 7 | First drafts | 6,400 words (Methods + Results) |

---

## 🚨 Contingency Plans

### If Covariate Extraction Fails

**Plan B:** Use proxy covariates

```r
# In analysis scripts, replace:
covariates <- read.csv("data/interim/station_covariates.csv")

# With:
covariates <- data.frame(
  station = unique(data$station),
  elevation = latitude * 100,  # Proxy
  forest_binary = 1,  # Assume all forest
  dist_road_km = 1  # Placeholder
)

# Acknowledge limitation in Discussion
```

### If JSDM MCMC Doesn't Converge

**Plan B:** Simplify to MSOM

```r
# Instead of Hmsc (full JSDM), use spOccupancy MSOM
library(spOccupancy)

msom_model <- spMsOcc(
  Y = det_matrix,
  X = covariates,
  coords = station_coords
)
```

### If Tiger Occupancy Too Uncertain

**Plan B:** Bayesian framing

```r
# Emphasize Bayesian occupancy with informative priors
# Beta(2, 5) prior based on Dorji et al. (2020)
# Report posterior with wide credible intervals
# Frame as "preliminary baseline" for monitoring
```

---

## 📞 Support Checklist

Before starting each day, verify:

- [ ] R and RStudio are working
- [ ] All required packages are installed
- [ ] External data folders are accessible
- [ ] Sufficient disk space (> 5 GB free)
- [ ] Backup system is active (cloud sync, external drive)

---

**Start Date:** 2026-02-19  
**Target Date:** 2026-02-26  
**Review Meeting:** Day 8 (Feb 27) — Assess progress, plan Days 8–14

**Good luck! 🎯**
