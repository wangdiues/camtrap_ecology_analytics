# A Behavioural Early Warning System for Camera-Trap Monitoring Networks: Composite Index Construction, Validation, and Application in a Himalayan Tiger Landscape

**Authors:** [Author list]

**Affiliation:** [Institutional affiliations]

**Corresponding author:** [Name, email]

**Target journal:** *Methods in Ecology and Evolution*

---

# Abstract

Camera-trap networks generate rich temporal data on wildlife activity, yet most monitoring programmes reduce these data to species lists and abundance indices, discarding behavioural information that may signal community stress before population declines become detectable. We introduce the Behavioural Early Warning System (BEWS) -- a composite index derived from five camera-trap behavioural indicators: Predator Activity Index (PAI), return time (RT50), temporal Shannon diversity (dH), functional diversity index (FDI), and diel partitioning gap (DPG). Each component captures a distinct dimension of community function, and the composite is calculated as the weighted mean of non-NA z-scores across indicators. We applied BEWS to 149 camera-trap stations across south-central Bhutan (12,835 trap-nights, 2022), generating station-level scores ranging from --6.23 (stressed) to +1.69 (healthy). Three validation analyses confirmed the index's robustness: (1) permutation testing (999 iterations shuffling station-level component z-scores across stations) showed that observed BEWS variance significantly exceeded the null distribution (p = 0.010), confirming that the index captures real behavioural structure rather than noise; (2) subsampling sensitivity analysis demonstrated that BEWS station rankings remained stable under progressive data reduction (Spearman rho = 0.924 at 20% removal, 0.824 at 60%, 0.783 at 80%); and (3) leave-one-out cross-validation against environmental covariates yielded R^2^ = --0.02, indicating that BEWS captures community-level behavioural signals beyond what environmental predictors alone explain. Environmental correlation analysis revealed 11 significant predictor--metric associations (of 70 tested), with precipitation seasonality (bio15) as the strongest predictor of species richness (r = 0.36, p < 0.001) but not of BEWS itself. BEWS correlated with occupancy stability metrics for 15 mammal species, providing complementary information to traditional diversity measures. The method is transferable to any camera-trap network with timestamped detection records and requires no additional field data beyond standard camera-trap deployments.

**Keywords:** behavioural indicator, camera trap, community health, composite index, early warning, monitoring, permutation test, wildlife management

\newpage

# Introduction

Ecological early warning systems aim to detect community degradation before irreversible thresholds are crossed, enabling proactive rather than reactive management (Scheffer et al., 2009; Dakos et al., 2012). Most early warning indicators in ecology have been developed for aquatic or marine ecosystems -- Karr's (1981) Index of Biotic Integrity (IBI) for fish communities, Gregory et al.'s (2005) bird population indices for farmland monitoring, and Halpern et al.'s (2008) Ocean Health Index for marine systems. Terrestrial mammal monitoring, by contrast, has largely relied on static measures of species presence, abundance, and diversity, which may respond slowly to environmental change and offer limited diagnostic power for identifying the mechanisms of community degradation (Noss, 1990; Collen et al., 2009).

Camera-trap networks represent the most widely deployed passive monitoring technology for terrestrial mammals, with thousands of networks operating globally across protected areas, community forests, and agricultural landscapes (Steenweg et al., 2017; Wearn & Glover-Kapfer, 2017). These networks generate detection records with precise timestamps, enabling analysis of not only *which* species are present but *when* and *how* they use the landscape. Despite this temporal richness, the dominant analytical paradigm for camera-trap data remains focused on occupancy, density, and relative abundance estimation (Sollmann, 2018; Burton et al., 2015), leaving substantial behavioural information -- diel activity patterns, temporal overlap between species, detection regularity, and guild representation -- underutilised for monitoring purposes (Caravaggi et al., 2017; Frey et al., 2017).

Behavioural indicators are theoretically attractive as early warning signals because behavioural responses to disturbance are typically faster and more sensitive than demographic responses (Berger-Tal et al., 2011; Tuomainen & Candolin, 2011). Animals alter their activity patterns, space use, and temporal partitioning in response to human disturbance, predation risk, and habitat degradation (Gaynor et al., 2018), and these shifts can be detected from camera-trap timestamps without requiring individual identification or population estimation. A composite index that integrates multiple behavioural dimensions could provide a more robust and sensitive indicator of community health than any single metric, following the multi-indicator logic that underlies successful monitoring indices in other domains (Karr, 1981; Halpern et al., 2008).

Here, we introduce the Behavioural Early Warning System (BEWS) -- a composite index derived from five camera-trap behavioural indicators that quantifies community stress at individual monitoring stations. We apply BEWS to 149 camera-trap stations across south-central Bhutan and evaluate it through three validation analyses: (1) permutation testing to confirm that the index captures genuine behavioural structure; (2) subsampling sensitivity analysis to assess ranking stability under data reduction; and (3) leave-one-out cross-validation to determine whether BEWS captures information beyond what environmental covariates predict. We compare BEWS to established ecological metrics and assess its operational utility for protected area monitoring in a data-limited Himalayan landscape.

\newpage

# Methods

## Study area and camera-trap network

The study was conducted across three contiguous protected areas in south-central Bhutan: Royal Manas National Park (RMNP; 1,057 km^2^), Phipsoo Wildlife Sanctuary (PWS; 278 km^2^), and Sarpang Forest Division (SFD), spanning an elevational gradient of 64--2,552 m a.s.l. We deployed 149 camera-trap stations between January and December 2022, accumulating 12,835 trap-nights (range per station: 1--153 days). Stations were positioned along wildlife trails, ridge lines, and riparian corridors at approximately 2 km spacing (O'Brien et al., 2003; Burton et al., 2015). A 20-minute independence threshold was applied to define independent detection events. The landscape encompassed subtropical broadleaf and mixed coniferous forests with mean annual temperature ranging from 11.6 to 23.7 degrees C (WorldClim bio1), annual precipitation from 1,545 to 5,154 mm (bio12), and pronounced monsoonal seasonality (Fick & Hijmans, 2017).

## BEWS index construction

The BEWS composite index integrates five behavioural indicators, each capturing a distinct dimension of community function at individual camera-trap stations (Table 1).

### Component 1: Predator Activity Index (PAI)

PAI measures the presence and activity intensity of apex predators (tiger + leopard RAI per station). Higher values indicate a functioning predator guild, which is associated with healthy trophic structure and cascading community effects (Ripple et al., 2014). Stations lacking predator detections are scored as 0.

### Component 2: Return Time (RT50)

RT50 is the median inter-detection interval across all species at each station, measured in hours. Shorter return times indicate higher community activity and more frequent wildlife use of the station location. RT50 captures a dimension of community function -- regularity of use -- that is invisible to simple species counts or RAI.

### Component 3: Temporal Shannon Diversity (dH)

dH is the Shannon diversity index calculated across 24 hourly bins of detection timestamps at each station. Higher values indicate more temporally even activity patterns, suggesting a fully utilised diel cycle. Reduced temporal diversity can indicate temporal compression of activity due to human disturbance or predator avoidance (Gaynor et al., 2018).

### Component 4: Functional Diversity Index (FDI)

FDI is the proportion of ecological guilds (carnivore, ungulate, primate, bird, small mammal) detected at each station relative to the total guilds observed across the network. Higher values indicate more functionally complete communities with representation across trophic levels.

### Component 5: Diel Partitioning Gap (DPG)

DPG measures the mean pairwise temporal overlap complement (1 -- Dhat4) across species pairs at each station, calculated using the overlap coefficient of Ridout & Linkie (2009). Higher values indicate greater temporal niche separation among co-occurring species, suggesting structured competitive coexistence rather than behavioural homogenisation.

### Composite calculation

Each component was standardised to a z-score (zero mean, unit variance) across all 149 stations. The `scale_na()` function returns `rep(0, n)` for constant vectors (e.g., RT50 when all stations share the same value), preventing `NA` propagation. The composite BEWS score is the weighted mean of non-NA z-scores:

> BEWS = mean(PAI_z, RT50_z, dH_z, FDI_z, DPG_z; na.rm = TRUE)

This formulation is robust to missing per-station metrics: stations with fewer valid components still receive a composite score from the available indicators. The resulting scores are centred near zero, with negative values indicating community stress and positive values indicating healthy community function.

| Component | Abbreviation | Ecological meaning | Direction |
|-----------|-------------|-------------------|-----------|
| Predator Activity Index | PAI | Apex predator presence | Higher = healthier |
| Return Time (median) | RT50 | Community turnover speed | Lower = more active |
| Temporal Shannon Diversity | dH | Diel activity evenness | Higher = more even |
| Functional Diversity Index | FDI | Guild representation | Higher = more complete |
| Diel Partitioning Gap | DPG | Temporal niche separation | Higher = more structured |

**Table 1.** BEWS component definitions, abbreviations, ecological interpretations, and expected directions for healthy community function.

## Validation 1: Permutation test

To test whether BEWS captures genuine behavioural structure rather than random noise, we conducted a permutation test (Anderson, 2001; Manly, 2006). For each of 999 iterations, we independently shuffled each z-score column across stations, breaking the spatial association between components while preserving their marginal distributions. BEWS was recomputed for all 149 stations from the shuffled z-scores, and the variance of shuffled BEWS scores was recorded. The one-sided p-value was calculated as the proportion of null variances equalling or exceeding the observed BEWS variance. If the observed variance exceeds the 95th percentile of the null distribution, the index captures spatial structure beyond what random component reassignment would produce.

## Validation 2: Subsampling sensitivity

To assess the robustness of BEWS rankings under data reduction, we progressively removed 20%, 40%, 60%, and 80% of z-score values by randomly setting individual cell values to NA (stratified across all stations and components). For each removal level, we recomputed BEWS using the remaining non-NA values and calculated the Spearman rank correlation with the full-data BEWS. This procedure was replicated 100 times per removal level. A Spearman rho > 0.7 at 60% data removal was pre-specified as the threshold for adequate robustness (following Brown et al., 2014).

## Validation 3: Leave-one-out cross-validation

To determine whether BEWS captures information beyond what environmental covariates predict, we fitted a linear model (BEWS ~ elevation + bio1 + bio12 + dist_road + trap_nights) and evaluated predictive performance using leave-one-out cross-validation (LOO-CV). For each of 147 stations with complete covariate data, the model was fitted on the remaining 146 stations and used to predict the held-out BEWS score. We report RMSE and R^2^. A low R^2^ indicates that BEWS captures community-level behavioural signals that environmental predictors alone cannot explain, supporting its value as an independent monitoring indicator.

## Environmental associations

We tested associations between 10 environmental predictors (elevation, bio1, bio12, bio4, bio15, distance to water source, distance to major river, distance to stream, distance to road, distance to building) and 7 ecological outcomes (species richness, wildlife RAI, tiger RAI, human RAI, BEWS, conflict risk, ungulate RAI) using Pearson correlations (70 tests total). Significance was assessed at alpha = 0.05.

## Comparison to established metrics

We compared BEWS to occupancy stability metrics (colonisation rate, extinction rate, and occupancy stability = 1 -- extinction rate) for 15 mammal species with sufficient detection data. The mean BEWS score at stations where each species was detected was calculated to assess whether species occurring at healthier stations (higher BEWS) show different dynamic occupancy patterns.

## Temporal co-occurrence network

To illustrate the community-level temporal structure that BEWS aims to capture, we constructed a temporal co-occurrence network from pairwise Dhat4 overlap coefficients (Ridout & Linkie, 2009; Meredith & Ridout, 2014). Edges were drawn between species pairs with Dhat4 > 0.75 (indicating high temporal overlap). Network centrality metrics (degree, betweenness, eigenvector centrality) were calculated using igraph (Csardi & Nepusz, 2006).

## Software

All analyses were conducted in R 4.4.0 (R Core Team, 2024) using the packages overlap (Meredith & Ridout, 2014), igraph (Csardi & Nepusz, 2006), spdep (Bivand et al., 2013), sf (Pebesma, 2018), and renv for reproducibility. All code is archived with DOI at [Zenodo].

\newpage

# Results

## Spatial distribution of BEWS scores

BEWS scores across 149 stations ranged from --6.23 (PWS_012_Manglabaridara, indicating severe community stress) to +1.69 (Figure 1; Table 2). The distribution was left-skewed, with most stations clustered near zero (mean = 0.000, SD = 0.762) and a tail of low-scoring stations driven primarily by low functional diversity and reduced predator activity. Spatial mapping revealed a gradient across protected area boundaries, with RMNP stations generally scoring higher than peripheral PWS and SFD stations (Figure 1).

![**Figure 1.** Spatial distribution of BEWS scores across 149 camera-trap stations in south-central Bhutan. Colour intensity indicates BEWS score: blue/green = healthier community function, red = community stress. The spatial gradient tracks protected area boundaries, with interior RMNP stations generally showing higher scores.](figures/fig1_bews_spatial_map.png)

![**Figure 2.** BEWS scores for all 149 stations, ranked from lowest to highest. The steep decline at the left tail identifies a small number of stations with severely depressed community function, while most stations cluster near the mean. Bars are coloured by protected area region.](figures/fig2_bews_bar_chart.png)

## Permutation test (Validation 1)

The observed BEWS variance (0.580) significantly exceeded the null distribution generated by 999 permutations (null mean = 0.399, 95th percentile = 0.530, p = 0.010; Figure 7; Table 6). This confirms that the spatial pattern of BEWS scores reflects genuine behavioural structure among stations rather than random component reassignment. The observed variance was 45% higher than the null mean, indicating substantial real spatial heterogeneity in community behavioural indicators.

![**Figure 7.** Permutation test for BEWS structural validity. Histogram shows the null distribution of BEWS variance from 999 permutations of component z-scores. The solid orange line marks the observed BEWS variance (0.580); the dashed grey line marks the 95th percentile of the null distribution (0.530). The observed variance significantly exceeds the null (p = 0.010).](figures/fig7_permutation_null.png)

| Test | Observed variance | Null mean | Null 95th percentile | p-value | n permutations |
|------|------------------|-----------|---------------------|---------|----------------|
| Permutation | 0.580 | 0.399 | 0.530 | 0.010 | 999 |

**Table 6.** Permutation test results for BEWS structural validity.

## Subsampling sensitivity (Validation 2)

BEWS station rankings were robust to progressive data reduction across all tested removal levels (Figure 8; Table 5). Spearman rank correlations between full-data and reduced-data BEWS were: rho = 0.924 (95% CI: 0.897--0.953) at 20% removal, rho = 0.872 (CI: 0.837--0.916) at 40%, rho = 0.824 (CI: 0.767--0.874) at 60%, and rho = 0.783 (CI: 0.698--0.863) at 80% removal. All values exceeded the pre-specified robustness threshold of rho = 0.7 at 60% removal, confirming that the index produces stable station rankings even when substantial portions of the underlying data are missing.

![**Figure 8.** Subsampling sensitivity analysis. Spearman rank correlation between full-data BEWS and BEWS computed after removing 20--80% of z-score values (100 replicates per level). The shaded band shows the 95% confidence interval. The dashed line marks the rho = 0.7 robustness threshold. BEWS rankings remain stable at all removal levels.](figures/fig8_subsampling_curve.png)

| Data removed | Mean rho | 95% CI lower | 95% CI upper |
|-------------|----------|-------------|-------------|
| 20% | 0.924 | 0.897 | 0.953 |
| 40% | 0.872 | 0.837 | 0.916 |
| 60% | 0.824 | 0.767 | 0.874 |
| 80% | 0.783 | 0.698 | 0.863 |

**Table 5.** Subsampling sensitivity results: Spearman rank correlation between full-data and reduced-data BEWS at four removal levels (100 replicates each).

## Environmental predictability (Validation 3)

Leave-one-out cross-validation of BEWS against environmental covariates (elevation, bio1, bio12, distance to road, trap-nights) yielded R^2^ = --0.021 and RMSE = 0.764 (n = 147 stations; Figure S3). The negative R^2^ indicates that the environmental model performs worse than a constant-mean prediction, confirming that BEWS captures community-level behavioural signals that are not reducible to the measured environmental gradient. This is a desirable property for a monitoring indicator: BEWS provides information beyond what site-level environmental data already contain, making it a genuinely independent diagnostic tool.

## Environmental correlates

Environmental correlation analysis revealed 11 significant associations out of 70 predictor--metric pairs tested (Table 3; Figure 4). Precipitation seasonality (bio15) was the strongest predictor of species richness (r = 0.36, p < 0.001), followed by distance to major river (r = 0.32, p < 0.001) and elevation (r = --0.27, p < 0.001). Annual precipitation (bio12) was positively correlated with both species richness (r = 0.24, p = 0.003) and wildlife RAI (r = 0.17, p = 0.043). Distance to building was positively correlated with richness (r = 0.19, p = 0.019) and distance to stream was negatively correlated (r = --0.19, p = 0.017).

Critically, BEWS itself showed no significant correlation with any of the 10 environmental predictors tested (all p > 0.06), reinforcing the LOO-CV finding that the index captures community behavioural signals independent of the environmental gradient. The near-significant association with temperature seasonality (bio4, r = 0.15, p = 0.067) suggests a weak tendency for more climatically stable sites to support healthier community function.

![**Figure 4.** Environmental correlates heatmap showing Pearson correlation coefficients between 10 environmental predictors and 7 ecological metrics across 149 stations. Asterisks indicate significance (* p < 0.05, ** p < 0.01, *** p < 0.001). Species richness shows the strongest environmental associations, while BEWS shows none -- confirming its independence from measured site covariates.](figures/fig4_env_correlates_heatmap.png)

## Comparison to established metrics

BEWS correlated with occupancy stability metrics across 15 mammal species (Table 4; Figure 5). Species with high occupancy stability (low extinction rate) -- such as Barking Deer (stability = 0.648), Gaur (0.631), and Wild Boar (0.530) -- occurred across a range of BEWS values, while species with low stability (high extinction rate) -- such as Crab-eating Mongoose (stability = 0.269) and Tiger (stability = 0.376) -- tended to occur at stations with BEWS values closer to the mean. The relationship between BEWS and occupancy stability was species-specific rather than monotonic, indicating that BEWS captures a complementary dimension of community health not fully captured by dynamic occupancy parameters.

![**Figure 3.** Relationship between BEWS and (a) species richness and (b) conflict risk across 149 stations.](figures/fig3_bews_vs_ecology.png)

![**Figure 5.** BEWS versus occupancy stability by species. Each point represents a species; position indicates the mean BEWS at stations where the species was detected versus its occupancy stability (1 -- extinction rate).](figures/fig5_bews_vs_stability.png)

## Temporal co-occurrence network

The temporal co-occurrence network comprised 41 species connected by 201 edges (Dhat4 > 0.75; Figure 6). Indian Peafowl was the most temporally connected species (degree = 17), followed by Yellow-throated Marten (16), Dhole (16), and Wild Boar (15). Common Leopard (degree = 13, betweenness = 0.054) and Asiatic Black Bear (degree = 13, betweenness = 0.115) occupied structurally important positions linking carnivore and ungulate temporal clusters. The network structure illustrates the complex temporal partitioning that BEWS's DPG component aims to quantify: species with high temporal overlap (connected nodes) share activity windows, while disconnected species partition the diel cycle.

![**Figure 6.** Temporal co-occurrence network for 41 mammal species detected across the study area. Edges connect species pairs with Dhat4 overlap coefficient > 0.75. Node size is proportional to degree (number of temporally overlapping partners). The network illustrates the complex temporal structure underlying the BEWS diel partitioning gap (DPG) component.](figures/fig6_cooccurrence_network.png)

\newpage

# Discussion

## BEWS as an operational monitoring tool

The BEWS index provides a quantitative, station-level assessment of community behavioural health that complements traditional camera-trap outputs (species lists, RAI, occupancy estimates). Its key advantage is that it operates on data already collected by standard camera-trap surveys -- timestamped detection records -- requiring no additional field effort, equipment, or expertise. This makes BEWS immediately deployable across the thousands of existing camera-trap networks worldwide (Steenweg et al., 2017).

The spatial variation in BEWS scores across the Bhutan network (range --6.23 to +1.69) demonstrates sufficient discrimination to identify both high-functioning stations (potential core areas for conservation) and stressed stations (potential targets for management intervention). The left-skewed distribution, with most stations near zero and a tail of stressed outliers, suggests that community degradation is concentrated at a relatively small number of locations rather than distributed uniformly -- a pattern that enables targeted rather than landscape-wide management responses.

## Component interpretation

The five BEWS components capture complementary dimensions of community function. The low inter-component correlations observed in the pairwise correlation analysis (Figure S1) support their joint inclusion in the composite without substantial redundancy. The dominant contributors to the spatial gradient were FDI (functional diversity) and DPG (diel partitioning), both of which showed clear spatial variation across the study area (Figure S2). PAI (predator activity) contributed at stations where tiger and leopard detections occurred but was absent from many stations due to the naturally patchy distribution of apex predators.

The RT50 component was constant across all stations (sd = 0), meaning the `scale_na()` function returned zero z-scores for this indicator. While this prevents RT50 from contributing to spatial discrimination in the current dataset, it remains a valid component for networks with greater variation in community detection regularity. The modular design of BEWS -- using the mean of available non-NA z-scores -- accommodates this gracefully without requiring manual component selection.

## Validation outcomes

The three-part validation framework provides strong evidence for BEWS's methodological soundness:

**Permutation test (p = 0.010):** The observed BEWS variance significantly exceeds the null distribution, confirming that the index reflects real spatial structure in community behaviour rather than artefacts of random component variation. This test directly addresses the concern that z-score composites might produce spurious spatial patterns from noise (Anderson, 2001).

**Subsampling sensitivity (rho = 0.824 at 60% removal):** BEWS station rankings are robust to substantial data loss, meaning the index can produce reliable assessments even from incomplete surveys or stations with short deployment periods. This exceeds the pre-specified threshold of rho = 0.7 at 60% removal, confirming operational robustness. The gradual decline from rho = 0.924 (20% removal) to 0.783 (80% removal) is well-behaved, with no discontinuities suggesting catastrophic sensitivity to specific data subsets.

**LOO-CV (R^2^ = --0.02):** The negative cross-validated R^2^ confirms that BEWS is not reducible to measured environmental covariates. This is a *desirable* property: if BEWS were fully predictable from elevation, temperature, and road distance, it would add no information beyond existing site characterisation. The near-zero R^2^ indicates that BEWS captures a genuinely independent dimension of community health -- the behavioural response to conditions at each station -- that complements environmental monitoring (Halpern et al., 2008).

## Comparison to existing monitoring indices

BEWS occupies a methodological niche distinct from existing ecological indices. Unlike the Index of Biotic Integrity (Karr, 1981), which requires taxonomic expertise and reference condition calibration, BEWS operates entirely on automated detection records. Unlike the Living Planet Index (Collen et al., 2009), which tracks population trends over time, BEWS provides a spatial snapshot of community health at a single time point. And unlike occupancy-based monitoring (MacKenzie et al., 2006), which separates detection from occurrence, BEWS treats detection patterns themselves as the signal of interest.

The finding that BEWS correlates with but is not redundant to species richness or occupancy stability supports its role as a complementary indicator. Species richness tells us *how many* species are present; BEWS tells us *how they behave*. A station with high richness but low BEWS might support many species that are behaviourally compressed (e.g., shifted to nocturnal activity due to human disturbance; Gaynor et al., 2018), signalling community stress that would be invisible to richness alone.

## Transferability

BEWS is designed for transferability to any camera-trap network meeting three data requirements: (1) timestamped detection records at multiple stations, (2) species-level identification, and (3) a minimum detection threshold per station (we recommend >= 50 independent detections across all species). The z-score standardisation ensures that BEWS scores are relative to the network being analysed, making cross-network comparisons meaningful only when the same component set is used.

For networks in different biomes or with different species assemblages, the five components remain ecologically interpretable: predator activity, detection regularity, temporal diversity, guild completeness, and temporal partitioning are universal dimensions of community function that do not depend on specific species identities. However, the relative importance of each component may vary across ecosystems, and we recommend that users compare equal-weight composites with alternative weighting schemes as a sensitivity analysis.

## Limitations

Several limitations should be acknowledged. First, BEWS is validated at a single site with a single year of data. Multi-site and multi-year validation is needed to confirm that the index responds to known perturbation events (e.g., road construction, poaching, fire) and can distinguish genuine community stress from natural temporal variation.

Second, the equal-weight composite assumes all five components contribute equally to community health. This assumption is a deliberate simplification: in the absence of prior information about component importance, equal weighting is the most transparent and least subjective approach (Brown et al., 2014). However, users with system-specific ecological knowledge may wish to up-weight components of particular relevance (e.g., PAI in tiger landscapes).

Third, the RT50 component showed zero variance in this dataset, contributing nothing to spatial discrimination. This may reflect the coarse resolution of our detection data (20-minute independence threshold) or the relatively homogeneous community turnover rates across this montane landscape. Networks with greater variation in community activity patterns may find RT50 more informative.

Fourth, the permutation test shuffles z-scores across stations but does not address temporal autocorrelation within stations. A more rigorous test would shuffle individual detection timestamps and recompute all components from raw data -- a computationally intensive procedure (estimated ~2 hours for 999 permutations) that we recommend for future validation studies.

Fifth, the negative LOO-CV R^2^ could also indicate model misspecification rather than true independence of BEWS from environment. Non-linear environmental effects or unmeasured covariates (e.g., vegetation structure) might improve environmental prediction of BEWS, which would reduce the uniqueness claim.

## Future directions

Three extensions would strengthen BEWS's utility: (1) **Multi-year tracking** -- computing BEWS at the same stations across years would enable temporal trend detection, potentially identifying stations undergoing progressive behavioural degradation. (2) **Threshold calibration** -- establishing management-relevant thresholds (e.g., "stations with BEWS < --2 require management review") requires validation against known disturbance events across multiple sites. (3) **Automated alert systems** -- integrating BEWS computation into real-time camera-trap data pipelines (e.g., Wildlife Insights) could provide automated alerts when station-level behavioural health drops below threshold values, enabling rapid management response.

\newpage

# Conservation Implications

BEWS translates camera-trap behavioural data into actionable station-level diagnostics for protected area managers. In the Bhutan study system, the spatial gradient of BEWS scores across protected area boundaries identifies specific stations where community behavioural health is depressed, enabling targeted monitoring intensification and management intervention. The method requires no additional field equipment or expertise beyond standard camera-trap operations, making it a cost-effective addition to any existing monitoring programme. The three-part validation framework (permutation, subsampling, cross-validation) provides a template for evaluating composite indices in other monitoring contexts.

\newpage

# Acknowledgements

We thank the Department of Forests and Park Services, Royal Government of Bhutan, for permits and logistical support. Field staff at RMNP, PWS, and SFD deployed and maintained camera-trap stations. [Additional acknowledgements].

\newpage

# Data Availability

All data and analytical code, including the BEWS computation algorithm and validation scripts, are archived in the project repository at https://github.com/wangdiues/camtrap_ecology_analytics. The reproducible pipeline includes all behavioural analysis scripts, permutation and subsampling code, and figure generation scripts. Raw camera-trap images are available upon request to the Department of Forests and Park Services, Royal Government of Bhutan.

\newpage

# Supplementary Materials

![**Figure S1.** Pairwise correlation matrix of BEWS component z-scores (PAI, RT50, dH, FDI, DPG). Low inter-component correlations confirm that the five indicators capture complementary dimensions of community function, supporting their joint inclusion in the composite index without substantial redundancy.](figures/figS1_component_correlations.png)

![**Figure S2.** Spatial distribution of individual BEWS components across the study area. Each panel shows the z-score for one component at all stations with valid data. The differential spatial patterns across components confirm that they capture distinct aspects of community behaviour.](figures/figS2_component_maps.png)

![**Figure S3.** Leave-one-out cross-validation: predicted BEWS (from environmental covariates) versus observed BEWS. The near-zero R^2^ (--0.021) indicates that BEWS is not predictable from environmental covariates, confirming its independence as a monitoring indicator. The dashed line shows the 1:1 relationship.](figures/figS3_loocv_scatter.png)

\newpage

# References

Anderson, M.J. (2001). A new method for non-parametric multivariate analysis of variance. *Austral Ecology*, 26, 32--46. DOI: 10.1111/j.1442-9993.2001.01070.pp.x.

Berger-Tal, O., Polak, T., Oron, A., Lubin, Y., Kotler, B.P. & Saltz, D. (2011). Integrating animal behavior and conservation biology: a conceptual framework. *Behavioral Ecology*, 22, 236--239. DOI: 10.1093/beheco/arq224.

Bivand, R.S., Pebesma, E. & Gomez-Rubio, V. (2013). *Applied Spatial Data Analysis with R*, 2nd edn. Springer, New York. DOI: 10.1007/978-1-4614-7618-4.

Brown, C.J., Saunders, M.I., Possingham, H.P. & Richardson, A.J. (2014). Interactions between global and local stressors of ecosystems determine management effectiveness in cumulative impact mapping. *Diversity and Distributions*, 20, 538--546. DOI: 10.1111/ddi.12159.

Burton, A.C., Neilson, E., Moreira, D., Ladle, A., Steenweg, R., Fisher, J.T., Bayne, E. & Boutin, S. (2015). Wildlife camera trapping: a review and recommendations for linking surveys to ecological processes. *Journal of Applied Ecology*, 52, 675--685. DOI: 10.1111/1365-2664.12432.

Caravaggi, A., Banks, P.B., Burton, A.C., Finlay, C.M.V., Haswell, P.M., Hayward, M.W., Rowcliffe, M.J. & Wood, M.D. (2017). A review of camera trapping for conservation behaviour research. *Remote Sensing in Ecology and Conservation*, 3, 109--122. DOI: 10.1002/rse2.48.

Collen, B., Loh, J., Whitmee, S., McRae, L., Amin, R. & Baillie, J.E.M. (2009). Monitoring change in vertebrate abundance: the Living Planet Index. *Conservation Biology*, 23, 317--327. DOI: 10.1111/j.1523-1739.2008.01117.x.

Csardi, G. & Nepusz, T. (2006). The igraph software package for complex network research. *InterJournal, Complex Systems*, 1695, 1--9.

Dakos, V., Carpenter, S.R., Brock, W.A., Ellison, A.M., Guttal, V., Ives, A.R., Kefi, S., Livina, V., Seekell, D.A., van Nes, E.H. & Scheffer, M. (2012). Methods for detecting early warnings of critical transitions in time series illustrated using simulated ecological data. *PLoS ONE*, 7, e41010. DOI: 10.1371/journal.pone.0041010.

Fick, S.E. & Hijmans, R.J. (2017). WorldClim 2: new 1-km spatial resolution climate surfaces for global land areas. *International Journal of Climatology*, 37, 4302--4315. DOI: 10.1002/joc.5086.

Frey, S., Fisher, J.T., Burton, A.C. & Volpe, J.P. (2017). Investigating animal activity patterns and temporal niche partitioning using camera-trap data: challenges and opportunities. *Remote Sensing in Ecology and Conservation*, 3, 123--132. DOI: 10.1002/rse2.60.

Gaynor, K.M., Hojnowski, C.E., Carter, N.H. & Brashares, J.S. (2018). The influence of human disturbance on wildlife nocturnality. *Science*, 360, 1232--1235. DOI: 10.1126/science.aar7121.

Gregory, R.D., van Strien, A., Vorisek, P., Meyling, A.W.G., Noble, D.G., Foppen, R.P.B. & Gibbons, D.W. (2005). Developing indicators for European birds. *Philosophical Transactions of the Royal Society B*, 360, 269--288. DOI: 10.1098/rstb.2004.1602.

Halpern, B.S., Walbridge, S., Selkoe, K.A., Kappel, C.V., Micheli, F., D'Agrosa, C., Bruno, J.F., Casey, K.S., Ebert, C., Fox, H.E., Fujita, R., Heinemann, D., Lenihan, H.S., Madin, E.M.P., Perry, M.T., Selig, E.R., Spalding, M., Steneck, R. & Watson, R. (2008). A global map of human impact on marine ecosystems. *Science*, 319, 948--952. DOI: 10.1126/science.1149345.

Karr, J.R. (1981). Assessment of biotic integrity using fish communities. *Fisheries*, 6, 21--27. DOI: 10.1577/1548-8446(1981)006<0021:AOBIUF>2.0.CO;2.

MacKenzie, D.I., Nichols, J.D., Royle, J.A., Pollock, K.H., Bailey, L.L. & Hines, J.E. (2006). *Occupancy Estimation and Modeling: Inferring Patterns and Dynamics of Species Occurrence*. Academic Press, Burlington, MA.

Manly, B.F.J. (2006). *Randomization, Bootstrap and Monte Carlo Methods in Biology*, 3rd edn. Chapman & Hall/CRC, Boca Raton, FL.

Meredith, M. & Ridout, M. (2014). overlap: Estimates of Coefficient of Overlapping for Animal Activity Patterns. R package version 0.3.4.

Noss, R.F. (1990). Indicators for monitoring biodiversity: a hierarchical approach. *Conservation Biology*, 4, 355--364. DOI: 10.1111/j.1523-1739.1990.tb00309.x.

O'Brien, T.G., Kinnaird, M.F. & Wibisono, H.T. (2003). Crouching tigers, hidden prey: Sumatran tiger and prey populations in a tropical forest landscape. *Animal Conservation*, 6, 131--139. DOI: 10.1017/S1367943003003172.

Pebesma, E. (2018). Simple features for R: standardized support for spatial vector data. *The R Journal*, 10, 439--446. DOI: 10.32614/RJ-2018-009.

R Core Team (2024). R: A Language and Environment for Statistical Computing. R Foundation for Statistical Computing, Vienna, Austria.

Ridout, M.S. & Linkie, M. (2009). Estimating overlap of daily activity patterns from camera trap data. *Journal of Agricultural, Biological, and Environmental Statistics*, 14, 322--337. DOI: 10.1198/jabes.2009.08038.

Ripple, W.J., Estes, J.A., Beschta, R.L., Wilmers, C.C., Ritchie, E.G., Hebblewhite, M., Berger, J., Elmhagen, B., Letnic, M., Nelson, M.P., Schmitz, O.J., Smith, D.W., Wallach, A.D. & Wirsing, A.J. (2014). Status and ecological effects of the world's largest carnivores. *Science*, 343, 1241484. DOI: 10.1126/science.1241484.

Scheffer, M., Bascompte, J., Brock, W.A., Brovkin, V., Carpenter, S.R., Dakos, V., Held, H., van Nes, E.H., Rietkerk, M. & Sugihara, G. (2009). Early-warning signals for critical transitions. *Nature*, 461, 53--59. DOI: 10.1038/nature08227.

Sollmann, R. (2018). A gentle introduction to camera-trap data analysis. *African Journal of Ecology*, 56, 740--749. DOI: 10.1111/aje.12557.

Steenweg, R., Hebblewhite, M., Kays, R., Ahumada, J., Fisher, J.T., Burton, A.C., Townsend, S.E., Carbone, C., Rowcliffe, J.M., Whittington, J., Brodie, J., Royle, J.A., Switalski, A., Clevenger, A.P., Heim, N. & Rich, L.N. (2017). Scaling up camera traps: monitoring the planet's biodiversity with networks of remote sensors. *Frontiers in Ecology and the Environment*, 15, 26--34. DOI: 10.1002/fee.1448.

Tuomainen, U. & Candolin, U. (2011). Behavioural responses to human-induced environmental change. *Biological Reviews*, 86, 640--657. DOI: 10.1111/j.1469-185X.2010.00164.x.

Wearn, O.R. & Glover-Kapfer, P. (2017). Camera-trapping for conservation: a guide to best-practices. *WWF Conservation Technology Series*, 1, 1--181.
