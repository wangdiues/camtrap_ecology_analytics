# Pipeline Overview

## Scope

This repository is a single self-contained camera-trap analysis project for south-central Bhutan. The executable workflow is controlled by `targets`, with stage scripts defined in `01_config/config.yml` and target dependencies defined in `03_src/03_pipelines/_targets.R`.

## Canonical Inputs

- Raw field and metadata inputs: `02_data/04_raw/`
- External spatial covariates and layers: `02_data/01_external/`
- Canonical interim detections: `02_data/02_interim/camera_trap_data_canonical.csv`
- Processed camtrapR products and detection histories: `02_data/03_processed/camtrap_records/`

## Execution Order

1. `build_records`
   Inputs: raw image folders, station metadata workbook
   Outputs: `02_data/03_processed/camtrap_records/`
   Script path: `05_tools/00_permanent/11_camtrapr_stage1.R`
   Manual status: optional upstream preparation step when rebuilding from raw image folders

2. `clean_validate`
   Inputs: raw station records, metadata merge products
   Outputs: `08_results/clean_validate/`, canonical cleaned datasets
   Script path: `03_src/01_R/03_clean_validate.R`

3. `covariates`
   Inputs: canonical detections, spatial layers
   Outputs: station and event-level covariate joins in `02_data/02_interim/covariates/`
   Script path: `03_src/01_R/04_covariates.R`
   Manual status: automatic wrapper exists; Google Earth Engine enrichment remains optional/manual

4. `phase2`
   Inputs: canonical detections
   Outputs: `08_results/exploratory/`
   Script paths:
   `03_src/02_analysis_scripts/01_exploratory_analysis.R`
   `03_src/02_analysis_scripts/02_summary_tables.R`

5. `phase3`
   Inputs: canonical detections, covariates, station summaries
   Outputs: `08_results/occupancy_activity/`
   Script paths:
   `03_src/02_analysis_scripts/03_occupancy_models.R`
   `03_src/02_analysis_scripts/04_activity_temporal_models.R`

6. `phase4`
   Inputs: phase3 outputs
   Outputs: `08_results/community_models/`
   Script paths:
   `03_src/02_analysis_scripts/05_multi_species_occupancy.R`
   `03_src/02_analysis_scripts/06_advanced_community_models.R`

7. `phase5`
   Inputs: phase4 outputs and covariates
   Outputs: `08_results/spatial_analysis/`
   Script paths:
   `03_src/02_analysis_scripts/07_spatial_analysis.R`
   `03_src/02_analysis_scripts/08_integrated_analysis.R`

8. `behaviormap`
   Inputs: canonical detections
   Outputs: `08_results/behaviormap/`
   Script path: `03_src/02_analysis_scripts/09_behaviormap_early_warning.R`

9. `tiger_prey`
   Inputs: canonical detections
   Outputs: `08_results/tiger_prey/`
   Script path: `03_src/02_analysis_scripts/10_tiger_prey_risk_windows.R`

10. `tiger_human`
    Inputs: canonical detections
    Outputs: `08_results/tiger_human/`
    Script path: `03_src/02_analysis_scripts/11_tiger_human_overlap_nocturnality.R`

11. `extensions`
    Inputs: phase5 outputs
    Outputs: `08_results/extended/`
    Script path: `03_src/02_analysis_scripts/12_extended_analytics.R`

12. `bayesian`
    Inputs: phase3 outputs
    Outputs: `08_results/bayesian/`
    Script path: `03_src/02_analysis_scripts/13_bayesian_workbench.R`

13. `operational`
    Inputs: extensions, bayesian, behaviormap, tiger_prey, tiger_human
    Outputs: `08_results/operational/`
    Script path: `03_src/02_analysis_scripts/14_operational_analytics.R`

14. `community_ecology`
    Inputs: canonical detections
    Outputs: `08_results/community_ecology/`
    Script path: `03_src/02_analysis_scripts/19_community_ecology.R`

15. `spatial_disturbance`
    Inputs: canonical detections, spatial layers
    Outputs: `08_results/spatial_disturbance/`
    Script path: `03_src/02_analysis_scripts/20_spatial_disturbance.R`

16. `temporal_behaviour`
    Inputs: canonical detections
    Outputs: `08_results/temporal_behaviour/`
    Script path: `03_src/02_analysis_scripts/21_temporal_behaviour.R`

17. `community_structure`
    Inputs: canonical detections, station covariates
    Outputs: `08_results/community_structure/`
    Script path: `03_src/02_analysis_scripts/22_community_structure.R`

18. `synthesis`
    Inputs: spatial disturbance, temporal behaviour, community structure, community ecology, extensions, bayesian, behaviormap
    Outputs: `08_results/synthesis/`
    Script path: `03_src/02_analysis_scripts/23_synthesis.R`

19. `advanced_models`
    Inputs: synthesis, phase3, community ecology
    Outputs: `08_results/advanced_models/`
    Script path: `03_src/02_analysis_scripts/24_advanced_models.R`

20. `mark_recapture`
    Inputs: canonical detections, individual-ID template
    Outputs: `08_results/mark_recapture/`
    Script path: `03_src/02_analysis_scripts/25_mark_recapture.R`
    Manual status: requires manual individual-ID annotation in `02_data/02_interim/individual_id_annotation_template.csv`

## Standard Reproducible Run

```powershell
make preflight
make pipeline
make inventory
Rscript 05_tools/00_permanent/08_build_output_inventory.R
```

Or run the wrapper:

```powershell
Rscript run_all.R
```

## Manual Steps Still Required

- Raw-image ingestion via `05_tools/00_permanent/11_camtrapr_stage1.R` when rebuilding from image folders
- Optional Google Earth Engine extraction via `03_src/02_analysis_scripts/16_extract_gee_covariates.py`
- Manual individual-ID annotation for `mark_recapture`
- Final manuscript formatting, author metadata, archive DOI insertion, and submission packaging

## Assumptions Used In This Refactor

- The numbered directories remain the canonical pipeline structure because many scripts and reports already depend on them.
- Root-level `data/`, `results/`, `docs/`, and `manuscript/` folders are non-destructive mirrors for collaborator convenience.
- Final result mirrors intentionally copy only figure/table style outputs, not all binary model artifacts.
