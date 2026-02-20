# Model Registry

## Core Stages

- `clean_validate`: data cleaning and validation
- `phase2`: exploratory ecology summaries
- `phase3`: single-species occupancy and temporal models
- `phase4`: community-level analyses
- `phase5`: spatial + integrated prioritization
- `behaviormap`: early-warning indicator synthesis
- `tiger_prey`: tiger-prey risk windows/time-to-return
- `tiger_human`: overlap and nocturnality

## Extensions Stage

Stage id: `extensions`  
Script: `src/analysis_scripts/phase6_extended_analytics.R`  
Output root: `results/extended/`

Generated artifacts:
- `data_integrity_summary.csv`
- `station_summary_extended.csv`
- `human_gradient_models.csv`
- `station_richness_chao1.csv`
- `temporal_turnover_jaccard.csv`
- `station_turnover_summary.csv`
- `dynamic_occupancy_proxy.csv`
- `stacked_multispecies_response.csv`
- `trait_linked_response.csv` or `trait_linked_response_note.txt`
- `conservation_priority_sites.csv`
- `analysis_readiness_matrix.csv`

## Bayesian Stage

Stage id: `bayesian`  
Script: `src/analysis_scripts/phase7_bayesian_workbench.R`  
Output root: `results/bayesian/`

Generated artifacts:
- `beta_binomial_occupancy_posteriors.csv`
- `gamma_poisson_event_rates.csv`
- `prior_sensitivity_occupancy.csv`
- `jags_status.txt`
- `bayesian_capability_matrix.csv`

Supporting docs:
- `docs/bayesian_modeling_ecology_course.md`
- `docs/camera_trap_project_guideline.md`

## Operational Stage

Stage id: `operational`  
Script: `src/analysis_scripts/phase8_operational_analytics.R`  
Output root: `results/operational/`

Generated artifacts:
- `data_quality_gates.csv`
- `species_coverage_classes.csv`
- `species_cooccurrence_jaccard.csv`
- `species_network_metrics.csv` and `species_interaction_network.graphml` (if `igraph` available)
- `uncertainty_inventory.csv` (if upstream outputs exist)
- `monitoring_alert_status.csv`
