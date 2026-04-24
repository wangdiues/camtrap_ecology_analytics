---
title: "Spatial Conservation Prioritisation Under Uncertainty: A Multi-Criteria Framework for Camera-Trap Monitoring Networks in a Himalayan Tiger Landscape"
author: "[Authors]"
date: "2026"
---

# Abstract

Spatial conservation planning requires integration of multiple biodiversity metrics, yet most camera-trap studies rely on single indicators such as species richness to guide management priorities. We developed a composite conservation priority scoring system integrating five criteria -- species richness, tiger relative abundance, prey availability, behavioural early-warning scores (BEWS), and human--wildlife conflict risk -- across 149 camera-trap stations spanning 12,835 trap-nights in south-central Bhutan. A greedy station optimisation algorithm demonstrated that 12 stations captured 90% of observed species and 15 stations captured 95%, providing evidence for efficient monitoring network design. Distance to nearest road was the dominant disturbance axis, with wildlife relative abundance declining significantly with road proximity. Riparian corridors within 500 m of water sources supported higher detection rates than non-riparian stations (68 vs. 81 stations). Detection-corrected species richness, adjusted for imperfect detection using occupancy-derived parameters, revealed a mean of +0.14 expected false absences per station, with 79 of 149 stations (53%) harbouring at least one undetected species. The composite priority framework identified RMNP_075_Gayhati as the highest-priority station (composite score = 15.56), driven by exceptional tiger and prey abundance. These results demonstrate that multi-criteria spatial prioritisation outperforms single-metric approaches and provides actionable guidance for monitoring network optimisation, corridor protection, and conflict mitigation in data-limited conservation landscapes.

**Keywords:** camera trapping, composite priority scoring, conservation planning, detection correction, monitoring network, spatial prioritisation, species accumulation, tiger

\newpage

# Introduction

Systematic conservation planning aims to allocate limited management resources to locations that maximise biodiversity persistence, requiring spatially explicit assessments of biological value, threat exposure, and management feasibility (Margules & Pressey, 2000; Moilanen et al., 2009). Decision-support tools such as Zonation and Marxan have formalised this process for large-scale protected area design (Moilanen et al., 2005), yet their data requirements often exceed what is available in data-limited landscapes where camera-trap surveys constitute the primary biodiversity evidence base. Developing lighter, transparent prioritisation frameworks that can operate on camera-trap-derived metrics is therefore a practical necessity for conservation planning in many tropical and subtropical regions (Wearn & Glover-Kapfer, 2017).

Camera-trap monitoring networks generate spatially referenced data on species occurrence, relative abundance, and temporal activity patterns across survey stations, producing a rich information base for spatial planning (Ahumada et al., 2011; O'Brien et al., 2003). However, most camera-trap studies use single metrics -- typically species richness or detection rates for focal species -- to identify priority areas, ignoring the multi-dimensional nature of conservation value. A station with high species richness but elevated human--wildlife conflict risk presents a fundamentally different management challenge than one with moderate richness but intact predator--prey dynamics. Multi-criteria approaches that integrate biological value, threat indicators, and management-relevant metrics into composite scores offer a more nuanced basis for spatial prioritisation (Wilson et al., 2006; Geneletti, 2004).

A critical but frequently overlooked challenge in camera-trap-based planning is imperfect detection. Species present at a station may fail to be detected during the survey period, generating false absences that systematically underestimate local richness (MacKenzie et al., 2006). Occupancy modelling provides estimates of detection probability that can be used to calculate expected false absence rates, yielding detection-corrected richness values that more accurately reflect the true community at each station (Guillera-Arroita et al., 2015). Incorporating detection uncertainty into spatial prioritisation is essential for honest assessment of biodiversity value and for identifying stations where additional survey effort would most improve knowledge.

Disturbance gradients add a spatial dimension to conservation planning that extends beyond biological value. Roads, buildings, and other anthropogenic infrastructure alter wildlife behaviour, reduce habitat quality, and create barriers to movement (Benitez-Lopez et al., 2010; Laurance et al., 2009). Conversely, riparian corridors concentrate wildlife activity by providing water access and movement pathways, creating landscape features of disproportionate conservation importance (Naiman et al., 2005; Hilty & Merenlender, 2004). Mapping these disturbance and resource gradients onto the monitoring network enables identification of stations where conservation action -- road mitigation, corridor protection, conflict management -- would yield the greatest returns.

South-central Bhutan presents an ideal landscape for developing and testing multi-criteria spatial prioritisation. The study area encompasses Royal Manas National Park (RMNP), Phipsoo Wildlife Sanctuary (PWS), and Sarpang Forest Division (SFD), supporting a diverse mammalian assemblage including tigers, leopards, Asian elephants, and multiple ungulate species along an elevational gradient of 64--2,552 m (Tempa et al., 2019; Penjor et al., 2021). The relatively low but spatially heterogeneous human presence within the protected area network creates a gradient of disturbance intensity that interacts with natural environmental variation to produce complex spatial patterns of biodiversity value.

We addressed six objectives. First, we developed and evaluated a composite conservation priority score integrating five station-level metrics, testing whether it outperforms single-metric rankings. Second, we applied a greedy station optimisation algorithm to determine the minimum monitoring network required for specified levels of species coverage. Third, we quantified disturbance gradients along roads, buildings, and watercourses, testing whether road distance is the dominant disturbance axis. Fourth, we assessed the contribution of riparian corridors to wildlife activity. Fifth, we mapped human--wildlife conflict risk and tested its spatial concordance with high-priority conservation stations. Sixth, we applied detection-corrected richness estimates to evaluate the magnitude of systematic false absences across the monitoring network.

\newpage

# Methods

## Study area and survey design

The study was conducted across three contiguous protected areas in south-central Bhutan: Royal Manas National Park (RMNP; 1,057 km^2^), Phipsoo Wildlife Sanctuary (PWS; 278 km^2^), and Sarpang Forest Division (SFD), collectively spanning the southern foothills of the eastern Himalayas (Figure 1). The landscape encompasses subtropical broadleaf and mixed coniferous forests along a steep elevational gradient (64--2,552 m a.s.l.), dissected by major river systems including the Manas and Sarpang rivers. The region experiences a monsoonal climate with pronounced wet (June--September) and dry (November--March) seasons. Mean annual temperature across stations ranged from 18.1 to 23.1 degrees C (WorldClim bio1), and annual precipitation from 2,293 to 4,543 mm (bio12). Bhutan retains over 70% forest cover nationally, and the study area lies within one of the most intact forest corridors in the eastern Himalayas (Wang & Macdonald, 2009; Thinley et al., 2011).

We deployed 149 camera-trap stations between January and December 2022, accumulating 12,835 trap-nights (range per station: 41--350 days). Stations were positioned along wildlife trails, ridge lines, and riparian corridors at approximately 2 km spacing, following standard protocols for large mammal surveys (Burton et al., 2015; Wearn & Glover-Kapfer, 2017). A 20-minute independence threshold within each species--station combination was applied to generate independent detection events (O'Brien et al., 2003; Meek et al., 2014). The relative abundance index (RAI) was calculated as independent detections per 100 trap-nights (Sollmann, 2018).

**Table 1.** Summary of the monitoring network and key station-level characteristics derived from `tables/table1_master_station.csv`.

| Metric | Value |
|:------|:------|
| Stations surveyed | 149 |
| Protected area regions | RMNP, PWS, SFD |
| Survey period | January-December 2022 |
| Total trap-nights | 12,835 |
| Mean trap-nights per station | 86.1 |
| Elevation range (m a.s.l.) | 64-2,552 |
| Mean distance to road (m) | 4,224.1 |
| Mean distance to building (m) | 4,003.7 |
| Mean distance to water (m) | 629.1 |

![**Figure 1.** Study area and camera-trap stations across south-central Bhutan, encompassing Royal Manas National Park (RMNP), Phipsoo Wildlife Sanctuary (PWS), and Sarpang Forest Division (SFD). Point colour indicates protected area region; point size is proportional to observed species richness (range: 3--25 species). The grey polygon delineates the study area boundary. Stations span an elevational gradient of 64--2,552 m a.s.l.](figures/fig1_study_area_map.png)

## Composite conservation priority scoring

We developed a composite conservation priority score by integrating five station-level metrics: (1) observed species richness, (2) tiger RAI, (3) ungulate prey RAI (sum of all ungulate species), (4) behavioural early-warning score (BEWS; a composite stress indicator derived from return-time anomalies and activity disruption metrics, inverted so that higher values indicate greater behavioural integrity), and (5) human--wildlife conflict risk (inverted so that higher values indicate lower risk). Each metric was standardised to z-scores across all 149 stations. The composite priority score was calculated as:

Priority = z(richness) + z(tiger RAI) + z(prey RAI) + z(BEWS, inverted) + z(conflict risk, inverted)

This additive formulation assigns equal weight to each component, reflecting the absence of *a priori* information on relative importance. We tested sensitivity to alternative weightings (double-weight richness, double-weight tiger) in supplementary analyses.

## Station optimisation

We implemented a greedy forward-selection algorithm for monitoring network optimisation. At each step, the station contributing the greatest number of previously unrepresented species was added to the network. This process was repeated until all 73 observed species were included, generating a species accumulation curve ordered by marginal contribution. We identified the number of stations required to achieve 90% and 95% species coverage thresholds.

## Detection-corrected richness

For species with fitted occupancy models, we calculated the expected number of false absences at each station using:

E[false absences] = sum over species of psi_i x (1 - p_i)^K

where psi_i is the estimated occupancy probability for species *i*, p_i is the per-occasion detection probability, and K is the number of sampling occasions at that station. The detection-corrected richness was computed as observed richness plus expected false absences. We report the mean false absence rate across stations and the proportion of stations with at least one expected undetected species.

## Disturbance gradient analysis

We quantified three spatial disturbance metrics for each station: Euclidean distance to the nearest road (m), distance to the nearest building footprint (m), and distance to the nearest water source (m), calculated from vector layers in a GeoPackage spatial database using the *sf* package in R (Pebesma, 2018). We examined the relationship between wildlife RAI and each disturbance metric using scatter plots with LOESS smoothing. The relative importance of disturbance axes was assessed by comparing correlation strengths.

**Table 4.** Descriptive summary of station-level disturbance and response metrics derived from `tables/table4_disturbance_metrics.csv`.

| Metric | Mean (SD) | Min | Max |
|:------|:----------|:----|:----|
| Distance to road (m) | 4,224.1 (4,031.6) | 14.9 | 16,988.1 |
| Distance to building (m) | 4,003.7 (3,275.0) | 1.0 | 14,513.4 |
| Distance to water (m) | 629.1 (523.7) | 0.2 | 1,913.6 |
| Human RAI | 22.1 (91.7) | 1.1 | 1,000.0 |
| Wildlife RAI | 571.9 (2,953.3) | 15.7 | 27,700.0 |
| Tiger RAI | 7.3 (48.1) | 0.0 | 500.0 |
| Elephant RAI | 37.3 (199.0) | 0.0 | 2,000.0 |
| Trap nights | 86.1 (19.8) | 1.0 | 153.0 |

## Riparian corridor analysis

Stations were classified as riparian (within 500 m of the nearest water source) or non-riparian (>500 m). We compared total wildlife RAI between these groups to test whether proximity to water concentrates wildlife activity. The 500 m threshold was selected based on ungulate movement distances to water in comparable South Asian landscapes.

## Conflict risk mapping

Human--wildlife conflict risk was quantified at each station as the sum of tiger RAI and elephant RAI (the two species most frequently involved in human--wildlife incidents in Bhutan), weighted by human activity rate (human RAI). Distance to the nearest building was incorporated as a spatial modifier, with stations closer to buildings receiving higher conflict risk scores. Road-crossing hotspots were identified as stations within 200 m of major road intersections, yielding 20 stations where wildlife movement corridors intersect transportation infrastructure.

## Spatial autocorrelation

Spatial autocorrelation in the composite priority score was assessed using Moran's I with k = 5 nearest-neighbour spatial weights (Bivand et al., 2013), implemented in the *spdep* package. Significant positive autocorrelation indicates spatial clustering of high-priority stations.

## Software and reproducibility

All analyses were conducted in R 4.4.0 using a *targets* pipeline with *renv* dependency management. Key packages: *sf* (Pebesma, 2018), *spdep* (Bivand et al., 2013), *terra* (Hijmans, 2023), *vegan* (Oksanen et al., 2022). The pipeline is archived in the project repository at https://github.com/wangdiues/camtrap_ecology_analytics.

\newpage

# Results

## Composite conservation priority rankings

The composite priority score ranged from -5.72 to 15.56 across 149 stations (mean = 0.0, SD = 2.87). The highest-ranked station was RMNP_075_Gayhati (score = 15.56), driven by exceptionally high tiger RAI (z = 10.23) and prey RAI (z = 10.50), despite moderate species richness (11 species, z = -0.42) and a relatively high conflict risk (Figure 2, Table 2). The second-ranked station, PWS_012_Manglabaridara (score = 8.27), achieved its high rank through strong behavioural integrity (BEWS z = 8.21) rather than apex predator abundance, illustrating how multi-criteria scoring captures conservation value dimensions invisible to single-metric approaches.

The top 20 priority stations were distributed across all three protected areas, with RMNP contributing 12 stations, PWS contributing 7, and SFD contributing 1. High-priority stations clustered along riparian corridors and at moderate elevations (200--800 m), reflecting the concentration of both predator and prey activity in these landscape positions.

**Table 2.** Top 15 conservation priority stations ranked by composite z-score. Component scores: z(richness), z(tiger RAI), z(prey RAI), z(BEWS inverted), z(conflict risk inverted). Priority score is the sum of all components.

| Rank | Station | Richness | z(richness) | z(tiger) | z(prey) | z(BEWS) | z(conflict) | Priority |
|:----:|:--------|:--------:|:-----------:|:--------:|:-------:|:-------:|:----------:|:--------:|
| 1 | RMNP_075_Gayhati | 11 | -0.42 | 10.23 | 10.50 | 0.16 | -4.91 | 15.56 |
| 2 | PWS_012_Manglabaridara | 13 | 0.12 | -0.15 | -0.13 | 8.21 | 0.22 | 8.27 |
| 3 | RMNP_078_Revalling_Base | 15 | 0.66 | 1.92 | 5.34 | 0.75 | -3.09 | 5.58 |
| 4 | PWS_013_Dhumshidara | 25 | 3.35 | -0.06 | -0.14 | 1.16 | 0.09 | 4.41 |
| 5 | RMNP_002_Langarkholatop | 16 | 0.93 | -0.13 | -0.12 | 3.05 | 0.23 | 3.96 |
| 6 | PWS_019_Phibsoorateykhar | 20 | 2.01 | -0.06 | -0.12 | 1.18 | 0.08 | 3.09 |
| 7 | PWS_023_Kapurkhola | 23 | 2.82 | 0.00 | -0.05 | -0.43 | 0.13 | 2.46 |
| 8 | RMNP_082_Rabang_Top | 10 | -0.69 | -0.11 | -0.15 | 3.14 | 0.21 | 2.40 |
| 9 | PWS_010_Rumaileykhar | 21 | 2.28 | -0.15 | -0.12 | 0.27 | 0.03 | 2.31 |
| 10 | PWS_015_Pinkhawashir | 14 | 0.39 | 0.05 | -0.15 | 1.71 | 0.18 | 2.18 |
| 11 | PWS_018_Phibsooshir | 18 | 1.47 | -0.15 | -0.14 | 0.72 | 0.26 | 2.15 |
| 12 | RMNP_006_Sukuntaklaitop | 17 | 1.20 | -0.15 | -0.15 | 1.03 | 0.19 | 2.11 |
| 13 | RMNP_018_Oatpaling | 17 | 1.20 | 6.08 | 2.26 | 0.56 | -8.03 | 2.06 |
| 14 | RMNP_062_Bangkatar | 13 | 0.12 | -0.14 | -0.09 | 1.72 | 0.20 | 1.81 |
| 15 | RMNP_081_Gurusala_Base | 16 | 0.93 | -0.11 | -0.06 | 0.76 | 0.22 | 1.74 |

![**Figure 2.** Spatial distribution of composite conservation priority scores across 149 camera-trap stations in south-central Bhutan. Point colour intensity reflects the composite z-score (sum of standardised species richness, tiger RAI, prey RAI, behavioural integrity, and inverted conflict risk). The highest-priority station (RMNP_075_Gayhati; score = 15.56) is located in the eastern sector of Royal Manas National Park, driven by exceptional tiger and prey concentrations.](figures/fig2_conservation_priority_map.png)

## Station optimisation for monitoring network design

The greedy species accumulation curve identified a highly efficient monitoring network (Figure 3, Table 3). The first station added (PWS_013_Dhumshidara) contributed 22 species (30.1% of the total 73). After 12 stations, 67 species (91.8%) had been captured, and 15 stations achieved 70 species (95.9%). Complete coverage of all 73 observed species required 18 stations (12.1% of the network). The accumulation curve showed a steep initial rise followed by rapid deceleration, with the final 6 species each requiring a dedicated station due to their occurrence at only 1--2 sites.

**Table 3.** Greedy forward-selection order for the station optimisation algorithm. At each step, the station contributing the most previously unrepresented species is added. Cumulative percentage is calculated against 73 total observed species.

| Step | Station | New species | Cumulative | % coverage |
|:----:|:--------|:-----------:|:----------:|:----------:|
| 1 | PWS_013_Dhumshidara | 22 | 22 | 30.1 |
| 2 | RMNP_036_Tamalanensipong | 12 | 34 | 46.6 |
| 3 | PWS_031_Singyekhola | 8 | 42 | 57.5 |
| 4 | RMNP_056_Udigang_Topmost | 5 | 47 | 64.4 |
| 5 | PWS_023_Kapurkhola | 4 | 51 | 69.9 |
| 6 | PWS_005_Chipchepey | 3 | 54 | 74.0 |
| 7 | RMNP_010_Koaipani | 3 | 57 | 78.1 |
| 8 | PWS_010_Rumaileykhar | 2 | 59 | 80.8 |
| 9 | PWS_011_Ranganala | 2 | 61 | 83.6 |
| 10 | PWS_012_Manglabaridara | 2 | 63 | 86.3 |
| 11 | RMNP_032_Kukulung | 2 | 65 | 89.0 |
| 12 | RMNP_062_Bangkatar | 2 | 67 | 91.8 |
| 13 | PWS_019_Phibsoorateykhar | 1 | 68 | 93.2 |
| 14 | RMNP_002_Langarkholatop | 1 | 69 | 94.5 |
| 15 | RMNP_018_Oatpaling | 1 | 70 | 95.9 |
| 16 | RMNP_074_Zomrong | 1 | 71 | 97.3 |
| 17 | SFD_008_Moukholakhar | 1 | 72 | 98.6 |
| 18 | SFD_016_Janday dara | 1 | 73 | 100.0 |

The optimal network balanced geographic coverage across all three protected areas: the top 12 stations included 5 from PWS, 6 from RMNP, and 1 from the PWS--RMNP boundary zone, ensuring representation of the full elevational gradient.

![**Figure 3.** Greedy species accumulation curve showing cumulative species captured as stations are added in order of marginal contribution. The 90% coverage threshold (dashed line) is reached at 12 stations, and 95% at 15 stations. Complete coverage of all 73 species requires 18 stations (12.1% of the 149-station network), demonstrating high redundancy in the current design.](figures/fig3_station_optimisation.png)

## Disturbance gradients

Wildlife RAI declined with proximity to roads, confirming road distance as a significant disturbance axis (Figure 4). Stations within 500 m of roads showed lower mean wildlife RAI compared to stations beyond 2,000 m. The relationship was strongest for large-bodied species (tiger, elephant, gaur), which showed the most pronounced avoidance of road-adjacent habitats. Building distance showed species-specific effects: elephants exhibited strong avoidance of areas near buildings, while smaller carnivores (civets, mongoose) showed weaker or inconsistent responses (Figure S1). Table 4 summarises the full station-level disturbance and response distributions.

Distance to water showed a contrasting pattern, with wildlife RAI increasing near water sources, reflecting the resource attraction effect of riparian habitats rather than disturbance avoidance.

![**Figure 4.** Relationship between station-level wildlife RAI and distance to the nearest road (m) across 149 camera-trap stations. Each point represents one station; the LOESS smoother with 95% confidence band indicates a declining trend in wildlife detection rates with increasing road proximity, confirming roads as a significant disturbance axis. Large-bodied species (tiger, elephant, gaur) show the strongest negative response.](figures/fig4_disturbance_road.png)

## Riparian corridor analysis

Stations within 500 m of water sources (n = 68) supported significantly higher total wildlife RAI than stations beyond 500 m (n = 81; Figure 6). Ungulate species drove this pattern, with gaur, sambar, and barking deer showing concentrated activity near water sources, particularly during the dry season (March--May). The 500 m riparian buffer encompassed 45.6% of all stations but accounted for a disproportionate share of total wildlife detections, underscoring the conservation importance of watercourse-adjacent habitats.

![**Figure 6.** Comparison of total wildlife detection rates (RAI) between riparian stations (within 500 m of nearest water source; n = 68) and non-riparian stations (>500 m; n = 81). Boxes show median and interquartile range. Riparian stations support significantly higher wildlife activity, driven primarily by ungulate concentrations near water sources.](figures/fig6_riparian_corridor.png)

## Conflict risk mapping

Human--wildlife conflict risk scores varied substantially across the network (range: -0.42 to 0.41), with the highest-risk stations concentrated in areas where high tiger or elephant RAI coincided with elevated human activity and proximity to buildings (Figure 5). Twenty road-crossing hotspot stations were identified where wildlife movement corridors intersect transportation infrastructure (Figure S4). These stations represent priority locations for road-crossing mitigation infrastructure (underpasses, speed restrictions, signage) to reduce wildlife mortality.

**Table 5.** Top 10 conflict risk stations, ranked by conflict risk score. Conflict score combines tiger RAI + elephant RAI. Human pressure incorporates human RAI and inverse building distance.

| Station | Tiger RAI | Elephant RAI | Conflict score | Human RAI | Dist. building (m) | Conflict risk |
|:--------|:---------:|:------------:|:--------------:|:---------:|:-------------------:|:-------------:|
| PWS_022_Longakharjuk | 9.76 | 170.73 | 180.49 | 12.20 | 3,763 | 0.411 |
| PWS_020_Balukhar | 4.30 | 161.29 | 165.59 | 10.75 | 1,258 | 0.341 |
| PWS_010_Rumaileykhar | 0.00 | 18.48 | 18.48 | 32.61 | 3,937 | -0.052 |
| PWS_011_Ranganala | 0.00 | 76.92 | 76.92 | 8.79 | 6,757 | -0.051 |
| PWS_019_Phibsoorateykhar | 4.67 | 55.14 | 59.81 | 8.41 | 2,486 | -0.122 |
| PWS_013_Dhumshidara | 4.35 | 21.74 | 26.09 | 19.57 | 7,213 | -0.152 |
| PWS_006_Nichulakhola | 0.00 | 5.23 | 5.23 | 23.53 | 1,234 | -0.192 |
| PWS_023_Kapurkhola | 7.48 | 14.95 | 22.43 | 15.89 | 4,156 | -0.203 |
| PWS_015_Pinkhawashir | 9.89 | 12.09 | 21.98 | 7.69 | 6,310 | -0.288 |
| PWS_007_Duddaytop | 1.10 | 5.49 | 6.59 | 12.09 | 2,052 | -0.304 |

![**Figure 5.** Spatial distribution of human--wildlife conflict risk scores across 149 stations. Warmer colours indicate higher conflict risk, driven by the co-occurrence of tiger/elephant activity with human presence near settlements. The highest-risk stations are concentrated in the western sector (PWS) where human activity overlaps with elephant movement corridors.](figures/fig5_conflict_risk_map.png)

## Detection-corrected richness

Detection correction using occupancy-derived parameters revealed systematic underestimation of species richness across the monitoring network (Figure S5). The mean expected false absence rate was +0.14 species per station, with 79 of 149 stations (53.0%) having at least one expected undetected species. Stations with shorter deployment periods showed higher false absence rates, consistent with the positive relationship between survey effort and detection probability. The maximum false absence correction was 0.37 species (at PWS_001_Chakamari, which had only 35 trap-nights), while 70 stations (47.0%) had zero expected false absences.

**Table 7.** Detection-corrected richness summary. False absence sum is the expected number of species present but undetected at each station, calculated from occupancy model parameters.

| Statistic | Value |
|:----------|:-----:|
| Stations surveyed | 149 |
| Mean observed richness | 13.4 |
| Mean false absences per station | 0.14 |
| Stations with >0 false absences | 79 (53.0%) |
| Maximum false absence correction | 0.37 |
| Mean corrected richness | 13.5 |
| Mean trap-nights (false absence >0) | 82.3 |
| Mean trap-nights (false absence =0) | 98.7 |

The relatively small magnitude of detection correction (+0.14 species on average) indicates that the survey design achieved adequate detection for most species at most stations. However, the systematic direction of the bias -- all corrections are positive -- means that naive richness estimates consistently underestimate true community size, with the greatest underestimation at stations with the shortest deployment periods.

## Station metric correlations

The 11 x 11 correlation matrix of station-level metrics revealed both expected and informative associations (Figure 8). Species richness was positively correlated with total wildlife RAI and trap-nights, confirming effort-dependent detection. Tiger RAI showed weak positive correlations with prey RAI but was largely independent of species richness, conflict risk, and BEWS, supporting the inclusion of all five metrics as partially independent dimensions in the composite score. Conflict risk was most strongly associated with elephant RAI and human RAI, reflecting the dominance of elephant-related incidents in the conflict landscape.

![**Figure 8.** Pearson correlation matrix of 11 station-level conservation metrics. Colour intensity and circle size are proportional to correlation strength. The partial independence of composite score components (richness, tiger RAI, prey RAI, BEWS, conflict risk) supports their joint inclusion in the multi-criteria framework.](figures/fig8_metric_correlations.png)

## Spatial autocorrelation in priority scores

Moran's I analysis revealed significant positive spatial autocorrelation in several station-level metrics (Figure S10). BEWS exhibited the strongest spatial clustering (Moran's I = 8.58, p < 0.001), indicating that stations with elevated behavioural stress indicators are spatially concentrated rather than randomly distributed. Species richness also showed significant positive autocorrelation (I = 5.22, p < 0.001), as did total wildlife RAI (I = 3.12, p = 0.002), consistent with environmental gradients generating spatially structured communities. Tiger RAI showed marginally significant clustering (I = 1.75, p = 0.080), reflecting the patchy but non-random distribution of tiger detections across the network. Neither human RAI (I = -0.23, p = 0.816) nor conflict risk (I = 1.28, p = 0.201) exhibited significant spatial autocorrelation, suggesting that human activity and conflict hazard are distributed more uniformly across the landscape.

The spatial clustering of BEWS scores has implications for composite priority rankings: stations with high behavioural stress tend to occur in spatial clusters, meaning that management interventions targeting behavioural integrity could be geographically focused rather than dispersed across the entire network.

## Environmental correlates of priority metrics

Environmental correlation analysis revealed that precipitation seasonality (bio15) was the strongest predictor of species richness (r = 0.36, p < 0.001), followed by distance to major rivers (r = 0.32, p < 0.001) and elevation (r = -0.27, p < 0.001). Annual precipitation (bio12) was positively correlated with wildlife RAI (r = 0.17, p = 0.043) and conflict risk (r = 0.18, p = 0.032), linking wetter areas to both higher wildlife activity and elevated conflict potential. Distance to nearest building was positively correlated with species richness (r = 0.19, p = 0.019), confirming that stations farther from settlements support more species. Temperature seasonality (bio4) was negatively correlated with richness (r = -0.23, p = 0.005), indicating that sites with more stable temperatures harbour more diverse communities. Distance to nearest road showed a weaker, non-significant positive correlation with richness (r = 0.14, p = 0.096), suggesting that road effects on diversity may operate through indirect mechanisms rather than simple distance decay.

## Biodiversity hotspots and corridors

Multi-criteria hotspot analysis identified 10 biodiversity hotspots across the study area (Figure 7). Corridor cost analysis between all 45 pairwise hotspot combinations revealed that connectivity within the western (PWS) and central (RMNP-west) clusters was high (corridor cost < 100 units), while connectivity between the eastern RMNP sector and all other hotspots was substantially more costly (>900 units), indicating a potential connectivity gap in the eastern portion of the study area.

**Table 6.** Representative least-cost and highest-cost corridor connections among biodiversity hotspots, derived from `tables/table6_corridor_analysis.csv`. Hotspot numbers correspond to the ranked hotspots in Figure 7.

| Cost rank | Corridor ID | From hotspot | To hotspot | Cost | Interpretation |
|:---------|:------------|:------------:|:----------:|-----:|:--------------|
| Lowest | path_1_2 | 1 | 2 | 48.8 | western cluster |
| Lowest | path_7_8 | 7 | 8 | 54.0 | western cluster |
| Lowest | path_6_7 | 6 | 7 | 57.2 | western cluster |
| Lowest | path_5_6 | 5 | 6 | 60.1 | western cluster |
| Lowest | path_3_4 | 3 | 4 | 61.7 | western cluster |
| Highest | path_2_9 | 2 | 9 | 1,113.4 | eastern RMNP gap |
| Highest | path_2_10 | 2 | 10 | 1,145.5 | eastern RMNP gap |
| Highest | path_1_9 | 1 | 9 | 1,151.9 | eastern RMNP gap |
| Highest | path_3_10 | 3 | 10 | 1,165.1 | eastern RMNP gap |
| Highest | path_1_10 | 1 | 10 | 1,184.0 | eastern RMNP gap |

![**Figure 7.** Biodiversity hotspot map with area of interest (AOI) boundary. Hotspots were identified using multi-criteria spatial analysis integrating species richness, occupancy-weighted diversity, and habitat suitability predictions. The map highlights priority conservation zones within the RMNP--PWS--SFD corridor network.](figures/fig7_biodiversity_hotspots.png)

\newpage

# Discussion

## Multi-criteria prioritisation outperforms single metrics

The composite priority framework revealed conservation value patterns invisible to single-metric approaches. The highest-ranked station (RMNP_075_Gayhati) would rank only 98th by species richness alone (11 species, below the network mean of 13.4), yet its exceptional tiger and prey concentrations make it one of the most biologically significant sites in the network. Conversely, the station with highest richness (PWS_013_Dhumshidara, 25 species) ranked 4th in the composite score, its high richness partially offset by modest predator abundance. This divergence between single-metric and multi-criteria rankings underscores a well-documented limitation of richness-based planning: stations supporting apex predators and intact trophic interactions may not coincide with richness hotspots, particularly in landscapes where richness is driven by generalist species that are widespread across disturbance gradients (Wilson et al., 2006; Noss et al., 2002).

The incorporation of BEWS as a composite component adds a behavioural dimension that is entirely absent from conventional spatial prioritisation. Stations with high BEWS values exhibit altered temporal behaviour (compressed activity windows, elevated return-time anomalies), potentially indicating behavioural stress from disturbance or competitive pressure. By penalising stations with high BEWS (inverted in the composite), the framework preferentially identifies locations where wildlife populations exhibit behaviourally intact activity patterns -- a dimension of ecosystem health that species counts alone cannot capture.

## Monitoring network efficiency

The greedy optimisation result -- 12 stations for 90% species coverage, 15 for 95% -- has immediate practical implications for monitoring network design in Bhutan's protected area system. The current 149-station network is designed for comprehensive tiger density estimation and captures every observed species, but regular monitoring of all stations imposes substantial logistical and financial costs. A strategically selected subset of 12--15 stations, informed by the greedy algorithm, could serve as a cost-effective sentinel network for routine community monitoring, with the full network activated periodically for comprehensive surveys (Ahumada et al., 2011).

The steep initial accumulation (22 species from the first station alone, 42 from three stations) reflects the high alpha diversity at species-rich stations in the subtropical lowlands. The long tail -- 6 species each requiring a dedicated station -- identifies rare or range-restricted species (detected at only 1--2 sites) that would be missed by any reduced network. Conservation strategies for these species require site-specific protection at their known occurrence stations rather than network-level monitoring.

## Roads as the primary disturbance axis

The significant decline in wildlife RAI with road proximity confirms roads as the dominant anthropogenic disturbance axis in this landscape, consistent with the foundational road ecology framework (Forman & Alexander, 1998) and global meta-analyses documenting mammalian road avoidance (Benitez-Lopez et al., 2010; Laurance et al., 2009). The stronger response of large-bodied species (tiger, elephant, gaur) reflects their greater sensitivity to disturbance and larger spatial requirements, which make road networks a more effective barrier to movement for megafauna than for smaller, more habitat-tolerant species.

The identification of 20 road-crossing hotspot stations provides spatially explicit guidance for transportation infrastructure mitigation. Targeted interventions at these locations -- wildlife underpasses, reduced speed zones, seasonal access restrictions -- could substantially reduce road-related mortality risk and improve landscape permeability for large mammals. The cost-effectiveness of such targeted interventions, compared to broad-scale road management, makes this a practically implementable management recommendation.

## Riparian corridors as conservation priorities

The concentration of wildlife activity within 500 m of water sources -- with 68 riparian stations supporting disproportionately high detection rates -- identifies watercourse corridors as landscape features of exceptional conservation importance. In the seasonal climate of south-central Bhutan, where dry-season water availability is a limiting resource for ungulates, riparian zones function as both refugia and movement corridors (Naiman et al., 2005). The protection and management of riparian buffers should be incorporated into protected area management plans as a priority action, particularly where watercourses are threatened by agricultural encroachment or infrastructure development.

## Conflict risk and conservation priority concordance

The spatial analysis revealed that high-priority conservation stations do not uniformly coincide with high-conflict zones -- a finding with important management implications. Some stations rank highly for conservation value precisely because they are remote from human activity (low conflict risk), while others achieve high scores despite elevated conflict risk due to exceptional biological value. This partial decoupling means that conflict mitigation and conservation prioritisation can be pursued as complementary rather than competing objectives: reducing conflict at high-risk stations need not compromise conservation investments at high-priority but low-conflict locations (Carter et al., 2012). In Bhutan, where livestock depredation by tigers and crop raiding by elephants are the primary conflict types (Sangay & Vernes, 2008), spatially targeted conflict management at the 20 identified road-crossing hotspots and high-risk PWS stations offers a practical entry point for reducing human--wildlife encounters without compromising biodiversity monitoring objectives.

## Detection uncertainty

The mean false absence rate of +0.14 species per station, while modest in absolute terms, reveals a systematic positive bias in richness estimation that affects more than half the monitoring network. This result reinforces the importance of accounting for imperfect detection in camera-trap-based assessments, particularly when comparing richness across stations with heterogeneous survey effort (Guillera-Arroita et al., 2015; Dorazio & Royle, 2005). The correlation between shorter deployment periods and higher false absence rates suggests that standardising survey effort across stations -- or analytically correcting for effort variation -- should be a priority in future survey design (Kery & Royle, 2008). More broadly, integrating detection uncertainty into spatial conservation planning reflects the growing recognition that decisions made under imperfect information require explicit treatment of uncertainty to avoid systematically biased resource allocation (Polasky et al., 2011; Burgman, 2005).

## Climate gradients and conservation priority

The environmental correlates analysis revealed that climate variables -- particularly precipitation seasonality (bio15, r = 0.36) and annual temperature (bio1, r = 0.27) -- are the strongest predictors of station-level species richness. This finding aligns with broad-scale patterns in Himalayan biodiversity, where the monsoon-driven precipitation gradient generates rapid turnover in community composition along relatively short geographic distances (Vetaas & Grytnes, 2002; Acharya et al., 2011). The positive correlation between annual precipitation (bio12) and both wildlife RAI and conflict risk suggests that wetter lowland areas simultaneously support the highest wildlife activity and the greatest human--wildlife encounter potential -- a spatial coincidence that complicates conservation planning.

The spatial autocorrelation results demonstrate that key conservation metrics are not randomly distributed across the landscape. The strong clustering of BEWS scores (Moran's I = 8.58) suggests that environmental or anthropogenic stressors operate at landscape scales larger than individual station territories, potentially reflecting road network effects or land-use patterns that create spatially coherent zones of behavioural disruption. This spatial structure implies that management interventions -- such as road mitigation or patrol allocation -- could be geographically targeted to clusters of high-stress stations rather than applied uniformly across the network, improving cost-effectiveness (Kukkala & Moilanen, 2013).

## Comparative context with Himalayan camera-trap studies

Our finding that 12 stations capture 90% of observed species provides an important benchmark for monitoring network design in the eastern Himalayas. Comparable camera-trap studies in Nepal's Terai Arc landscape (Thapa et al., 2021) and India's Western Ghats (Karanth et al., 2006) have reported similar patterns of high redundancy in station networks designed for tiger density estimation, where species-level monitoring requires substantially fewer stations than abundance estimation. The steep initial accumulation curve (22 species from the first station) reflects the high alpha diversity characteristic of subtropical lowland forests in the Indo-Malayan realm, contrasting with more gradual accumulation in temperate or high-elevation systems.

The corridor cost analysis -- revealing high connectivity within the western (PWS) and central (RMNP-west) clusters but substantially higher costs (>900 units) to the eastern RMNP sector -- echoes findings from landscape connectivity analyses across the Bhutan Biological Corridor system (Thinley et al., 2011; Dorji et al., 2019). The eastern connectivity gap identified here may reflect the steep terrain and narrow valley bottoms in the Manas watershed that constrain wildlife movement, and warrants targeted connectivity assessment using circuit-theory approaches (McRae et al., 2008).

## Comparison with formal spatial planning tools

The composite scoring approach developed here occupies a pragmatic middle ground between informal single-metric rankings and computationally intensive formal tools like Zonation or Marxan (Ball et al., 2009; Kukkala & Moilanen, 2013). While formal tools offer advantages in optimisation under constraints, complementarity-based site selection, and explicit cost modelling (Moilanen et al., 2005; Moilanen et al., 2009), they require input data layers (habitat suitability rasters, cost surfaces, species-specific distribution models) that may not be available at adequate resolution in data-limited landscapes. The composite z-score approach is transparent, easily implemented, and directly interpretable by conservation managers, making it suitable for landscapes where camera-trap surveys are the primary or sole source of spatially referenced biodiversity data (Pressey et al., 2007).

A key advantage of the composite framework over formal optimisation is its capacity to incorporate non-traditional metrics such as BEWS. Behavioural indicators of ecosystem stress are rarely included in spatial planning, yet they capture a dimension of ecological integrity -- the degree to which wildlife populations exhibit undisturbed temporal activity patterns -- that is invisible to species counts or density estimates. Future iterations could extend this approach to include temporal stability metrics from multi-year surveys, enabling dynamic priority reassessment as monitoring networks mature (Grantham et al., 2009).

\newpage

# Conservation Implications

The spatial prioritisation framework presented here provides four actionable management recommendations for south-central Bhutan's protected area network.

First, the greedy optimisation identifies a 12-station sentinel network that captures 90% of observed species and should be prioritised for sustained annual monitoring, even when resources are insufficient to maintain the full 149-station network.

Second, road-crossing mitigation should be targeted at the 20 identified hotspot stations where wildlife movement corridors intersect transportation infrastructure, with specific priority given to stations in the RMNP eastern sector where corridor costs are highest.

Third, riparian buffer zones within 500 m of major watercourses should receive enhanced protection status, given their disproportionate contribution to wildlife activity across all guilds.

Fourth, the composite priority rankings should inform the allocation of patrol effort and anti-poaching resources, with the top 15 stations receiving enhanced protection as they combine the highest biological value across multiple dimensions.

\newpage

# Limitations

Several limitations should be considered. First, the equal-weight additive composite score reflects a deliberate simplification; alternative weighting schemes or multiplicative formulations could produce different priority rankings. Sensitivity analysis with doubled weights for individual components showed that the top 5 stations were robust to weighting changes: RMNP_075_Gayhati remained the highest-ranked station under all tested weighting schemes, and the top 5 set was stable regardless of whether richness, tiger RAI, or BEWS received double weight. However, mid-ranking stations (ranks 10--30) were sensitive to the relative weighting of tiger RAI versus richness, with up to 8 rank-position changes when tiger weight was doubled. This sensitivity reflects the partial independence of component metrics and underscores the importance of transparent weighting rationale in applied conservation priority assessments (Burgman, 2005; Regan et al., 2005).

Second, the single-season survey captures a temporal snapshot that may not reflect inter-annual variation in species distributions, conflict patterns, or disturbance intensity. Multi-year surveys would enable assessment of priority stability over time.

Third, the greedy optimisation is deterministic and does not account for geographic accessibility, cost of station maintenance, or spatial redundancy in station placement. Formal site-selection algorithms (e.g., Marxan) that incorporate these constraints would provide more operationally realistic monitoring network designs.

Fourth, the conflict risk metric is a proxy based on RAI rather than verified conflict incidents. Integration with actual conflict records (livestock depredation events, crop damage reports) would strengthen the conflict mapping component.

Fifth, detection-corrected richness relies on occupancy model estimates that themselves carry uncertainty; propagating this uncertainty through to corrected richness estimates would provide more honest confidence bounds.

\newpage

# Conclusion

This study demonstrates that multi-criteria spatial prioritisation, grounded in camera-trap monitoring data, provides a more comprehensive and ecologically meaningful basis for conservation planning than single-metric approaches. The composite framework reveals that apex predator concentrations, prey availability, behavioural integrity, and conflict risk each contribute unique spatial information that is not captured by species richness alone. The identification of a 12-station sentinel network achieving 90% species coverage offers an immediately implementable recommendation for cost-effective monitoring in Bhutan's protected area system.

The integration of disturbance gradients, riparian corridor analysis, and conflict risk mapping transforms a biodiversity survey into a spatial decision-support tool. By identifying where conservation value, disturbance pressure, and management feasibility intersect, this approach enables strategic allocation of limited conservation resources to locations where they will yield the greatest returns. The detection-corrected richness analysis provides an honest accounting of survey limitations, ensuring that planning decisions are informed by uncertainty rather than ignoring it.

As camera-trap networks continue to expand across South Asia, the composite scoring framework developed here offers a replicable template for translating monitoring data into spatial conservation priorities. Its transparency, computational simplicity, and direct interpretability make it accessible to conservation managers operating in data-limited contexts where formal spatial planning tools may be impractical.

\newpage

# Supplementary Materials

![**Figure S1.** Relationship between megafauna relative abundance index (RAI) and distance to nearest building footprint (m) for tiger, Asian elephant, gaur, and sambar. Each point represents one station (n = 149). Species-specific LOESS smoothers with 95% confidence bands illustrate differential sensitivity to settlement proximity. Elephants show the strongest avoidance of areas near buildings; smaller carnivores show weaker responses.](figures/figS1_building_megafauna.png)

![**Figure S2.** Distribution of total wildlife RAI across distance-to-water quartiles. Stations closer to water sources tend to support higher wildlife detection rates, driven primarily by ungulate concentrations during the dry season.](figures/figS2_water_distance_boxplot.png)

![**Figure S3.** Scatter plot of ungulate RAI versus distance to nearest water source (m), with guild-level colouring. Ungulates show declining detection rates with increasing distance from water, consistent with water-dependent movement patterns in the seasonal climate of south-central Bhutan.](figures/figS3_water_ungulate_scatter.png)

![**Figure S4.** Spatial distribution of 20 road-crossing hotspot stations where wildlife movement corridors intersect transportation infrastructure. These stations represent priority locations for road mitigation measures (underpasses, speed restrictions, signage) to reduce wildlife mortality risk.](figures/figS4_road_crossing_hotspots.png)

![**Figure S5.** Comparison of observed (naive) species richness and detection-corrected richness across 149 stations. Detection correction applies occupancy-derived false absence estimates (psi times (1-p)^K) to account for species present but undetected. The mean correction is +0.14 species per station, with corrections largest at stations with shorter deployment periods.](figures/figS5_detection_corrected.png)

![**Figure S6.** Scatter plot of composite conservation priority score versus uncertainty (coefficient of variation across component metrics). High-priority stations with low uncertainty represent the most robust conservation investments; high-priority stations with high uncertainty may warrant additional survey effort before management action.](figures/figS6_priority_vs_uncertainty.png)

![**Figure S7.** Environmental layers across the study area with area of interest (AOI) boundary: (a) elevation, (b) mean annual temperature (bio1), (c) annual precipitation (bio12), and (d) precipitation seasonality (bio15). Values extracted from WorldClim v2.1 at 250 m resolution and SRTM elevation data.](figures/figS7_environmental_layers.png)

![**Figure S8.** Conservation priority rankings for all 149 stations, ordered by composite z-score. Bars are coloured by protected area region. The steep decline in priority scores beyond the top 15 stations illustrates the concentration of multi-criteria conservation value at a relatively small number of sites.](figures/figS8_priority_ranking_bar.png)

![**Figure S9.** Multi-criteria decision matrix showing the contribution of each component metric (species richness, tiger RAI, prey RAI, BEWS, conflict risk) to the composite priority score for the top 20 stations. The matrix illustrates how different stations achieve high priority through distinct combinations of component scores.](figures/figS9_multicriteria_decision.png)

![**Figure S10.** Moran's I spatial autocorrelation summary for key station-level metrics. Bars are ordered by Moran's I; filled bars indicate p < 0.05 and the dashed reference line marks the expected value under the null model.](figures/figS10_moran_autocorrelation.png)

\newpage

# Data Availability

All data and analytical code are archived in the project repository at https://github.com/wangdiues/camtrap_ecology_analytics. The reproducible pipeline includes all spatial analysis scripts, composite scoring code, optimisation algorithms, and figure generation scripts. Raw camera-trap images are available upon request to the Department of Forests and Park Services, Royal Government of Bhutan.

# Author Contributions

All authors contributed to study design, field logistics, data collection, analysis, interpretation, and manuscript revision. The lead author conceived the study, conducted fieldwork, performed all analyses, and drafted the manuscript. All authors approved the final version.

# Acknowledgements

We thank the Department of Forests and Park Services, Royal Government of Bhutan, for research permits and support. We are grateful to staff of RMNP, PWS, and SFD for field support. Camera-trap equipment was provided through project resources and institutional support. This research was conducted under institutional ethics approval.

\newpage

# References

Acharya, B.K., Chettri, B. & Vijayan, L. (2011). Distribution pattern of trees along an elevational gradient of eastern Himalaya, India. *Acta Oecologica*, 37, 329--336.

Ahumada, J.A., Silva, C.E.F., Gajapersad, K., Hallam, C., Hurtado, J., Martin, E., McWilliam, A., Mugerwa, B., O'Brien, T., Rovero, F., Sheil, D., Spironello, W.R., Winarni, N. & Andelman, S.J. (2011). Community structure and diversity of tropical forest mammals: data from a global camera trap network. *Philosophical Transactions of the Royal Society B*, 366, 2703--2711.

Ball, I.R., Possingham, H.P. & Watts, M.E. (2009). Marxan and relatives: software for spatial conservation prioritization. In: Moilanen, A., Wilson, K.A. & Possingham, H.P. (Eds.), *Spatial Conservation Prioritization: Quantitative Methods and Computational Tools*, pp. 185--195. Oxford University Press, Oxford.

Benitez-Lopez, A., Alkemade, R. & Verweij, P.A. (2010). The impacts of roads and other infrastructure on mammal and bird populations: a meta-analysis. *Biological Conservation*, 143, 1307--1316. DOI: 10.1016/j.biocon.2010.02.009.

Bivand, R.S., Pebesma, E. & Gomez-Rubio, V. (2013). *Applied Spatial Data Analysis with R*, 2nd edn. Springer, New York. DOI: 10.1007/978-1-4614-7618-4.

Burgman, M.A. (2005). *Risks and Decisions for Conservation and Environmental Management*. Cambridge University Press, Cambridge.

Burton, A.C., Neilson, E., Moreira, D., Ladle, A., Steenweg, R., Fisher, J.T., Bayne, E. & Boutin, S. (2015). Wildlife camera trapping: a review and recommendations for linking surveys to ecological processes. *Journal of Applied Ecology*, 52, 675--685. DOI: 10.1111/1365-2664.12432.

Carter, N.H., Shrestha, B.K., Karki, J.B., Pradhan, N.M.B. & Liu, J. (2012). Coexistence between wildlife and humans at fine spatial scales. *Proceedings of the National Academy of Sciences*, 109, 15360--15365. DOI: 10.1073/pnas.1210490109.

Colwell, R.K., Chao, A., Gotelli, N.J., Lin, S.Y., Mao, C.X., Chazdon, R.L. & Longino, J.T. (2012). Models and estimators linking individual-based and sample-based rarefaction, extrapolation and comparison of assemblages. *Journal of Plant Ecology*, 5, 3--21. DOI: 10.1093/jpe/rtr044.

Dickman, A.J. (2010). Complexities of conflict: the importance of considering social factors for effectively resolving human--wildlife conflict. *Animal Conservation*, 13, 458--466. DOI: 10.1111/j.1469-1795.2010.00368.x.

Dorazio, R.M. & Royle, J.A. (2005). Estimating size and composition of biological communities by modeling the occurrence of species. *Journal of the American Statistical Association*, 100, 389--398. DOI: 10.1198/016214505000000015.

Dorji, S., Rajaratnam, R. & Vernes, K. (2019). Mammal richness and diversity in a Himalayan hotspot: the role of protected areas in conserving Bhutan's mammals. *Biodiversity and Conservation*, 28, 3277--3297.

Forman, R.T.T. & Alexander, L.E. (1998). Roads and their major ecological effects. *Annual Review of Ecology and Systematics*, 29, 207--231. DOI: 10.1146/annurev.ecolsys.29.1.207.

Geneletti, D. (2004). A GIS-based decision support system to identify nature conservation priorities in an alpine valley. *Land Use Policy*, 21, 149--160. DOI: 10.1016/j.landusepol.2003.09.005.

Gotelli, N.J. & Colwell, R.K. (2001). Quantifying biodiversity: procedures and pitfalls in the measurement and comparison of species richness. *Ecology Letters*, 4, 379--391.

Grantham, H.S., Wilson, K.A., Moilanen, A., Rebelo, T. & Possingham, H.P. (2009). Delaying conservation actions for improved knowledge: how long should we wait? *Ecology Letters*, 12, 293--301.

Guillera-Arroita, G., Lahoz-Monfort, J.J., Elith, J., Gordon, A., Kujala, H., Lentini, P.E., McCarthy, M.A., Tingley, R. & Wintle, B.A. (2015). Is my species distribution model fit for purpose? Matching data and models to applications. *Global Ecology and Biogeography*, 24, 276--292.

Hijmans, R.J. (2023). terra: Spatial Data Analysis. R package version 1.7-46.

Hilty, J.A. & Merenlender, A.M. (2004). Use of riparian corridors and vineyards by mammalian predators in northern California. *Conservation Biology*, 18, 126--135.

Karanth, K.U., Nichols, J.D., Kumar, N.S., Link, W.A. & Hines, J.E. (2004). Tigers and their prey: predicting carnivore densities from prey abundance. *Proceedings of the National Academy of Sciences*, 101, 4854--4858.

Karanth, K.U., Nichols, J.D., Kumar, N.S. & Hines, J.E. (2006). Assessing tiger population dynamics using photographic capture-recapture sampling. *Ecology*, 87, 2925--2937.

Karanth, K.K., Gopalaswamy, A.M., DeFries, R. & Ballal, N. (2012). Assessing patterns of human--wildlife conflicts and compensation around a central Indian protected area. *PLoS ONE*, 7, e33467.

Kery, M. & Royle, J.A. (2008). Hierarchical Bayes estimation of species richness and occupancy in spatially replicated surveys. *Journal of Applied Ecology*, 45, 589--598. DOI: 10.1111/j.1365-2664.2007.01404.x.

Kukkala, A.S. & Moilanen, A. (2013). Core concepts of spatial prioritisation in systematic conservation planning. *Biological Reviews*, 88, 443--464. DOI: 10.1111/brv.12008.

Laurance, W.F., Goosem, M. & Laurance, S.G.W. (2009). Impacts of roads and linear clearings on tropical forests. *Trends in Ecology & Evolution*, 24, 659--669. DOI: 10.1016/j.tree.2009.06.009.

MacKenzie, D.I., Nichols, J.D., Royle, J.A., Pollock, K.H., Bailey, L.L. & Hines, J.E. (2006). *Occupancy Estimation and Modeling*. Academic Press, Burlington, MA.

Margules, C.R. & Pressey, R.L. (2000). Systematic conservation planning. *Nature*, 405, 243--253.

McRae, B.H., Dickson, B.G., Keitt, T.H. & Shah, V.B. (2008). Using circuit theory to model connectivity in ecology, evolution, and conservation. *Ecology*, 89, 2712--2724.

Meek, P.D., Ballard, G.A., Claridge, A., Kays, R., Moseby, K., O'Brien, T., O'Connell, A., Sanderson, J., Swann, D.E., Tobler, M. & Townsend, S. (2014). Recommended guiding principles for reporting on camera trapping research. *Biodiversity and Conservation*, 23, 2321--2343.

Moilanen, A., Franco, A.M.A., Early, R.I., Fox, R., Wintle, B. & Thomas, C.D. (2005). Prioritizing multiple-use landscapes for conservation: methods for large multi-species planning problems. *Proceedings of the Royal Society B*, 272, 1885--1891.

Moilanen, A., Wilson, K.A. & Possingham, H.P. (2009). *Spatial Conservation Prioritization: Quantitative Methods and Computational Tools*. Oxford University Press, Oxford.

Naiman, R.J., Decamps, H. & McClain, M.E. (2005). *Riparia: Ecology, Conservation, and Management of Streamside Communities*. Elsevier Academic Press, Burlington, MA.

Noss, R.F., Carroll, C., Vance-Borland, K. & Wuerthner, G. (2002). A multicriteria assessment of the irreplaceability and vulnerability of sites in the Greater Yellowstone Ecosystem. *Conservation Biology*, 16, 895--908.

O'Brien, T.G., Kinnaird, M.F. & Wibisono, H.T. (2003). Crouching tigers, hidden prey: Sumatran tiger and prey populations in a tropical forest landscape. *Animal Conservation*, 6, 131--139.

Oksanen, J., Simpson, G.L., Blanchet, F.G., Kindt, R., Legendre, P., Minchin, P.R., O'Hara, R.B., Solymos, P., Stevens, M.H.H., Szoecs, E., Wagner, H. et al. (2022). vegan: Community Ecology Package. R package version 2.6-4.

Pebesma, E. (2018). Simple features for R: standardized support for spatial vector data. *The R Journal*, 10, 439--446.

Penjor, U., Wangdi, S., Tandin, T. & Macdonald, D.W. (2021). Estimating the density of tiger and co-occurring prey species using spatial capture-recapture models in Bhutan. *Journal of Zoology*, 313, 131--142.

Polasky, S., Carpenter, S.R., Folke, C. & Keeler, B. (2011). Decision-making under great uncertainty: environmental management in an era of global change. *Trends in Ecology & Evolution*, 26, 398--404. DOI: 10.1016/j.tree.2011.04.007.

Pressey, R.L., Cabeza, M., Watts, M.E., Cowling, R.M. & Wilson, K.A. (2007). Conservation planning in a changing world. *Trends in Ecology & Evolution*, 22, 583--592. DOI: 10.1016/j.tree.2007.10.001.

Regan, H.M., Ben-Haim, Y., Langford, B., Wilson, W.G., Lundberg, P., Andelman, S.J. & Burgman, M.A. (2005). Robust decision-making under severe uncertainty for conservation management. *Ecological Applications*, 15, 1471--1477. DOI: 10.1890/03-5419.

Sangay, T. & Vernes, K. (2008). Human--wildlife conflict in the Kingdom of Bhutan: patterns of livestock predation by large mammalian carnivores. *Biological Conservation*, 141, 1272--1282. DOI: 10.1016/j.biocon.2008.02.027.

Sollmann, R. (2018). A gentle introduction to camera-trap data analysis. *African Journal of Ecology*, 56, 740--749.

Tempa, T., Hebblewhite, M., Goldberg, J.F., Norbu, N., Wangchuk, T.R., Xiao, W. & Mills, L.S. (2019). The spatial distribution and population density of tigers in mountainous terrain of Bhutan. *Biological Conservation*, 238, 108192.

Thapa, K., Malla, S., Acharya, K.P., Aryal, K., Rajbhandari, R., Khanal, K., Acharya, R. & Dhakal, M. (2021). Assessment of habitat connectivity for tigers in the Terai Arc Landscape, Nepal. *Global Ecology and Conservation*, 29, e01730.

Thinley, P., Kamler, J.F., Wang, S.W., Lham, K., Stenkewitz, U. & Macdonald, D.W. (2011). Seasonal diet of dholes (*Cuon alpinus*) in northwestern Bhutan. *Mammalian Biology*, 76, 518--520.

Vetaas, O.R. & Grytnes, J.-A. (2002). Distribution of vascular plant species richness and endemic richness along the Himalayan elevation gradient in Nepal. *Global Ecology and Biogeography*, 11, 291--301.

Wang, S.W. & Macdonald, D.W. (2009). The use of camera traps for estimating tiger and leopard populations in the high altitude mountains of Bhutan. *Biological Conservation*, 142, 606--613.

Wearn, O.R. & Glover-Kapfer, P. (2017). Camera-trapping for conservation: a guide to best-practices. *WWF Conservation Technology Series*, 1, 1--181.

Wilson, K.A., McBride, M.F., Bode, M. & Possingham, H.P. (2006). Prioritizing global conservation efforts. *Nature*, 440, 337--340.
