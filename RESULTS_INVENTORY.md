# Results Inventory

This inventory summarizes final figure/table outputs in 08_results/, their mirrored copies in results/, and current manuscript outputs in manuscript/. For the earlier generated file-by-file inventory with size and modified date, see 07_reports/output_inventory.md.

## Stage Output Summary

| Output group | Canonical location | Mirror location | Figures | Tables | Source script(s) |
|---|---|---|---:|---:|---|
| advanced_models | 08_results/advanced_models/ | results/figures/advanced_models/ and/or results/tables/advanced_models/ | 7 | 8 | 03_src/02_analysis_scripts/24_advanced_models.R |
| audit_primary | 08_results/audit_primary/ | results/figures/audit_primary/ and/or results/tables/audit_primary/ | 0 | 4 | 05_tools/image_records_builder.py and audit tooling |
| bayesian | 08_results/bayesian/ | results/figures/bayesian/ and/or results/tables/bayesian/ | 0 | 5 | 03_src/02_analysis_scripts/13_bayesian_workbench.R |
| behaviormap | 08_results/behaviormap/ | results/figures/behaviormap/ and/or results/tables/behaviormap/ | 4 |  | 03_src/02_analysis_scripts/09_behaviormap_early_warning.R |
| clean_validate | 08_results/clean_validate/ | results/figures/clean_validate/ and/or results/tables/clean_validate/ | 0 | 4 | 03_src/01_R/03_clean_validate.R |
| community_ecology | 08_results/community_ecology/ | results/figures/community_ecology/ and/or results/tables/community_ecology/ | 12 | 5 | 03_src/02_analysis_scripts/19_community_ecology.R |
| community_models | 08_results/community_models/ | results/figures/community_models/ and/or results/tables/community_models/ | 6 | 9 | 03_src/02_analysis_scripts/05_multi_species_occupancy.R; 03_src/02_analysis_scripts/06_advanced_community_models.R |
| community_structure | 08_results/community_structure/ | results/figures/community_structure/ and/or results/tables/community_structure/ | 5 | 6 | 03_src/02_analysis_scripts/22_community_structure.R |
| eda | 08_results/eda/ | results/figures/eda/ and/or results/tables/eda/ | 0 | 13 | 05_tools/00_permanent/09_build_canonical_detections.R; 05_tools/00_permanent/13_occupancy_readiness.R |
| exploratory | 08_results/exploratory/ | results/figures/exploratory/ and/or results/tables/exploratory/ | 13 | 4 | 03_src/02_analysis_scripts/01_exploratory_analysis.R; 03_src/02_analysis_scripts/02_summary_tables.R |
| extended | 08_results/extended/ | results/figures/extended/ and/or results/tables/extended/ | 0 | 11 | 03_src/02_analysis_scripts/12_extended_analytics.R |
| mark_recapture | 08_results/mark_recapture/ | results/figures/mark_recapture/ and/or results/tables/mark_recapture/ | 7 | 5 | 03_src/02_analysis_scripts/25_mark_recapture.R |
| occupancy_activity | 08_results/occupancy_activity/ | results/figures/occupancy_activity/ and/or results/tables/occupancy_activity/ | 73 | 14 | 03_src/02_analysis_scripts/03_occupancy_models.R; 03_src/02_analysis_scripts/04_activity_temporal_models.R |
| operational | 08_results/operational/ | results/figures/operational/ and/or results/tables/operational/ | 0 | 6 | 03_src/02_analysis_scripts/14_operational_analytics.R |
| phase3 | 08_results/phase3/ | results/figures/phase3/ and/or results/tables/phase3/ | 0 | 0 | legacy phase3 artifacts; inspect stage provenance before reuse |
| pipeline | 08_results/pipeline/ | results/figures/pipeline/ and/or results/tables/pipeline/ | 0 |  | 03_src/03_pipelines/_targets.R and 03_src/01_R/pipeline_runtime.R |
| spatial_analysis | 08_results/spatial_analysis/ | results/figures/spatial_analysis/ and/or results/tables/spatial_analysis/ | 11 | 10 | 03_src/02_analysis_scripts/07_spatial_analysis.R; 03_src/02_analysis_scripts/08_integrated_analysis.R |
| spatial_disturbance | 08_results/spatial_disturbance/ | results/figures/spatial_disturbance/ and/or results/tables/spatial_disturbance/ | 7 | 4 | 03_src/02_analysis_scripts/20_spatial_disturbance.R |
| synthesis | 08_results/synthesis/ | results/figures/synthesis/ and/or results/tables/synthesis/ | 7 | 8 | 03_src/02_analysis_scripts/23_synthesis.R |
| temporal_behaviour | 08_results/temporal_behaviour/ | results/figures/temporal_behaviour/ and/or results/tables/temporal_behaviour/ | 4 | 3 | 03_src/02_analysis_scripts/21_temporal_behaviour.R |
| tiger_human | 08_results/tiger_human/ | results/figures/tiger_human/ and/or results/tables/tiger_human/ | 2 | 3 | 03_src/02_analysis_scripts/11_tiger_human_overlap_nocturnality.R |
| tiger_prey | 08_results/tiger_prey/ | results/figures/tiger_prey/ and/or results/tables/tiger_prey/ |  | 6 | 03_src/02_analysis_scripts/10_tiger_prey_risk_windows.R |

## File-Level Output Listing

### advanced_models

Source script(s): 03_src/02_analysis_scripts/24_advanced_models.R

- advanced_models\detection_corrected_richness.csv
- advanced_models\detection_corrected_richness.png
- advanced_models\moran_autocorrelation.png
- advanced_models\moran_spatial_autocorrelation.csv
- advanced_models\nmixture_abundance_estimates.csv
- advanced_models\nmixture_abundance_map.png
- advanced_models\nmixture_abundance_per_station.png
- advanced_models\station_optimisation_curve.png
- advanced_models\station_optimisation_order.csv
- advanced_models\temporal_cooccurrence_network.png
- advanced_models\temporal_network_centrality.csv
- advanced_models\temporal_network_edges.csv
- advanced_models\two_species_occ_aic_table.csv
- advanced_models\two_species_occ_tiger_coefs.csv
- advanced_models\two_species_occ_tiger_effect.png

### audit_primary

Source script(s): 05_tools/image_records_builder.py and audit tooling

- audit_primary\audit_diel_summary.csv
- audit_primary\audit_monthly_summary.csv
- audit_primary\audit_species_summary.csv
- audit_primary\audit_station_summary.csv

### bayesian

Source script(s): 03_src/02_analysis_scripts/13_bayesian_workbench.R

- bayesian\bayesian_capability_matrix.csv
- bayesian\beta_binomial_occupancy_posteriors.csv
- bayesian\gamma_poisson_event_rates.csv
- bayesian\jags_status.txt
- bayesian\prior_sensitivity_occupancy.csv

### behaviormap

Source script(s): 03_src/02_analysis_scripts/09_behaviormap_early_warning.R

- behaviormap\behaviormap_bews_map.png
- behaviormap\behaviormap_bews_map_with_aoi.png
- behaviormap\behaviormap_bews_scores.png
- behaviormap\behaviormap_bews_scores_with_aoi.png
- behaviormap\behaviormap_station_metrics.csv

### clean_validate

Source script(s): 03_src/01_R/03_clean_validate.R

- clean_validate\data_cleaning_summary.csv
- clean_validate\data_validation_results.csv
- clean_validate\drop_log.csv
- clean_validate\species_name_changes.csv

### community_ecology

Source script(s): 03_src/02_analysis_scripts/19_community_ecology.R

- community_ecology\08_results.lnk
- community_ecology\activity_overlap_heatmap.png
- community_ecology\activity_overlap_matrix.csv
- community_ecology\climate_gradient_community.png
- community_ecology\lulc_guild_rai_barplot.png
- community_ecology\lulc_guild_rai_table.csv
- community_ecology\mesopredator_activity_overlap_comparison.png
- community_ecology\mesopredator_tiger_dhole_scatter.png
- community_ecology\mesopredator_tiger_leopard_scatter.png
- community_ecology\phenological_heatmap.png
- community_ecology\rai_heatmap.png
- community_ecology\rai_heatmap_top20.png
- community_ecology\rai_heatmap_top20_panel_A.png
- community_ecology\rai_heatmap_top20_panel_B.png
- community_ecology\rai_matrix.csv
- community_ecology\species_accumulation.csv
- community_ecology\species_accumulation_curve.png
- community_ecology\station_climate_diversity.csv

### community_models

Source script(s): 03_src/02_analysis_scripts/05_multi_species_occupancy.R; 03_src/02_analysis_scripts/06_advanced_community_models.R

- community_models\figures\community_detection_occupancy.png
- community_models\figures\dynamic_occupancy_patterns.png
- community_models\figures\naive_occupancy_comparison.png
- community_models\figures\species_community_dendrogram.png
- community_models\figures\species_cooccurrence_heatmap.png
- community_models\figures\species_trait_space_pca.png
- community_models\models\boral_community_model.rds
- community_models\tables\abundance_data_summary.csv
- community_models\tables\advanced_models_comparison.csv
- community_models\tables\comprehensive_species_traits.csv
- community_models\tables\dynamic_occupancy_summary.csv
- community_models\tables\jaccard_similarity_matrix.csv
- community_models\tables\multispecies_detection_summary.csv
- community_models\tables\observed_cooccurrence_matrix.csv
- community_models\tables\selected_community_species.csv
- community_models\tables\species_traits_community_model.csv

### community_structure

Source script(s): 03_src/02_analysis_scripts/22_community_structure.R

- community_structure\indicator_species_table.csv
- community_structure\nmds_envfit_results.csv
- community_structure\nmds_scores.csv
- community_structure\nmds_station_ordination.png
- community_structure\nmds_stress.csv
- community_structure\prey_adequacy_tiger_scatter.png
- community_structure\prey_tiger_station_table.csv
- community_structure\species_cooccurrence_network.png
- community_structure\species_cooccurrence_pairs.csv
- community_structure\station_clusters_map.png
- community_structure\tiger_spatial_use_kde.png

### eda

Source script(s): 05_tools/00_permanent/09_build_canonical_detections.R; 05_tools/00_permanent/13_occupancy_readiness.R

- eda\01_species_detection_summary.csv
- eda\02_station_productivity.csv
- eda\03_hourly_activity_by_group.csv
- eda\04_key_species_hourly_activity.csv
- eda\05_key_species_diel_activity.csv
- eda\06_tiger_station_summary.csv
- eda\07_predator_prey_station_overlap.csv
- eda\08_richness_by_management_unit.csv
- eda\09_key_species_seasonal_patterns.csv
- eda\10_human_carnivore_station_freq.csv
- eda\11_occupancy_readiness.csv
- eda\12_model_ready_species.csv
- eda\13_canonical_occupancy_summary.csv

### exploratory

Source script(s): 03_src/02_analysis_scripts/01_exploratory_analysis.R; 03_src/02_analysis_scripts/02_summary_tables.R

- exploratory\figures\cooccurrence_patterns.png
- exploratory\figures\daily_activity_patterns.png
- exploratory\figures\detection_rates_by_station.png
- exploratory\figures\inter_detection_distributions.png
- exploratory\figures\richness_vs_effort.png
- exploratory\figures\seasonal_activity_patterns.png
- exploratory\figures\spatial_distribution_stations.png
- exploratory\figures\spatial_distribution_stations_with_aoi.png
- exploratory\figures\species_abundance_distribution.png
- exploratory\figures\species_accumulation_curves.png
- exploratory\figures\species_spatial_distributions.png
- exploratory\figures\species_spatial_distributions_with_aoi.png
- exploratory\figures\temporal_overlap_matrix.png
- exploratory\tables\spatial_patterns_summary.csv
- exploratory\tables\species_modeling_recommendations.csv
- exploratory\tables\species_summary_table.csv
- exploratory\tables\top_20_stations_summary.csv

### extended

Source script(s): 03_src/02_analysis_scripts/12_extended_analytics.R

- extended\analysis_readiness_matrix.csv
- extended\conservation_priority_sites.csv
- extended\data_integrity_summary.csv
- extended\dynamic_occupancy_proxy.csv
- extended\human_gradient_models.csv
- extended\stacked_multispecies_response.csv
- extended\station_richness_chao1.csv
- extended\station_summary_extended.csv
- extended\station_turnover_summary.csv
- extended\temporal_turnover_jaccard.csv
- extended\trait_linked_response_note.txt

### mark_recapture

Source script(s): 03_src/02_analysis_scripts/25_mark_recapture.R

- mark_recapture\auto_id\auto_id_annotation.csv
- mark_recapture\auto_id\features_common_leopard.npy
- mark_recapture\auto_id\features_elephant.npy
- mark_recapture\auto_id\features_tiger.npy
- mark_recapture\auto_id\review_report_common_leopard.html
- mark_recapture\auto_id\review_report_elephant.html
- mark_recapture\auto_id\review_report_tiger.html
- mark_recapture\auto_id\similarity_matrix_tiger.npy
- mark_recapture\individual_detection_summary.csv
- mark_recapture\individual_recapture_frequency.png
- mark_recapture\secr_density_comparison.png
- mark_recapture\secr_density_estimates.csv
- mark_recapture\secr_detection_function.png
- mark_recapture\secr_sigma_comparison.png
- mark_recapture\secr_sigma_homerange.csv
- mark_recapture\spatial_detections_common_leopard.png
- mark_recapture\spatial_detections_elephant.png
- mark_recapture\spatial_detections_tiger.png
- mark_recapture\species_summary.csv

### occupancy_activity

Source script(s): 03_src/02_analysis_scripts/03_occupancy_models.R; 03_src/02_analysis_scripts/04_activity_temporal_models.R

- occupancy_activity\figures\activity_density_curves.png
- occupancy_activity\figures\activity_ridgeline_comparison.png
- occupancy_activity\figures\circular_activity_Asian_Elephant.png
- occupancy_activity\figures\circular_activity_Barking_Deer.png
- occupancy_activity\figures\circular_activity_bird.png
- occupancy_activity\figures\circular_activity_bird_sp.png
- occupancy_activity\figures\circular_activity_cattle.png
- occupancy_activity\figures\circular_activity_Domestic_Livestock.png
- occupancy_activity\figures\circular_activity_elephant.png
- occupancy_activity\figures\circular_activity_Gaur.png
- occupancy_activity\figures\circular_activity_Human.png
- occupancy_activity\figures\circular_activity_Sambar.png
- occupancy_activity\figures\circular_activity_sambar_deer.png
- occupancy_activity\figures\circular_activity_Wild_Boar.png
- occupancy_activity\figures\model_selection_Asian_Elephant.png
- occupancy_activity\figures\model_selection_Barking_Deer.png
- occupancy_activity\figures\model_selection_Elephant.png
- occupancy_activity\figures\model_selection_Gaur.png
- occupancy_activity\figures\model_selection_Human.png
- occupancy_activity\figures\model_selection_Sambar.png
- occupancy_activity\figures\model_selection_Sambar_Deer.png
- occupancy_activity\figures\occupancy_vs_detection.png
- occupancy_activity\figures\prediction_Asian_Elephant_det_std.png
- occupancy_activity\figures\prediction_Asian_Elephant_elev_std.png
- occupancy_activity\figures\prediction_Asian_Elephant_lat_std.png
- occupancy_activity\figures\prediction_Asian_Elephant_lon_std.png
- occupancy_activity\figures\prediction_Asian_Elephant_rich_std.png
- occupancy_activity\figures\prediction_Barking_Deer_bio1_std.png
- occupancy_activity\figures\prediction_Barking_Deer_bio12_std.png
- occupancy_activity\figures\prediction_Barking_Deer_bio15_std.png
- occupancy_activity\figures\prediction_Barking_Deer_det_std.png
- occupancy_activity\figures\prediction_Barking_Deer_elev_std.png
- occupancy_activity\figures\prediction_Barking_Deer_lat_std.png
- occupancy_activity\figures\prediction_Barking_Deer_lon_std.png
- occupancy_activity\figures\prediction_Barking_Deer_rich_std.png
- occupancy_activity\figures\prediction_Elephant_bio1_std.png
- occupancy_activity\figures\prediction_Elephant_bio12_std.png
- occupancy_activity\figures\prediction_Elephant_bio15_std.png
- occupancy_activity\figures\prediction_Elephant_det_std.png
- occupancy_activity\figures\prediction_Elephant_elev_std.png
- occupancy_activity\figures\prediction_Elephant_lat_std.png
- occupancy_activity\figures\prediction_Elephant_lon_std.png
- occupancy_activity\figures\prediction_Elephant_rich_std.png
- occupancy_activity\figures\prediction_Gaur_bio1_std.png
- occupancy_activity\figures\prediction_Gaur_bio12_std.png
- occupancy_activity\figures\prediction_Gaur_bio15_std.png
- occupancy_activity\figures\prediction_Gaur_det_std.png
- occupancy_activity\figures\prediction_Gaur_elev_std.png
- occupancy_activity\figures\prediction_Gaur_lat_std.png
- occupancy_activity\figures\prediction_Gaur_lon_std.png
- occupancy_activity\figures\prediction_Gaur_rich_std.png
- occupancy_activity\figures\prediction_Human_bio1_std.png
- occupancy_activity\figures\prediction_Human_bio12_std.png
- occupancy_activity\figures\prediction_Human_bio15_std.png
- occupancy_activity\figures\prediction_Human_det_std.png
- occupancy_activity\figures\prediction_Human_elev_std.png
- occupancy_activity\figures\prediction_Human_lat_std.png
- occupancy_activity\figures\prediction_Human_lon_std.png
- occupancy_activity\figures\prediction_Human_rich_std.png
- occupancy_activity\figures\prediction_Sambar_Deer_bio1_std.png
- occupancy_activity\figures\prediction_Sambar_Deer_bio12_std.png
- occupancy_activity\figures\prediction_Sambar_Deer_bio15_std.png
- occupancy_activity\figures\prediction_Sambar_Deer_det_std.png
- occupancy_activity\figures\prediction_Sambar_Deer_elev_std.png
- occupancy_activity\figures\prediction_Sambar_Deer_lat_std.png
- occupancy_activity\figures\prediction_Sambar_Deer_lon_std.png
- occupancy_activity\figures\prediction_Sambar_Deer_rich_std.png
- occupancy_activity\figures\prediction_Sambar_det_std.png
- occupancy_activity\figures\prediction_Sambar_elev_std.png
- occupancy_activity\figures\prediction_Sambar_lat_std.png
- occupancy_activity\figures\prediction_Sambar_lon_std.png
- occupancy_activity\figures\prediction_Sambar_rich_std.png
- occupancy_activity\figures\temporal_overlap_heatmap.png
- occupancy_activity\tables\activity_pattern_summary.csv
- occupancy_activity\tables\circular_activity_statistics.csv
- occupancy_activity\tables\goodness_of_fit_results.csv
- occupancy_activity\tables\model_selection_Asian_Elephant.csv
- occupancy_activity\tables\model_selection_Barking_Deer.csv
- occupancy_activity\tables\model_selection_Elephant.csv
- occupancy_activity\tables\model_selection_Gaur.csv
- occupancy_activity\tables\model_selection_Human.csv
- occupancy_activity\tables\model_selection_Sambar.csv
- occupancy_activity\tables\model_selection_Sambar_Deer.csv
- occupancy_activity\tables\occupancy_model_results.csv
- occupancy_activity\tables\seasonal_model_summary.csv
- occupancy_activity\tables\species_activity_classification.csv
- occupancy_activity\tables\temporal_overlap_matrix.csv

### operational

Source script(s): 03_src/02_analysis_scripts/14_operational_analytics.R

- operational\data_quality_gates.csv
- operational\monitoring_alert_status.csv
- operational\species_cooccurrence_jaccard.csv
- operational\species_coverage_classes.csv
- operational\species_interaction_network.graphml
- operational\species_network_metrics.csv
- operational\uncertainty_inventory.csv

### phase3

Source script(s): legacy phase3 artifacts; inspect stage provenance before reuse

- phase3\legacy_artifacts\06_docs\01_concepts\7_day_action_plan.md
- phase3\legacy_artifacts\06_docs\01_concepts\concept_paper.md
- phase3\legacy_artifacts\06_docs\01_concepts\data_dependency_analysis.md
- phase3\legacy_artifacts\06_docs\01_concepts\data_requirements.md
- phase3\legacy_artifacts\06_docs\01_concepts\data_verification_report.md
- phase3\legacy_artifacts\06_docs\01_concepts\gee_data_requirements.md
- phase3\legacy_artifacts\06_docs\01_concepts\manuscript_targets.md
- phase3\legacy_artifacts\06_docs\01_concepts\publication_strategy.md
- phase3\legacy_artifacts\06_docs\01_concepts\STATUS.md
- phase3\legacy_artifacts\06_docs\02_manuscripts\01_behaviormap_early_warning_system.docx
- phase3\legacy_artifacts\06_docs\02_manuscripts\02_behaviormap_ecosystem_collapse.docx
- phase3\legacy_artifacts\06_docs\02_manuscripts\03_predator_prey_fear_networks.docx
- phase3\legacy_artifacts\06_docs\02_manuscripts\04_tiger_prey_interaction_dynamics.docx
- phase3\legacy_artifacts\06_docs\02_manuscripts\05_tiger_human_disturbance.docx
- phase3\legacy_artifacts\06_docs\02_manuscripts\06_behaviormap_phd_thesis_proposal.pdf
- phase3\legacy_artifacts\06_docs\analysis_roadmap.md
- phase3\legacy_artifacts\06_docs\api_reference.md
- phase3\legacy_artifacts\06_docs\architecture.md
- phase3\legacy_artifacts\06_docs\archival_plan.md
- phase3\legacy_artifacts\06_docs\bayesian_modeling_ecology_course.md
- phase3\legacy_artifacts\06_docs\camera_trap_project_guideline.md
- phase3\legacy_artifacts\06_docs\data_availability_statement.md
- phase3\legacy_artifacts\06_docs\data_dictionary.md
- phase3\legacy_artifacts\06_docs\how_to_cite_outputs.md
- phase3\legacy_artifacts\06_docs\known_limitations.md
- phase3\legacy_artifacts\06_docs\model_registry.md
- phase3\legacy_artifacts\06_docs\performance_tuning.md
- phase3\legacy_artifacts\06_docs\runbook.md
- phase3\legacy_artifacts\CLAUDE.md
- phase3\legacy_artifacts\README.md

### pipeline

Source script(s): 03_src/03_pipelines/_targets.R and 03_src/01_R/pipeline_runtime.R

- pipeline\evaluation_results.md
- pipeline\stage_execution_log.csv

### spatial_analysis

Source script(s): 03_src/02_analysis_scripts/07_spatial_analysis.R; 03_src/02_analysis_scripts/08_integrated_analysis.R

- spatial_analysis\figures\biodiversity_hotspots_map.png
- spatial_analysis\figures\biodiversity_hotspots_map_with_aoi.png
- spatial_analysis\figures\conservation_priority_ranking.png
- spatial_analysis\figures\environmental_correlation_matrix.png
- spatial_analysis\figures\environmental_layers.png
- spatial_analysis\figures\environmental_layers_with_aoi.png
- spatial_analysis\figures\multicriteria_decision_matrix.png
- spatial_analysis\figures\priority_vs_uncertainty.png
- spatial_analysis\figures\spatial_autocorrelation_by_species.png
- spatial_analysis\figures\spatial_conservation_priorities.png
- spatial_analysis\figures\spatial_conservation_priorities_with_aoi.png
- spatial_analysis\models\species_distribution_models.rds
- spatial_analysis\tables\biodiversity_hotspots_analysis.csv
- spatial_analysis\tables\conservation_prioritization_results.csv
- spatial_analysis\tables\conservation_recommendations.txt
- spatial_analysis\tables\corridor_analysis_results.csv
- spatial_analysis\tables\integrated_species_database.csv
- spatial_analysis\tables\spatial_autocorrelation_results.csv
- spatial_analysis\tables\spatial_conservation_priorities.csv
- spatial_analysis\tables\species_network_metrics.csv
- spatial_analysis\tables\synthesis_summary_table.csv
- spatial_analysis\tables\uncertainty_analysis.csv

### spatial_disturbance

Source script(s): 03_src/02_analysis_scripts/20_spatial_disturbance.R

- spatial_disturbance\conflict_risk_map.png
- spatial_disturbance\conflict_risk_scores.csv
- spatial_disturbance\disturbance_building_megafauna.png
- spatial_disturbance\disturbance_gradient_road.png
- spatial_disturbance\riparian_corridor_richness.png
- spatial_disturbance\road_crossing_hotspots.png
- spatial_disturbance\road_crossing_stations.csv
- spatial_disturbance\station_disturbance_metrics.csv
- spatial_disturbance\station_water_distance.csv
- spatial_disturbance\water_distance_boxplot.png
- spatial_disturbance\water_distance_ungulate_scatter.png

### synthesis

Source script(s): 03_src/02_analysis_scripts/23_synthesis.R

- synthesis\bews_occupancy_stability_table.csv
- synthesis\bews_vs_ecology_metrics.png
- synthesis\bews_vs_occupancy_stability.png
- synthesis\conservation_priority_enhanced.csv
- synthesis\conservation_priority_map.png
- synthesis\environmental_correlates.csv
- synthesis\environmental_correlates_heatmap.png
- synthesis\master_station_table.csv
- synthesis\occupancy_stability_by_guild.csv
- synthesis\occupancy_stability_landscape.png
- synthesis\occupancy_vs_rai.csv
- synthesis\occupancy_vs_rai_scatter.png
- synthesis\species_summary_table1.csv
- synthesis\station_metric_correlation_matrix.png
- synthesis\station_metric_correlations.csv

### temporal_behaviour

Source script(s): 03_src/02_analysis_scripts/21_temporal_behaviour.R

- temporal_behaviour\conditional_diel_activity.png
- temporal_behaviour\conditional_diel_overlap_table.csv
- temporal_behaviour\diel_guild_partitioning.png
- temporal_behaviour\moon_phase_correlation.csv
- temporal_behaviour\moon_phase_detections.png
- temporal_behaviour\seasonal_community_shift_heatmap.png
- temporal_behaviour\seasonal_rai_comparison.csv

### tiger_human

Source script(s): 03_src/02_analysis_scripts/11_tiger_human_overlap_nocturnality.R

- tiger_human\beta_reg_nocturnality_human.txt
- tiger_human\nocturnality_vs_human_rate.png
- tiger_human\station_nocturnality_human.csv
- tiger_human\tiger_human_activity_overlap.png
- tiger_human\tiger_human_overlap_results.csv

### tiger_prey

Source script(s): 03_src/02_analysis_scripts/10_tiger_prey_risk_windows.R

- tiger_prey\risk_windows.png
- tiger_prey\tiger_prey_overlap_results.csv
- tiger_prey\tiger_prey_risk_windows.csv
- tiger_prey\tiger_prey_sequences_raw.csv
- tiger_prey\tiger_prey_time_to_return_species.csv
- tiger_prey\tiger_prey_time_to_return_station.csv
- tiger_prey\tiger_prey_vulnerability_index.csv

## Manuscript Outputs

Canonical manuscript planning files live in 07_reports/manuscript/; mirrored collaborator-facing copies live in manuscript/.

- manuscript/generate_paper_b_figures.R
- manuscript/JAE_Guidelines.txt
- manuscript/manuscript_writing_plan.md
- manuscript/paper_b_working\figures\conditional_diel_activity.png
- manuscript/paper_b_working\figures\fig1.png
- manuscript/paper_b_working\figures\moon_phase_detections.png
- manuscript/paper_b_working\figures\nocturnality_vs_human_rate.png
- manuscript/paper_b_working\figures\risk_windows.png
- manuscript/paper_b_working\figures\tiger_human_activity_overlap.png
- manuscript/paper_b_working\paper_b_manuscript_draft.docx
- manuscript/paper_b_working\paper_b_manuscript_draft.md
- manuscript/paper_b_working\paper_b_manuscript_jae_refined.docx
- manuscript/paper_b_working\paper_b_title_page.docx
- manuscript/paper_b_working\paper_b_title_page.md
- manuscript/paper_b_working\tables\conditional_diel_overlap_table.csv
- manuscript/paper_b_working\tables\moon_phase_correlation.csv
- manuscript/paper_b_working\tables\species_summary_table1.csv
- manuscript/paper_b_working\tables\station_nocturnality_human.csv
- manuscript/paper_b_working\tables\tiger_human_overlap_results.csv
- manuscript/paper_b_working\tables\tiger_prey_time_to_return_species.csv
- manuscript/paper_b_working\tables\tiger_prey_vulnerability_index.csv
- manuscript/README.md
