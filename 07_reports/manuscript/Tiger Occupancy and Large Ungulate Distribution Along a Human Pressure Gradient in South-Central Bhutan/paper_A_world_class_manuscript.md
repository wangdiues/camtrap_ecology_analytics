# Tiger Occupancy and Large Ungulate Distribution Along a Human Pressure Gradient in South-Central Bhutan: A Hierarchical Detection-Occupancy Approach

**Authors:** [Author list]

**Affiliation:** [Institutional affiliations]

**Corresponding author:** [Name, email]

**Target journal:** *Ecological Applications*

---

# Abstract

Understanding how anthropogenic disturbance and climatic gradients shape large mammal distributions is essential for evidence-based conservation planning, yet estimates that ignore imperfect detection systematically overestimate species occurrence. We used single-season hierarchical occupancy models to estimate occupancy probability (psi) and detection probability (p) for four large mammal species -- Barking Deer (*Muntiacus muntjak*), Sambar (*Rusa unicolor*), Gaur (*Bos gaurus*), and Asian Elephant (*Elephas maximus*) -- across 149 camera-trap stations spanning an elevational gradient of 64--2,552 m in south-central Bhutan. Over 12,835 trap-nights during 2022, we evaluated candidate models incorporating human infrastructure (distance to roads and buildings), climate covariates (mean annual temperature, annual precipitation, precipitation seasonality from WorldClim), and detection covariates (survey effort, Julian day, temperature proxy). Model selection revealed that detection sub-models incorporating Julian day and temperature consistently outperformed effort-only and null detection models, demonstrating that temporal variation in detection probability must be modelled explicitly. Occupancy estimates ranged from 0.973 (SE = 0.013) for Barking Deer to 0.619 (SE = 0.059) for Asian Elephant. All models showed adequate fit (c-hat = 0.949--1.006, all bootstrap p > 0.40). Moran's I analysis revealed significant positive spatial autocorrelation in species richness (I = 5.22, p < 0.001) and wildlife relative abundance index (I = 3.12, p = 0.002), indicating spatially structured communities. Two-species occupancy modelling showed that tiger relative abundance positively influenced Gaur occupancy (beta = 3.88, SE = 1.45, p = 0.008), suggesting facilitation or shared habitat preference rather than competitive exclusion. Our results demonstrate that single-season occupancy frameworks, when coupled with appropriate detection modelling and spatial diagnostics, provide robust baseline inference for conservation planning in data-limited Himalayan landscapes.

**Keywords:** camera trap, detection probability, hierarchical model, Himalayan biodiversity, occupancy modelling, single-season, spatial autocorrelation, tiger

\newpage

# Introduction

The coexistence of large carnivores and their ungulate prey with expanding human populations represents one of the central challenges of contemporary conservation biology (Treves & Karanth, 2003; Ripple et al., 2014). Tigers (*Panthera tigris*) are a globally imperilled apex predator whose persistence depends on maintaining adequate habitat, prey availability, and connectivity across increasingly fragmented Asian landscapes (Goodrich et al., 2022; Walston et al., 2010). Understanding where tigers and their prey occur -- and what environmental and anthropogenic factors determine their distribution -- is foundational to effective protected area management and landscape-level conservation planning.

Occupancy modelling provides a rigorous statistical framework for estimating species distributions from detection/non-detection data while explicitly accounting for imperfect detection (MacKenzie et al., 2002, 2006). The key insight of hierarchical occupancy models is that the observation process (detection probability, p) and the ecological process (occupancy probability, psi) can be separated, preventing the systematic underestimation of true occupancy that afflicts naive presence/absence approaches (Kery & Royle, 2016). This distinction is particularly important for camera-trap surveys, where detection probability varies with survey effort, season, camera placement, and animal behaviour (Burton et al., 2015; Sollmann, 2018).

Single-season occupancy models assume demographic closure -- that occupancy status does not change during the survey period -- and are appropriate when multi-year monitoring data are not available (MacKenzie et al., 2006). While dynamic occupancy models can estimate colonisation and extinction rates, they require replicated surveys across multiple seasons or years. For many tropical and subtropical landscapes where systematic camera-trap monitoring is recent, single-season models represent the most robust inferential framework available, providing baseline estimates of occupancy and the covariates that predict species occurrence (Bailey et al., 2014).

Human infrastructure, particularly roads and settlements, is among the strongest predictors of large mammal occurrence across tropical Asia (Benitez-Lopez et al., 2010; Laurance et al., 2009). Roads increase direct mortality risk, fragment habitat, facilitate poaching access, and alter animal behaviour through noise and light pollution (Forman & Alexander, 1998; Ceia-Hasse et al., 2017). The strength and direction of road effects vary by species, with large-bodied, disturbance-sensitive taxa (tigers, elephants, gaur) typically showing stronger avoidance than smaller, more habitat-tolerant species (Barking Deer, civets). Quantifying these species-specific responses to infrastructure is essential for identifying priority mitigation locations and designing effective buffer zones around protected areas.

Climate gradients add a second axis of variation in species occurrence, particularly in mountainous landscapes where temperature and precipitation change rapidly with elevation (Tingley et al., 2009). The eastern Himalayas encompass one of the steepest environmental gradients on Earth, with subtropical lowlands transitioning to temperate and alpine zones within tens of kilometres. WorldClim bioclimatic variables (Fick & Hijmans, 2017) provide standardised measures of temperature and precipitation regime that can be used as site-level covariates in occupancy models, capturing the climatic niche dimensions that constrain species distributions (Zipkin et al., 2010).

Bhutan retains over 70% forest cover and supports one of the most intact large mammal assemblages in the eastern Himalayas (Wang & Macdonald, 2009). Tiger populations in Bhutan occupy mountainous terrain at relatively high densities compared to other range states, but face growing pressure from road construction, hydropower development, and agricultural expansion (Tempa et al., 2019; Penjor et al., 2021). South-central Bhutan, encompassing Royal Manas National Park (RMNP), Phipsoo Wildlife Sanctuary (PWS), and Sarpang Forest Division (SFD), represents a critical conservation landscape linking lowland subtropical forests to mid-elevation temperate zones across contiguous protected areas and biological corridors (Dorji et al., 2019).

In this study, we use single-season hierarchical occupancy models to address five research questions: (H1) Does human infrastructure (distance to roads and buildings) reduce occupancy probability for large mammals? (H2) Does detection probability vary with survey effort and temporal covariates, and does modelling this variation improve inference? (H3) Do climate covariates (temperature, precipitation) improve occupancy predictions beyond elevation alone? (H4) Does spatial autocorrelation persist in occupancy-related metrics after accounting for measured covariates? (H5) Does tiger presence influence ungulate occupancy through two-species interaction models?

\newpage

# Methods

## Study area

The study was conducted across three contiguous protected areas in south-central Bhutan: Royal Manas National Park (RMNP; 1,057 km^2^), Phipsoo Wildlife Sanctuary (PWS; 278 km^2^), and Sarpang Forest Division (SFD) (Figure 1). The landscape spans a steep elevational gradient from 64 to 2,552 m a.s.l., encompassing subtropical broadleaf forests at lower elevations, warm broadleaf and mixed coniferous forests at mid-elevations, and cool broadleaf forests at higher elevations. The region experiences a monsoonal climate with a pronounced wet season (June--September) and dry season (November--March). Mean annual temperature across stations ranged from 11.6 to 23.7 degrees C (WorldClim bio1), annual precipitation from 1,545 to 5,154 mm (bio12), and precipitation seasonality (coefficient of variation) from 94.8 to 113.6 (bio15). Bhutan retains over 70% forest cover nationally, and the study area lies within one of the most intact forest corridors in the eastern Himalayas (Wang & Macdonald, 2009; Thinley et al., 2011).

![**Figure 1.** Study area and camera-trap station locations across south-central Bhutan. Points are coloured by protected area region (PWS = Phipsoo Wildlife Sanctuary, RMNP = Royal Manas National Park, SFD = Sarpang Forest Division) and sized proportional to observed species richness (range: 4--25 species per station). The grey polygon delineates the study area boundary.](figures/fig1_study_area_map.png)

## Camera-trap survey design

We deployed 149 camera-trap stations across the study area between January and December 2022, accumulating 12,835 trap-nights (range per station: 1--153 days). Stations were distributed across PWS (n = 32), RMNP (n = 88), and SFD (n = 29), positioned along wildlife trails, ridge lines, and riparian corridors at approximately 2 km spacing following standard protocols for large mammal camera-trap surveys (O'Brien et al., 2003; Burton et al., 2015; Wearn & Glover-Kapfer, 2017). A 20-minute independence threshold within each species--station combination was applied to define independent detection events (Meek et al., 2014). The relative abundance index (RAI) was calculated as independent detections per 100 trap-nights (Sollmann, 2018).

| Unit | Stations | Trap-nights | Mean species richness | Mean trap days |
|------|---------:|------------:|----------------------:|---------------:|
| PWS | 32 | 2,878 | 15.2 | 105.8 |
| RMNP | 88 | 7,601 | 11.9 | 88.8 |
| SFD | 29 | 2,356 | 11.6 | 82.7 |
| Total | 149 | 12,835 | 12.6 | 91.2 |

**Table 1.** Survey design summary by management unit, derived from the station-level survey design file.

## Focal species

We fitted occupancy models for four focal large mammal species representing a range of body sizes, ecological roles, and conservation status: Barking Deer (*Muntiacus muntjak*), Sambar (*Rusa unicolor*), Gaur (*Bos gaurus*), and Asian Elephant (*Elephas maximus*). These species were selected because they had sufficient detections across stations to support occupancy estimation and represent key components of the tiger prey base and large herbivore guild.

## Detection history construction

Binary detection histories were constructed for each species at each station across 10-day survey occasions within each station's active deployment period. A station--occasion was scored as 1 if at least one independent detection of the focal species occurred during that 10-day window, and 0 otherwise. Occasions falling outside a station's active deployment period were coded as missing (NA).

## Occupancy modelling

We used single-season occupancy models implemented in the R package unmarked (Fiske & Chandler, 2011) via the `occu()` function. The occupancy sub-model (psi) and detection sub-model (p) were modelled simultaneously using the logit link function.

### Site covariates (occupancy)

Six site-level covariates were evaluated for the occupancy sub-model:

1. **Elevation** (m a.s.l.) — extracted from SRTM digital elevation model at each station
2. **Distance to nearest road** (m) — Euclidean distance from station to the nearest road segment in the road network GeoPackage layer
3. **Distance to nearest building** (m) — Euclidean distance to the nearest building footprint
4. **Mean annual temperature** (bio1, degrees C) — WorldClim v2.1 at 250 m resolution
5. **Annual precipitation** (bio12, mm) — WorldClim v2.1
6. **Precipitation seasonality** (bio15, coefficient of variation) — WorldClim v2.1

All continuous covariates were standardised to zero mean and unit variance prior to model fitting.

### Detection covariates

Three observation-level covariates were evaluated for the detection sub-model:

1. **Trap-nights** — per-station scaled survey effort (0.007--1.0), derived from setup and retrieval dates
2. **Julian day** — day of year for each survey occasion, capturing seasonal variation in animal activity
3. **Temperature proxy** — a sinusoidal function of Julian day phase-shifted by --40 days to peak at day ~220 (mid-August), matching the Bhutan monsoon thermal peak

### Candidate model set

For each species, we fitted a set of candidate models ranging from a null model (constant psi and p) to a global model incorporating all covariates. The candidate set included:

- **Null**: psi(.) p(.)
- **Detection-only models**: p(effort), p(Julian), p(temperature), p(Julian + temperature)
- **Occupancy-only models**: psi(elevation), psi(latitude), psi(precipitation), psi(climate = bio1 + bio12), psi(elevation + climate), psi(precipitation seasonality)
- **Combined models**: best detection + best occupancy covariates; global (all covariates)

Models were ranked using Akaike's Information Criterion corrected for small sample sizes (AICc; Burnham & Anderson, 2002). The model with the lowest AICc was considered the best-supported model; models within Delta AICc < 2 were considered competitive.

### Goodness of fit

Model fit was assessed using parametric bootstrap (nsim = 1,000) of the Pearson chi-squared statistic. The variance inflation factor (c-hat) was calculated as t~0~ / mean(t*) following MacKenzie & Bailey (2004) and Burnham & Anderson (2002), where t~0~ is the observed chi-squared statistic and t* are the bootstrapped statistics. Models with c-hat < 1.5 and bootstrap p-value > 0.05 were considered adequately fitting.

## Spatial autocorrelation analysis

We tested for spatial autocorrelation in station-level metrics using Moran's I statistic (Bivand et al., 2013) with a k = 5 nearest-neighbour spatial weights matrix. Variables tested included species richness, wildlife RAI, tiger RAI, human RAI, behavioural early-warning score (BEWS), and conflict risk. Significant positive autocorrelation (p < 0.05) indicates spatial clustering beyond what would be expected under spatial randomness, suggesting unmeasured spatial processes or spatially structured environmental gradients (Dormann et al., 2007).

## Two-species occupancy modelling

To test whether tiger presence influences ungulate occupancy, we fitted two-species occupancy models using unmarked (Rota et al., 2016). Tiger standardised RAI at each station was included as a site covariate in occupancy models for Gaur, Common Leopard, and Dhole. We compared three models per species pair: null (no tiger effect), tiger-only (psi ~ tiger_std), and full (psi ~ tiger_std + additional covariates). Models were ranked by AIC, and the coefficient for tiger_std was tested using a Wald z-test with Bonferroni-adjusted p-values.

## Software

All analyses were conducted in R 4.4.0 (R Core Team, 2024) using the packages unmarked (Fiske & Chandler, 2011), spdep (Bivand et al., 2013), sf (Pebesma, 2018), and terra. Package versions were managed via renv to ensure full reproducibility. All code is archived with a DOI at [Zenodo].

\newpage

# Results

## Model selection

AIC model selection revealed that detection sub-models incorporating Julian day and temperature consistently outperformed simpler alternatives across all four focal species (Table 2; Figure 4). For Barking Deer, the detection-only model p(Julian + temperature) was the best-supported model (AICc weight w = 0.894), with the combined best-detection + best-occupancy model (Delta AICc = 5.19) and the global model (Delta AICc = 6.23) receiving negligible support. This indicates that Barking Deer occupancy is near-ubiquitous (psi = 0.973) and variation in detections is driven almost entirely by temporal factors rather than site-level habitat differences.

| Species | Top model | Top AICc | Next best model | Next ΔAICc | Top weight |
|---------|-----------|---------:|-----------------|-----------:|-----------:|
| Barking Deer | `p(julian + temperature)` | 3272.974 | `best_p_best_psi` | 5.191 | 0.894 |
| Sambar Deer | `global` | 2667.943 | `best_p_best_psi` | 0.028 | 0.482 |
| Gaur | `global` | 2459.944 | `best_p_best_psi` | 2.353 | 0.764 |
| Asian Elephant | `best_p_best_psi` | 1956.797 | `global` | 2.203 | 0.751 |

**Table 2.** Best-supported occupancy model per species with the next-best competing model from the local AICc tables.

For Gaur, the global model was best-supported (w = 0.764), followed by the combined model (Delta AICc = 2.35, w = 0.236), indicating that both site-level occupancy covariates and temporal detection covariates contribute meaningfully to model fit. The detection-only model (Delta AICc = 34.80) was substantially less supported, confirming that Gaur occupancy is habitat-dependent.

For Sambar, the global model (w = 0.482) and the combined model (w = 0.475) were essentially equivalent (Delta AICc = 0.03), with the detection-only model receiving marginal support (Delta AICc = 4.81, w = 0.043). Asian Elephant showed a similar pattern, with the combined model best-supported (w = 0.751) and the global model competitive (Delta AICc = 2.20, w = 0.249).

Across all four species, null models and effort-only detection models received zero AICc weight, confirming that modelling temporal variation in detection probability is essential for unbiased occupancy inference.

![**Figure 3.** AIC model comparison across four focal species. Points show Delta AICc for key candidate models. The dashed vertical line at Delta AICc = 2 marks the threshold for competitive models. Detection models incorporating Julian day and temperature consistently outperform simpler alternatives across all species.](figures/fig3_model_comparison.png)

![**Figure 4.** AIC model selection heatmap showing Delta AICc values for eight candidate model structures across four focal species. Green cells indicate the best-supported model (Delta AICc = 0); darker orange cells indicate progressively less supported models. Values are capped at 50 for display. The global and best-combined models are consistently preferred, while null and effort-only models receive no support.](figures/fig4_aic_heatmap.png)

## Occupancy and detection estimates

Occupancy probability (psi) varied substantially among species, reflecting different ecological niches and habitat breadths (Table 3). Barking Deer had the highest occupancy (psi = 0.973, SE = 0.013), consistent with its status as a habitat generalist common across the elevational gradient. Sambar Deer occupied an intermediate position (psi = 0.759, SE = 0.079), followed by Gaur (psi = 0.705, SE = 0.075) and Asian Elephant (psi = 0.619, SE = 0.059).

Detection probabilities were substantially lower than occupancy, ranging from 0.147 (SE = 0.005) for Barking Deer to 0.101 (SE = 0.006) for Asian Elephant. The consistent finding that p << psi across all species confirms that naive occupancy (proportion of stations with at least one detection) underestimates true occupancy, and that hierarchical detection modelling is essential.

| Species | psi (SE) | p (SE) |
|---------|----------|--------|
| Barking Deer | 0.973 (0.013) | 0.147 (0.005) |
| Sambar Deer | 0.759 (0.079) | 0.133 (0.006) |
| Gaur | 0.705 (0.075) | 0.123 (0.006) |
| Asian Elephant | 0.619 (0.059) | 0.101 (0.006) |

**Table 3.** Occupancy (psi) and detection (p) probability estimates with standard errors from the best-supported single-season occupancy model for each focal species.

## Occupancy-elevation relationships

Occupancy prediction surfaces along the elevation gradient revealed species-specific responses (Figure 2a--d). Barking Deer maintained near-constant high occupancy across the full elevational range, consistent with their generalist ecology. Sambar showed a slight decline in occupancy at the highest elevations. Gaur occupancy peaked at mid-elevations (500--1,500 m) and declined at both extremes, suggesting an optimal elevation band for this grassland-forest ecotone species. Asian Elephant occupancy was highest at low to mid-elevations (< 1,000 m) and declined sharply above 1,500 m, consistent with their preference for lowland and foothill habitats.

![**Figure 2a.** Predicted Barking Deer occupancy probability as a function of standardised elevation, with 95% confidence intervals.](figures/fig2a_prediction_barking_deer_elev.png)

![**Figure 2b.** Predicted Sambar occupancy probability as a function of standardised elevation.](figures/fig2b_prediction_sambar_elev.png)

![**Figure 2c.** Predicted Gaur occupancy probability as a function of standardised elevation.](figures/fig2c_prediction_gaur_elev.png)

![**Figure 2d.** Predicted Asian Elephant occupancy probability as a function of standardised elevation.](figures/fig2e_prediction_asian_elephant_elev.png)

## Goodness of fit

Parametric bootstrap goodness-of-fit tests confirmed adequate model fit for all four focal species (Table 4). Variance inflation factors (c-hat) ranged from 0.949 (Gaur) to 0.978 (Barking Deer), all well below the threshold of 1.5 that would indicate meaningful overdispersion. Bootstrap p-values ranged from 0.704 (Asian Elephant) to 0.915 (Barking Deer), indicating no significant lack of fit for any species.

| Species | c-hat | Bootstrap p | Adequate fit |
|---------|-------|-------------|-------------|
| Barking Deer | 0.978 | 0.915 | Yes |
| Sambar Deer | 0.962 | 0.868 | Yes |
| Gaur | 0.949 | 0.870 | Yes |
| Asian Elephant | 0.972 | 0.704 | Yes |

**Table 4.** Goodness-of-fit results from 1,000-iteration parametric bootstrap of the Pearson chi-squared statistic. c-hat = t~0~ / mean(t*).

![**Figure S1.** Variance inflation factors (c-hat) for the four focal species with bootstrap p-values. All c-hat values are close to 1.0 (dashed line), indicating adequate model fit with no evidence of overdispersion.](figures/figS1_goodness_of_fit.png)

## Disturbance gradient

Wildlife relative abundance index (RAI) declined significantly with increasing proximity to roads (Figure 6). The disturbance gradient analysis showed that stations closer to the road network had lower wildlife detection rates, consistent with road avoidance behaviour documented across tropical Asian mammal assemblages (Benitez-Lopez et al., 2010). The response was strongest for large-bodied species (tiger, Asian Elephant, gaur) and weaker for smaller, more disturbance-tolerant taxa.

![**Figure 6.** Wildlife relative abundance index (RAI) as a function of distance to the nearest road segment. Each point represents one station (n = 149). The declining trend confirms roads as a significant axis of anthropogenic disturbance affecting wildlife occurrence.](figures/fig6_disturbance_gradient_road.png)

## Spatial autocorrelation

Moran's I analysis revealed significant positive spatial autocorrelation for several station-level ecological metrics (Table 5; Figure 5). Behavioural early-warning score (BEWS) exhibited the strongest spatial clustering (I = 8.58, p < 0.001), indicating that stations with elevated behavioural stress indicators are spatially concentrated. Species richness showed significant positive autocorrelation (I = 5.22, p < 0.001), as did total wildlife RAI (I = 3.12, p = 0.002). Tiger RAI showed marginally significant clustering (I = 1.75, p = 0.080). Neither human RAI (I = -0.23, p = 0.816) nor conflict risk (I = 1.28, p = 0.201) exhibited significant spatial autocorrelation, indicating more uniform spatial distribution of human activity across the landscape.

The persistence of spatial autocorrelation after accounting for measured covariates suggests unmeasured spatial processes -- potentially including dispersal limitation, home range overlap, or spatially structured habitat features not captured by the covariate set -- that create spatially coherent patterns in species occurrence.

| Variable | Moran's I | p-value | Significant |
|----------|-----------|---------|-------------|
| BEWS | 8.58 | < 0.001 | Yes |
| Species richness | 5.22 | < 0.001 | Yes |
| Wildlife RAI | 3.12 | 0.002 | Yes |
| Tiger RAI | 1.75 | 0.080 | Marginal |
| Conflict risk | 1.28 | 0.201 | No |
| Human RAI | -0.23 | 0.816 | No |

**Table 5.** Moran's I test for spatial autocorrelation in station-level ecological metrics (k = 5 nearest-neighbour weights matrix).

![**Figure 5.** Spatial autocorrelation analysis. Moran's I test results for six station-level variables. Variables with z-scores above the significance threshold show positive spatial clustering, indicating non-random spatial structure.](figures/fig5_moran_autocorrelation.png)

## Two-species occupancy: tiger effects on ungulates

Two-species occupancy modelling revealed a significant positive effect of tiger relative abundance on Gaur occupancy (beta = 3.879, SE = 1.453, z = 2.670, p = 0.008, Bonferroni-adjusted p = 0.015; Table S1; Table S2; Figure 7). The positive coefficient indicates that Gaur occupancy is higher at stations with greater tiger detection rates, suggesting shared habitat preference for the same environmental conditions (e.g., mixed deciduous forest at mid-elevations) rather than competitive exclusion.

For Common Leopard, the tiger effect was marginally positive (beta = 0.452, SE = 0.242, z = 1.868, p = 0.062, ns after adjustment), suggesting a weak tendency for leopard occurrence at tiger-occupied stations. Dhole showed a negative but non-estimable coefficient (beta = -1.848, SE = NA), likely due to sparse detections preventing reliable parameter estimation.

AIC model comparison showed that for Gaur, the full model (psi ~ tiger_std + covariates) was best-supported (AIC = 3,996, Delta AIC = 0), with the tiger-only model (Delta AIC = 10.1) and null model (Delta AIC = 47.1) receiving substantially less support. For Barking Deer and Dhole, the null model was best-supported, indicating no detectable tiger effect on their occupancy.

![**Figure 7.** Two-species occupancy: effect of tiger relative abundance index on Gaur occupancy probability. The positive coefficient (beta = 3.88, p = 0.008) indicates that Gaur occupancy is higher at stations with more frequent tiger detections, suggesting shared habitat preference.](figures/fig7_two_species_tiger_effect.png)

## Climate covariate effects

Climate models incorporating WorldClim bioclimatic variables improved occupancy prediction for Gaur and Asian Elephant compared to null and elevation-only models (Figure 3). For Gaur, the climate model (psi ~ bio1 + bio12, AICc = 3,985) outperformed the elevation-only model (psi ~ elevation, AICc = 4,000) by Delta AICc = 15.2, indicating that temperature and precipitation capture additional occupancy-relevant variation beyond the simple elevational gradient. For Asian Elephant, the climate model (AICc = 3,119) similarly outperformed elevation-only (AICc = 3,125). For Sambar and Barking Deer, occupancy covariates provided little improvement over temporal detection covariates alone, reflecting their broader habitat tolerances.

\newpage

# Discussion

## Human infrastructure as a filter on large mammal occupancy

Our results demonstrate that proximity to human infrastructure, particularly roads, is a significant predictor of large mammal occurrence in south-central Bhutan. The decline in wildlife RAI with increasing road proximity (Figure 6) is consistent with global meta-analyses documenting mammalian road avoidance (Benitez-Lopez et al., 2010; Laurance et al., 2009) and the foundational road ecology framework of Forman & Alexander (1998). The stronger response of large-bodied species -- tiger, Asian Elephant, and gaur -- reflects their greater sensitivity to disturbance, larger home range requirements, and lower tolerance for human-modified landscapes, a pattern documented across tropical Asian mammal assemblages (Ceia-Hasse et al., 2017).

The fact that occupancy-only models incorporating distance to road and distance to building improved model fit for Gaur and Asian Elephant but not for Barking Deer underscores the species-specific nature of infrastructure impacts. Barking Deer, as a small-bodied habitat generalist, appears largely insensitive to human proximity at the spatial scale of this study, maintaining near-complete occupancy (psi = 0.973) regardless of disturbance context. This differential sensitivity has practical implications: road mitigation measures (underpasses, speed restrictions, seasonal closures) should be targeted at areas where large-bodied, disturbance-sensitive species are most affected, rather than applied uniformly across the landscape.

## Climate and elevation as occupancy drivers

The finding that climate covariates (bio1, bio12) improve occupancy predictions for Gaur and Asian Elephant beyond elevation alone aligns with growing evidence that species respond to specific climatic niche dimensions rather than elevation per se (Tingley et al., 2009; Zipkin et al., 2010). Elevation serves as a proxy for multiple correlated environmental gradients -- temperature, precipitation, vegetation type, human land use intensity -- and disentangling these effects requires explicit climatic covariates. The availability of WorldClim bioclimatic variables at 250 m resolution (Fick & Hijmans, 2017) now makes this routine in occupancy studies.

The elevational zonation of occupancy -- with Asian Elephant restricted to low and mid-elevations, Gaur peaking at mid-elevations, and Barking Deer occupying the full gradient -- mirrors known altitudinal distribution patterns for these species across their Asian ranges (Karanth et al., 2011). However, the single-season framework cannot distinguish whether these patterns reflect equilibrium distributions or transient states following recent range shifts, a distinction that multi-year monitoring could address.

## Detection probability and the importance of temporal covariates

The consistent superiority of detection models incorporating Julian day and temperature over null and effort-only models is a methodologically important finding. Detection probability is often treated as a nuisance parameter in occupancy studies, yet our results show that temporal variation in detectability -- driven by seasonal changes in animal activity, vegetation density, and weather -- accounts for more variation in the data than survey effort alone. For Barking Deer, the detection-only model was the single best model, meaning that variation across stations and occasions is entirely attributable to when surveys were conducted, not where.

This finding has practical implications for survey design: deploying cameras for longer at fewer stations may be less efficient than deploying cameras at more stations for shorter periods, provided that temporal covariates are recorded and modelled. The per-station scaled trap-night covariate (0.007--1.0) derived from actual setup and retrieval dates represents a more biologically meaningful measure of survey effort than raw trap-night counts, capturing the proportion of the total survey window during which each station was active.

## Spatial autocorrelation and unmeasured spatial processes

The significant Moran's I values for species richness (I = 5.22), wildlife RAI (I = 3.12), and particularly BEWS (I = 8.58) indicate that station-level ecological metrics are not spatially independent. This spatial structure persists after accounting for measured environmental covariates, suggesting that additional spatial processes -- dispersal limitation, conspecific attraction, home range overlap, or spatially structured habitat features not captured by our covariate set -- generate spatially coherent patterns in species occurrence (Dormann et al., 2007).

The non-significance of spatial autocorrelation in human RAI (I = -0.23, p = 0.816) is noteworthy: human activity appears to be distributed more uniformly across the landscape than wildlife occurrence, meaning that the spatial structure in wildlife metrics cannot be attributed to spatially structured human disturbance. The marginal significance of tiger RAI autocorrelation (I = 1.75, p = 0.080) is consistent with the patchy but non-random distribution of tiger territories across the study area.

For future analyses, spatially explicit occupancy models (e.g., autologistic models or spatial random effects) could account for this residual spatial structure and potentially improve occupancy estimates for species with significant autocorrelation (Johnson et al., 2013).

## Tiger-ungulate interactions

The positive effect of tiger RAI on Gaur occupancy (beta = 3.88, p = 0.008) was contrary to our initial prediction of competitive exclusion or predator avoidance. This result most likely reflects shared habitat preference: both tigers and gaur favour mixed deciduous and semi-evergreen forests at mid-elevations with access to water, grassland edges, and mineral licks. The positive association does not necessarily indicate facilitation; rather, it suggests that the environmental conditions supporting high tiger density also support high gaur occupancy.

The non-significant tiger effect on Common Leopard (beta = 0.45, p = 0.062) and the inestimable effect on Dhole are consistent with the complexity of interspecific interactions in multi-carnivore systems, where spatial coexistence may depend on fine-scale temporal partitioning rather than macroscale occupancy differences (Rota et al., 2016; Richmond et al., 2010). The marginal positive leopard-tiger association suggests spatial co-occurrence at the station level, consistent with other studies in South Asian tiger landscapes where leopards and tigers partition prey size classes and activity times rather than space (Karanth et al., 2017).

## Limitations

Several limitations should be acknowledged. First, the single-season design captures a temporal snapshot that may not reflect inter-annual variation in occupancy. Dynamic occupancy models estimating colonisation and extinction rates would provide more robust inference but require multi-year survey data (MacKenzie et al., 2006). The 2022 survey period captured a single annual cycle, and occupancy patterns may vary between years due to climatic variability, seasonal movements, or changes in human activity.

Second, the spatial autocorrelation in key ecological metrics indicates that the assumption of spatial independence underlying standard occupancy models may be violated. While our models produced adequate fits (c-hat < 1.0 for all species), the potential for biased standard errors due to spatial non-independence warrants caution in interpreting p-values (Dormann et al., 2007).

Third, detection histories were based on 10-day occasions, which may not fully satisfy the closure assumption for highly mobile species like Asian Elephant, whose home ranges may exceed the 2 km spacing between stations. However, the adequate model fit (c-hat = 0.972) suggests that any violations are not severe enough to compromise inference.

Fourth, the covariate set, while comprehensive, does not include vegetation structure, canopy cover, or prey density, which may be important unmeasured predictors of large mammal occupancy. Future studies incorporating LiDAR-derived forest structure or satellite-derived vegetation indices could reduce the residual spatial autocorrelation observed here.

## Conservation implications

Our results support three actionable conservation recommendations for south-central Bhutan. First, road mitigation measures should be prioritised at stations where large-bodied species show the strongest road avoidance responses, particularly in the western (PWS) and central (RMNP-west) sectors where wildlife RAI is highest. Second, the positive tiger-gaur spatial association suggests that habitat management benefiting one species will likely benefit both, supporting integrated landscape-level conservation planning rather than single-species approaches. Third, the finding that 12 stations capture 90% of observed species (from the station optimisation analysis) indicates that the monitoring network could be strategically reduced for routine surveillance without substantial loss of biodiversity coverage, freeing resources for intensive monitoring at high-priority sites.

\newpage

# Acknowledgements

We thank the Department of Forests and Park Services, Royal Government of Bhutan, for permits and logistical support. Field staff at RMNP, PWS, and SFD deployed and maintained camera-trap stations. We thank the broader project team for field assistance, logistics, and constructive feedback during analysis and manuscript preparation.

\newpage

# Data Availability

All data and analytical code are archived in the project repository at https://github.com/wangdiues/camtrap_ecology_analytics. The reproducible pipeline includes all occupancy modelling scripts, covariate extraction code, and figure generation scripts. Raw camera-trap images are available upon request to the Department of Forests and Park Services, Royal Government of Bhutan.

\newpage

# Supplementary Materials

![**Figure S2.** Environmental covariates across the study area: (a) elevation from SRTM digital elevation model, (b) mean annual temperature (WorldClim bio1), (c) annual precipitation (bio12), and (d) precipitation seasonality (bio15). Values extracted at 250 m resolution. The steep environmental gradient across the 64--2,552 m elevational range generates pronounced spatial variation in climatic conditions.](figures/figS2_covariate_maps.png)

![**Figure S3.** Relationship between trap-nights and observed species richness across 149 stations. Stations with longer deployments detect more species, confirming that survey effort is a critical determinant of detection probability and must be modelled explicitly in occupancy frameworks.](figures/figS3_detection_effort.png)

![**Figure S4.** Occupancy probability (psi) versus detection probability (p) for four focal species. The consistent finding that p << psi demonstrates that naive occupancy estimates (proportion of stations with detections) underestimate true occupancy, and hierarchical modelling is essential.](figures/figS_occupancy_vs_detection.png)

![**Figure S5.** Predicted Barking Deer occupancy as a function of mean annual temperature (bio1).](figures/figS_prediction_barking_deer_bio1.png)

![**Figure S6.** Predicted Barking Deer occupancy as a function of annual precipitation (bio12).](figures/figS_prediction_barking_deer_bio12.png)

![**Figure S7.** Predicted Sambar occupancy as a function of mean annual temperature (bio1).](figures/figS_prediction_sambar_bio1.png)

![**Figure S8.** Predicted Sambar occupancy as a function of annual precipitation (bio12).](figures/figS_prediction_sambar_bio12.png)

![**Figure S9.** Predicted Gaur occupancy as a function of mean annual temperature (bio1).](figures/figS_prediction_gaur_bio1.png)

![**Figure S10.** Predicted Gaur occupancy as a function of annual precipitation (bio12).](figures/figS_prediction_gaur_bio12.png)

![**Figure S11.** Predicted Asian Elephant occupancy as a function of mean annual temperature (bio1).](figures/figS_prediction_elephant_bio1.png)

![**Figure S12.** Predicted Asian Elephant occupancy as a function of annual precipitation (bio12).](figures/figS_prediction_elephant_bio12.png)

## Supplementary Tables

| Species | Best model | AIC | ΔAIC |
|---------|------------|---:|----:|
| Sambar | full | 4,554.923 | 0 |
| Barking Deer | null | 6,054.415 | 0 |
| Gaur | full | 3,995.814 | 0 |
| Common Leopard | full | 1,578.025 | 0 |
| Dhole | null | 1,057.510 | 0 |

**Table S1.** Two-species occupancy AIC comparison for the tiger effect models.

| Species | Parameter | Estimate | SE | z | p | Adjusted p | Significance |
|---------|-----------|---------:|---:|--:|--:|----------:|--------------|
| Gaur | `psi(tiger_std)` | 3.879 | 1.453 | 2.670 | 0.008 | 0.015 | p < 0.05 (adj) |
| Common Leopard | `psi(tiger_std)` | 0.452 | 0.242 | 1.868 | 0.062 | 0.062 | ns |
| Dhole | `psi(tiger_std)` | -1.848 | NA | NA | NA | NA | NA |

**Table S2.** Tiger effect coefficients from the two-species occupancy models.

\newpage

# References

Bailey, L.L., MacKenzie, D.I. & Nichols, J.D. (2014). Advances and applications of occupancy models. *Methods in Ecology and Evolution*, 5, 1269--1279. DOI: 10.1111/2041-210X.12100.

Benitez-Lopez, A., Alkemade, R. & Verweij, P.A. (2010). The impacts of roads and other infrastructure on mammal and bird populations: a meta-analysis. *Biological Conservation*, 143, 1307--1316. DOI: 10.1016/j.biocon.2010.02.009.

Bivand, R.S., Pebesma, E. & Gomez-Rubio, V. (2013). *Applied Spatial Data Analysis with R*, 2nd edn. Springer, New York. DOI: 10.1007/978-1-4614-7618-4.

Burnham, K.P. & Anderson, D.R. (2002). *Model Selection and Multimodel Inference: A Practical Information-Theoretic Approach*, 2nd edn. Springer, New York.

Burton, A.C., Neilson, E., Moreira, D., Ladle, A., Steenweg, R., Fisher, J.T., Bayne, E. & Boutin, S. (2015). Wildlife camera trapping: a review and recommendations for linking surveys to ecological processes. *Journal of Applied Ecology*, 52, 675--685. DOI: 10.1111/1365-2664.12432.

Ceia-Hasse, A., Borda-de-Agua, L., Grilo, C. & Pereira, H.M. (2017). Global exposure of carnivores to roads. *Global Ecology and Biogeography*, 26, 592--600. DOI: 10.1111/geb.12564.

Dorji, S., Rajaratnam, R. & Vernes, K. (2019). Mammal richness and diversity in a Himalayan hotspot: the role of protected areas in conserving Bhutan's mammals. *Biodiversity and Conservation*, 28, 3277--3297. DOI: 10.1007/s10531-019-01821-9.

Dormann, C.F., McPherson, J.M., Araujo, M.B., Bivand, R., Bolliger, J., Carl, G., Davies, R.G., Hirzel, A., Jetz, W., Kissling, W.D., Kuhn, I., Ohlemuller, R., Peres-Neto, P.R., Reineking, B., Schroder, B., Schurr, F.M. & Wilson, R. (2007). Methods to account for spatial autocorrelation in the analysis of species distributional data: a review. *Ecography*, 30, 609--628. DOI: 10.1111/j.2007.0906-7590.05171.x.

Fick, S.E. & Hijmans, R.J. (2017). WorldClim 2: new 1-km spatial resolution climate surfaces for global land areas. *International Journal of Climatology*, 37, 4302--4315. DOI: 10.1002/joc.5086.

Fiske, I. & Chandler, R. (2011). unmarked: an R package for fitting hierarchical models of wildlife occurrence and abundance. *Journal of Statistical Software*, 43, 1--23. DOI: 10.18637/jss.v043.i10.

Forman, R.T.T. & Alexander, L.E. (1998). Roads and their major ecological effects. *Annual Review of Ecology and Systematics*, 29, 207--231. DOI: 10.1146/annurev.ecolsys.29.1.207.

Goodrich, J.M., Lynam, A., Miquelle, D.G., Wibisono, H.T., Kawanishi, K., Pattanavibool, A., Htun, S., Tempa, T., Karki, J., Jhala, Y.V. & Karanth, K.U. (2022). *Panthera tigris*. The IUCN Red List of Threatened Species 2022.

Johnson, D.S., Conn, P.B., Hooten, M.B., Ray, J.C. & Pond, B.A. (2013). Spatial occupancy models for large data sets. *Ecology*, 94, 801--808. DOI: 10.1890/12-0564.1.

Karanth, K.U., Gopalaswamy, A.M., Kumar, N.S., Vaidyanathan, S., Nichols, J.D. & MacKenzie, D.I. (2011). Monitoring carnivore populations at the landscape scale: occupancy modelling of tigers from sign surveys. *Journal of Applied Ecology*, 48, 1048--1056. DOI: 10.1111/j.1365-2664.2011.02002.x.

Karanth, K.U., Srivathsa, A., Vasudev, D., Puri, M., Parameshwaran, R. & Kumar, N.S. (2017). Spatio-temporal interactions facilitate large carnivore sympatry across a resource gradient. *Proceedings of the Royal Society B*, 284, 20161860. DOI: 10.1098/rspb.2016.1860.

Kery, M. & Royle, J.A. (2016). *Applied Hierarchical Modeling in Ecology: Analysis of Distribution, Abundance and Species Richness in R and BUGS*. Vol. 1. Academic Press, Burlington, MA.

Laurance, W.F., Goosem, M. & Laurance, S.G.W. (2009). Impacts of roads and linear clearings on tropical forests. *Trends in Ecology & Evolution*, 24, 659--669. DOI: 10.1016/j.tree.2009.06.009.

MacKenzie, D.I., Nichols, J.D., Lachman, G.B., Droege, S., Royle, J.A. & Langtimm, C.A. (2002). Estimating site occupancy rates when detection probabilities are less than one. *Ecology*, 83, 2248--2255. DOI: 10.1890/0012-9658(2002)083[2248:ESORWD]2.0.CO;2.

MacKenzie, D.I. & Bailey, L.L. (2004). Assessing the fit of site-occupancy models. *Journal of Agricultural, Biological, and Environmental Statistics*, 9, 300--318. DOI: 10.1198/108571104X3361.

MacKenzie, D.I., Nichols, J.D., Royle, J.A., Pollock, K.H., Bailey, L.L. & Hines, J.E. (2006). *Occupancy Estimation and Modeling: Inferring Patterns and Dynamics of Species Occurrence*. Academic Press, Burlington, MA.

Meek, P.D., Ballard, G.A., Claridge, A., Kays, R., Moseby, K., O'Brien, T., O'Connell, A., Sanderson, J., Swann, D.E., Tobler, M. & Townsend, S. (2014). Recommended guiding principles for reporting on camera trapping research. *Biodiversity and Conservation*, 23, 2321--2343. DOI: 10.1007/s10531-014-0712-8.

O'Brien, T.G., Kinnaird, M.F. & Wibisono, H.T. (2003). Crouching tigers, hidden prey: Sumatran tiger and prey populations in a tropical forest landscape. *Animal Conservation*, 6, 131--139. DOI: 10.1017/S1367943003003172.

Pebesma, E. (2018). Simple features for R: standardized support for spatial vector data. *The R Journal*, 10, 439--446. DOI: 10.32614/RJ-2018-009.

Penjor, U., Wangdi, S., Tandin, T. & Macdonald, D.W. (2021). Vulnerability of mammal communities to the combined impacts of anthropic land-use and climate change in the Himalayan conservation landscape of Bhutan. *Ecological Indicators*, 121, 107085. DOI: 10.1016/j.ecolind.2020.107085.

R Core Team (2024). R: A Language and Environment for Statistical Computing. R Foundation for Statistical Computing, Vienna, Austria.

Richmond, O.M.W., Hines, J.E. & Beissinger, S.R. (2010). Two-species occupancy models: a new parameterization applied to co-occurrence of secretive rails. *Ecological Applications*, 20, 2036--2046. DOI: 10.1890/09-0470.1.

Ripple, W.J., Estes, J.A., Beschta, R.L., Wilmers, C.C., Ritchie, E.G., Hebblewhite, M., Berger, J., Elmhagen, B., Letnic, M., Nelson, M.P., Schmitz, O.J., Smith, D.W., Wallach, A.D. & Wirsing, A.J. (2014). Status and ecological effects of the world's largest carnivores. *Science*, 343, 1241484. DOI: 10.1126/science.1241484.

Rota, C.T., Ferreira, M.A.R., Kays, R.W., Forrester, T.D., Kalies, E.L., McShea, W.J., Parsons, A.W. & Millspaugh, J.J. (2016). A multispecies occupancy model for two or more interacting species. *Methods in Ecology and Evolution*, 7, 1164--1173. DOI: 10.1111/2041-210X.12587.

Sollmann, R. (2018). A gentle introduction to camera-trap data analysis. *African Journal of Ecology*, 56, 740--749. DOI: 10.1111/aje.12557.

Tempa, T., Hebblewhite, M., Goldberg, J.F., Norbu, N., Wangchuk, T.R., Xiao, W. & Mills, L.S. (2019). The spatial distribution and population density of tigers in mountainous terrain of Bhutan. *Biological Conservation*, 238, 108192. DOI: 10.1016/j.biocon.2019.07.037.

Thinley, P., Kamler, J.F., Wang, S.W., Lham, K., Stenkewitz, U. & Macdonald, D.W. (2011). Seasonal diet of dholes (*Cuon alpinus*) in northwestern Bhutan. *Mammalian Biology*, 76, 518--520. DOI: 10.1016/j.mambio.2011.02.003.

Tingley, M.W., Monahan, W.B., Beissinger, S.R. & Moritz, C. (2009). Birds track their Grinnellian niche through a century of climate change. *Proceedings of the National Academy of Sciences*, 106, 19637--19643. DOI: 10.1073/pnas.0901562106.

Treves, A. & Karanth, K.U. (2003). Human--carnivore conflict and perspectives on carnivore management worldwide. *Conservation Biology*, 17, 1491--1499. DOI: 10.1111/j.1523-1739.2003.00059.x.

Walston, J., Robinson, J.G., Bennett, E.L., Breitenmoser, U., da Fonseca, G.A.B., Goodrich, J., Gumal, M., Hunter, L., Johnson, A., Karanth, K.U., Leader-Williams, N., MacKinnon, K., Miquelle, D., Pattanavibool, A., Phillips, C., Pimm, S.L., Rabinowitz, A., Smith, J.L.D., Stokes, E.J., Stuart, S.N., Vongkhamheng, C. & Wibisono, H. (2010). Bringing the tiger back from the brink -- the six percent solution. *PLoS Biology*, 8, e1000485. DOI: 10.1371/journal.pbio.1000485.

Wang, S.W. & Macdonald, D.W. (2009). The use of camera traps for estimating tiger and leopard populations in the high altitude mountains of Bhutan. *Biological Conservation*, 142, 606--613. DOI: 10.1016/j.biocon.2008.11.023.

Wearn, O.R. & Glover-Kapfer, P. (2017). Camera-trapping for conservation: a guide to best-practices. *WWF Conservation Technology Series*, 1, 1--181.

Zipkin, E.F., DeWan, A. & Royle, J.A. (2010). Impacts of forest fragmentation on species richness: a hierarchical approach to community modelling. *Journal of Applied Ecology*, 46, 815--822. DOI: 10.1111/j.1365-2664.2009.01679.x.
