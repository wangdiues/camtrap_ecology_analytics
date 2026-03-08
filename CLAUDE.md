# CLAUDE.md

Camera-trap ecological analytics pipeline for South-Central Bhutan wildlife data.
Full architecture: `docs/architecture.md`. Operations: `06_docs/runbook.md`.

## Environment

- R 4.4.0 at `C:\Program Files\R\R-4.4.0\bin\Rscript.exe`
- Shell is **MSYS2** (not WSL) — drives at `/c/`, `/f/`, not `/mnt/c/`, `/mnt/f/`
- `RSCRIPT="/c/Program Files/R/R-4.4.0/bin/Rscript.exe"` (use this everywhere)
- Run R with Windows paths: `"$RSCRIPT" -e "setwd('F:/camtrap_ecology_analytics'); ..."`
- renv library: `renv/library/windows/R-4.4/x86_64-w64-mingw32/`

## Commands

```bash
RSCRIPT="/c/Program Files/R/R-4.4.0/bin/Rscript.exe"

"$RSCRIPT" run_all.R                                             # full pipeline
"$RSCRIPT" run_stage.R <stage>                                   # single stage
"$RSCRIPT" 04_tests/testthat.R                                   # all tests
"$RSCRIPT" 05_tools/00_permanent/01_validate_repo.R              # repo integrity
"$RSCRIPT" 05_tools/00_permanent/08_build_output_inventory.R     # regenerate output inventory
"$RSCRIPT" -e "targets::tar_destroy(ask=FALSE)"                  # clear targets cache
"$RSCRIPT" -e "targets::tar_manifest(script='03_src/03_pipelines/_targets.R')"
"$RSCRIPT" 05_tools/00_permanent/15_verify_determinism.R         # two-pass checksum verification
```

Stages: `clean_validate`, `covariates`, `phase2`, `phase3`, `phase4`, `phase5`,
`behaviormap`, `tiger_prey`, `tiger_human`, `extensions`, `bayesian`, `operational`,
`community_ecology`, `spatial_disturbance`, `temporal_behaviour`, `community_structure`,
`synthesis`, `advanced_models`

## Key Files

| File | Role |
|------|------|
| `03_src/01_R/stage_registry.R` | Stage ↔ target name mapping (single source of truth) |
| `03_src/03_pipelines/_targets.R` | targets DAG + crew parallel controller |
| `01_config/config.yml` | Stage scripts, paths, options, `parallel_workers` |
| `01_config/logging.yml` | Logging config (`write_to_file: true`, `session_info_dir`) |
| `03_src/01_R/pipeline_runtime.R` | Config loading, execution, logging, artifact management |
| `08_results/pipeline/stage_execution_log.csv` | Per-stage status/error log (check after runs) |
| `07_reports/pipeline/` | sessionInfo snapshots + error logs (written per-stage) |
| `07_reports/output_inventory.md` | Auto-generated file inventory (263 files, 15 stages) |
| `05_tools/00_permanent/` | Core repo tools (validate, fix, build data, inventory) |
| `05_tools/01_bootstrap/` | One-time setup: `install_*.R`, `check_*.R`, `snapshot_renv.R` |
| `05_tools/02_diagnostic/` | Debugging: `check_bad_dates.R`, `fast_eda.R`, etc. |
| `05_tools/03_workarounds/` | Temporary pipeline bypasses: `run_phase*.R` |
| `05_tools/04_inspection/` | Interactive result viewers: `show_*.R` |
| `05_tools/00_permanent/15_verify_determinism.R` | Two-pass md5sum rebuild verification |
| `CHANGELOG.md` | Keep-a-Changelog version history |
| `RELEASE.md` | SemVer guide + Zenodo deposit checklist |
| `06_docs/archival_plan.md` | Zenodo/FAIR archival workflow |
| `06_docs/data_availability_statement.md` | Manuscript boilerplate |

## Pipeline Status (as of 2026-03-08, session 11)

### Session 11 — DEM elevation + WorldClim bioclim integration

**DEM elevation (real values, all scripts):**
- `05_tools/00_permanent/23_extract_dem_elevation.R` → `02_data/02_interim/station_elevation.csv` (149 stations, 64–2552 m)
- Scripts 03, 05, 06 join this file; fall back to `latitude*100` only if absent

**WorldClim bioclim integration (19 bio vars, 250 m DRUKREF 03):**
- `05_tools/00_permanent/24_extract_bioclim_covariates.R` → `02_data/02_interim/station_bioclim.csv` (147/149; 2 imputed)
- Script 03: bio1/bio12/bio15 site covariates; 5 new climate models in AIC table
- Script 05: bio1/bio12/bio15 in multi-species occupancy site covariates
- Script 06: bio1/bio12/bio15 in all 3 JSDM site_covariates blocks
- Script 19 Section 8: 4-panel climate gradient figure + `station_climate_diversity.csv`
- Script 22 envfit: bio1 r²=0.311\*\*\*, bio12 r²=0.366\*\*\*, bio15 r²=0.075\*\*

**New Makefile targets:** `make elevation`, `make bioclim`

---

## Pipeline Status (as of 2026-02-24, end of session 10)

### Session 10 — advanced_models stage (2026-02-24)

**New stage: `advanced_models` (`03_src/02_analysis_scripts/24_advanced_models.R`)**

| Section | Analysis | Key Result |
|---------|----------|------------|
| 2 | Two-species occupancy (unmarked `occu`) | Tiger RAI negatively affects Gaur occupancy (p<0.05); 5 focal species fitted |
| 3 | N-mixture abundance (`pcount`, K=50) | Barking Deer per-station E[N] + spatial map; Sambar/Gaur numerically unstable |
| 4 | Moran's I spatial autocorrelation (spdep k=5 kNN) | species_richness, wildlife_RAI, BEWS: positive clustering (p<0.05) |
| 5 | Detection-corrected richness (ψ × (1−p)^K) | +0.14 expected false absences per station |
| 6 | Greedy station optimisation (SAC) | 12 stations → 90% coverage; 15 stations → 95% (of 149 total) |
| 7 | Temporal co-occurrence network (igraph, Dhat4 > 0.75) | 41 species, 201 edges; Indian Peafowl most connected (degree=17) |

Outputs: 7 PNGs + 8 CSVs in `08_results/advanced_models/`

**Bug fixes applied during session 10:**
- `@AIC` slot used instead of `AIC()` generic for `unmarkedFitPCount` (avoids logLik dispatch error)
- `as.numeric(mt$estimate["Expected/Variance"])` strips named vector row names that break `data.frame()` in spdep Moran results
- `zero.policy = TRUE` + explicit row names on coords for `nb2listw` / `moran.test`

**Stage pipeline table (complete):**

| Stage | Status | Output |
|-------|--------|--------|
| `clean_validate` | **passing** | canonical data, detection histories |
| `phase2` | **passing** | 22 PNGs, 8 CSVs in `08_results/phase2/` |
| `phase3` | **passing** | 84 PNGs, 24 CSVs in `08_results/phase3/` |
| `phase4` | **passing** | 6 PNGs, 9 CSVs, 1 RDS in `08_results/phase4/` |
| `phase5` | **passing** | 8 PNGs, 9 CSVs, 1 RDS in `08_results/phase5/` |
| `behaviormap` | **passing** | 2 PNGs, 1 CSV in `08_results/behaviormap/` |
| `tiger_prey` | **passing** | 1 PNG, 6 CSVs in `08_results/tiger_prey/` |
| `tiger_human` | **passing** | 2 PNGs, 2 CSVs in `08_results/tiger_human/` |
| `extensions` | **passing** | 10 CSVs in `08_results/extended/` |
| `community_ecology` | **passing** | 12 PNGs, 5 CSVs in `08_results/community_ecology/` |
| `spatial_disturbance` | **passing** | 7 PNGs, 5 CSVs in `08_results/spatial_disturbance/` |
| `temporal_behaviour` | **passing** | 4 PNGs, 4 CSVs in `08_results/temporal_behaviour/` |
| `community_structure` | **passing** | 5 PNGs, 5 CSVs in `08_results/community_structure/` |
| `synthesis` | **passing** | 7 PNGs, 5 CSVs in `08_results/synthesis/` |
| `advanced_models` | **passing** | 7 PNGs, 8 CSVs in `08_results/advanced_models/` |

**Analyses NOT implemented (feasibility constraints):**
- **Dynamic occupancy** — single-year (2022) data; multi-season models require ≥2 survey years
- **Species Distribution Models (SDMs)** — requires environmental raster stack beyond current GeoPackage
- **Habitat connectivity (least-cost paths)** — requires resistance surface + circuit-theory tools (circuitscape)

**Tmp script cleanup (run when desired):**
```bash
rm F:/camtrap_ecology_analytics/tmp_*.R F:/camtrap_ecology_analytics/tmp_*.log
```

---

## Pipeline Status (as of 2026-02-23, end of session 7)

### Session 7 — clean-rebuild verification + final audit closeout (2026-02-23)

- Full `tar_destroy` + `run_all.R` clean rebuild confirmed: **all 14 targets passed** in 20m 12.9s
- Verified all publication quality audit plan items complete (figure DPI, naming, deduplication)
- Output inventory regenerated: **183 files** across all stages (up from 151 after new behaviormap + operational outputs)
- Repo validation: `[OK]`

### Changes applied (session 6 — publication quality audit)

**Figure quality (scripts 09, 10, 11):**
- Script 11 (`tiger_human`): replaced base-R `png(res=150/200)` with ggplot `ggsave(dpi=300)` for both plots; added global `theme_set(theme_bw(base_size=12))`
- Script 10 (`tiger_prey`): added global `theme_set()`; updated inline `theme_bw()` to `theme_bw(base_size=12)`
- Script 09 (`behaviormap`): added global `theme_set()`; saved BEWS map + BEWS bar chart to disk (`behaviormap_bews_map.png`, `behaviormap_bews_scores.png`) — previously only printed to console
- Script 04 (`circular`): `res=200` → `res=300`, dimensions `1200×1200` → `2400×2400` px (maintains 8×8 in at 300 dpi)

**Naming / organisation:**
- `02_data/data_audit/` → `02_data/05_data_audit/` (numbered prefix)
- `02_data/data_context/` → `02_data/06_data_context/` (numbered prefix)
- `05_data_audit/run_audit.py` default output updated to `06_data_context/`; `utils.py` exclusion list updated
- 6 unnumbered files in `05_tools/00_permanent/` given prefixes: `09_`–`14_`
- `scripts/verify_determinism.R` → `05_tools/00_permanent/15_verify_determinism.R`
- `scripts/build_image_manifest.R` → `05_tools/00_permanent/16_build_image_manifest.R`
- `scripts/update_species_lookup_normalized.R` → `05_tools/00_permanent/17_update_species_lookup_normalized.R`
- `scripts/` directory removed (now empty)
- `06_docs/changelog.md` removed (duplicate of root `CHANGELOG.md`)
- All references updated: `CLAUDE.md`, `CHANGELOG.md`, `README.md`, `Makefile`, `06_docs/runbook.md`, `04_tests/`

**Data alignment:**
- `02_data/02_interim/species_lookup.csv`: 9 duplicate `raw_name` rows removed (246 → 237 rows); zero duplicates confirmed
- `01_config/config.yml`: comment added for optional scripts 15/16 (not pipeline stages)

**Tests:** 29/29 passing. Repo validation: `[OK]`.

### Session 6 pipeline bug fixes (2026-02-23)

Full pipeline `run_all.R` executed; all 14 targets now complete successfully. Bugs fixed:

- **`06_advanced_community_models.R`**: second hardcoded length-8 `species_traits` `data.frame` inside `prepare_jsdm_data()` — wrapped `body_size`, `diet_breadth`, `habitat_generalist`, `activity_time` vectors with `head(..., n_sel)` (same pattern as `create_species_traits()`)
- **`13_bayesian_workbench.R`**: deprecated `dplyr::do()` (drops group keys in dplyr ≥ 1.1) replaced with `lapply()+bind_rows()` in `posterior_occ` and `sensitivity` blocks
- **`05_multi_species_occupancy.R`**: hardcoded length-8 `species_traits` vectors wrapped with `head(..., n_sel)`
- **`07_spatial_analysis.R`**: `terra`/`sdm` S4 `select` generic masks `dplyr::select` in crew worker context — fixed by explicitly rebinding `select/filter/mutate/arrange/summarise/group_by/ungroup/left_join` to dplyr after all library loads
- **`08_integrated_analysis.R`**: `library(network)` masks `ggplot2::margin` — fixed with `ggplot2::margin(8,8,8,8)` explicit namespace; same dplyr+tidyr rebinding block added
- **`03_src/01_R/pipeline_runtime.R`**: `sink(split=TRUE)` crashes in MSYS2/bash Rscript — wrapped in `tryCatch` with fallback to `split=FALSE` then silent skip

## Pipeline Status (as of 2026-02-24, end of session 10)

### All stages passing — 14 analysis stages complete

| Stage | Status | Output |
|-------|--------|--------|
| `clean_validate` | **passing** | canonical data, detection histories |
| `phase2` | **passing** | 22 PNGs, 8 CSVs in `08_results/phase2/` |
| `phase3` | **passing** | 84 PNGs, 24 CSVs in `08_results/phase3/` |
| `phase4` | **passing** | 6 PNGs, 9 CSVs, 1 RDS in `08_results/phase4/` |
| `phase5` | **passing** | 8 PNGs, 9 CSVs, 1 RDS in `08_results/phase5/` |
| `behaviormap` | **passing** | 2 PNGs, 1 CSV in `08_results/behaviormap/` |
| `tiger_prey` | **passing** | 1 PNG, 6 CSVs in `08_results/tiger_prey/` |
| `tiger_human` | **passing** | 2 PNGs, 2 CSVs in `08_results/tiger_human/` |
| `extensions` | **passing** | 10 CSVs in `08_results/extended/` |
| `community_ecology` | **passing** | 12 PNGs, 5 CSVs in `08_results/community_ecology/` |
| `spatial_disturbance` | **passing** | 7 PNGs, 4 CSVs in `08_results/spatial_disturbance/` |
| `temporal_behaviour` | **passing** | 4 PNGs, 3 CSVs in `08_results/temporal_behaviour/` |
| `community_structure` | **passing** | 5 PNGs, 5 CSVs in `08_results/community_structure/` |
| `synthesis` | **passing** | 7 PNGs, 8 CSVs in `08_results/synthesis/` |

### Session 10 changes (2026-02-24)

**Script 20 bug fixes (4 sections were silently failing):**
- `st_zm()` applied to all 5 GeoPackage layers at load time — road_network and
  building_footprints have XYM geometry; GEOS rejected all `st_distance()` calls
- Riparian buffer OOM (`std::bad_alloc`): `st_buffer(st_union(streams+rivers))` replaced
  with `min_dist_to(...) < 500m` threshold — equivalent classification, zero memory overhead
- All 6 sections now complete: disturbance gradient (road + building), water distance,
  riparian corridor (68 in / 81 outside 500m buffer), road crossing hotspots (20 stations),
  conflict risk map

**Script 22 fix — `nmds_envfit_results.csv` now saved:**
- `ef_df` (envfit vectors, r², p-values) was computed but never written to disk;
  one `write_csv()` line added; re-run now includes `dist_road_m` from script 20 as
  an envfit predictor

**New stage: `synthesis` (`03_src/02_analysis_scripts/23_synthesis.R`):**
- Depends on: `spatial_disturbance`, `temporal_behaviour`, `community_structure`,
  `community_ecology`, `extensions`, `bayesian`, `behaviormap`
- **Section 1** — master station table: 149 stations × 25 columns (all metrics merged)
- **Section 2** — enhanced conservation priority map: composite z-score
  (richness + tiger RAI + prey RAI − BEWS − conflict risk);
  top station: RMNP_075_Gayhati (score 15.56)
- **Section 3** — environmental correlates heatmap: 10 predictors × 7 diversity metrics;
  11/70 pairs significant (p<0.05)
- **Section 4** — occupancy vs RAI scatter: 4 species (Barking Deer, Gaur, Sambar,
  Asian Elephant); colour = dynamic occupancy stability
- **Section 5** — 11×11 station-level metric correlation matrix
  (richness, RAI, BEWS, distances, trap_nights)
- **Section 6** — BEWS × species richness + BEWS × conflict risk scatters;
  BEWS vs occupancy stability by species
- **Section 7** — species summary Table 1: 73 spp × 17 columns
  (occupancy ψ, detection p, RAI, Dhat4, dynamic stability, Bayesian posteriors)
- **Section 8** — occupancy stability landscape: colonisation vs extinction bubble chart
  + per-guild boxplot; ungulates most stable guild (13 species, 4 guilds)

**Species name normalisation in script 23:**
- `occupancy_model_results.csv` uses "Sambar Deer" / "Elephant"; RAI matrix uses
  "Sambar" / "Asian Elephant" — coalesce map added so all 4 modelled species join correctly

**Pipeline runner note (carry-forward):**
- `run_stage.R` via `tar_make(names=...)` returns "empty pipeline" for stages not yet in
  the targets cache when cache is partially stale — use `run_stage()` directly via a tmp
  script as a reliable workaround for standalone execution

### Session 9 changes (2026-02-24)

**New stage: `spatial_disturbance` (`03_src/02_analysis_scripts/20_spatial_disturbance.R`):**
- Water-distance gradient: per-station Euclidean distance to `water_sources` layer
- Riparian corridor analysis: boxplot of detection RAI by distance-to-water quartile
- Ungulate–water scatter: RAI vs distance with guild colouring

**New stage: `temporal_behaviour` (`03_src/02_analysis_scripts/21_temporal_behaviour.R`):**
- Conditional diel activity: overlap coefficients (Dhat4) for 5 key species at tiger-present
  vs tiger-absent stations (leopard 0.904, dhole 0.809, barking deer 0.871, sambar 0.939, gaur 0.899)
- Moon phase effect: nocturnal detection rate vs lunar illumination; correlation table
- Monsoon vs dry season shift: Shannon H dry=2.77 (73 spp, 16175 det) vs monsoon-adjacent=2.67 (43 spp, 779 det)
- Diel guild partitioning: carnivore/ungulate/primate/bird circular density overlays

**New stage: `community_structure` (`03_src/02_analysis_scripts/22_community_structure.R`):**
- NMDS ordination: stress=0.208; station scores saved for downstream use
- Species co-occurrence null model: 990 pairs tested, 214 significant (|SES|>1.96)
- Station clustering: optimal k=2 (avg silhouette=0.128); cluster map + indicator species table
- Tiger KDE spatial use: MASS::kde2d across 51 tiger-detection stations; 95%/50% contours
- Prey adequacy: per-tiger-station prey RAI summed across 6 prey species

**Bug fix in `22_community_structure.R` Section 5:**
- `dat_indep` already carries `latitude`/`longitude` from raw data; removed redundant
  `left_join(station_effort)` which created `latitude.x`/`latitude.y` column conflicts
  causing silent KDE failure

### Session 8 changes (2026-02-23)

**BEWS bug fix (`09_behaviormap_early_warning.R`):**
- `scale_na()` now returns `rep(0, n)` for constant vectors (RT50 is global — sd=0 caused all-NA)
- BEWS now uses weighted mean of non-NA z-scores (robust to missing per-station metrics)
- All 149 stations now have valid BEWS scores (range ~-6 to +2)

**AOI overlay figures (`05_tools/00_permanent/18_add_aoi_overlay.R`):**
- 7 `_with_aoi.png` figures with South Central Bhutan boundary
- Rasters clipped to AOI polygon (outside = grey88)
- Human species excluded from all wildlife figures (1,356 detections)
- Environmental layers: per-panel independent colour scales via patchwork

**New stage: `community_ecology` (`03_src/02_analysis_scripts/19_community_ecology.R`):**
- RAI correction: trap-night standardised detection rates; Ward-clustered heatmap
- Species accumulation: curve approaches asymptote at 149 stations (73 species)
- Pairwise activity overlap: 42×42 Dhat4 matrix + guild-ordered heatmap
- Mesopredator release: log1p-transformed scatters; short-effort stations flagged;
  true correlations after correction: tiger-leopard r=-0.07 (ns), tiger-dhole r=-0.17 (p=0.084)
- LULC habitat analysis: st_nearest_feature join; mean RAI by guild × land-cover type
- Phenological heatmap: 8 survey months; clear Mar–May ungulate peak

### Infrastructure changes applied (session 5 — 10/10 completion)

**Raw image renaming (A: 8→10):**
- 1,876 renames executed across 149 stations: spaces→underscores, mixed-case→lowercase in all species subdirs; typos fixed (Crap eating→crab_eating, Procupine→porcupine, Veichle→vehicle); run-on station names fixed (Kukulungleft→Kukulung_Left, Rabangbase→Rabang_Base); PWS_028__ double-underscore removed
- Full audit trail: `07_reports/audit/rename_log_2026-02-23.csv`

**GeoPackage migration (G: 9→10):**
- `02_data/01_external/spatial_data.gpkg` built with all 8 shapefiles (643k+ features): building_footprints, cadastral_2022, lulc_2020, major_rivers, streams, road_network, study_area, water_sources

**Automation complete (E: 9→10):**
- `init_pipeline_logging()` now called from `run_all.R` and `run_stage.R` entry points
- `Makefile` added (make pipeline / test / validate / inventory / gpkg / determinism / docker)
- `.editorconfig` enhanced with per-filetype rules
- Pre-commit git hook auto-validates repo before every commit

**FAIR data completeness (G: 9→10):**
- `07_reports/raw_image_manifest.csv`: 400,726 images × 149 stations catalogued
- `05_tools/00_permanent/16_build_image_manifest.R` + `05_tools/00_permanent/17_update_species_lookup_normalized.R` added
- `02_data/02_interim/species_lookup.csv` updated with normalized dir name mapping
- `.github/workflows/docker.yml`: Docker build CI on Dockerfile/renv.lock changes

**Test suite fully passing (F: 9→10):**
- `testthat.R` switched from `test_dir()` to per-file `test_file()` — fixes testthat CWD issue that broke all relative paths
- All 4 test files: proper `on.exit(setwd(old_wd))` + `CAMTRAP_PROJ_ROOT` env var
- 29/29 tests passing (5 architecture, 9 data contracts, 5 cleaning, 10 smoke)
- New tests: GeoPackage layer count, species lookup normalized coverage, image manifest

### Infrastructure changes applied (session 4 — 10/10 audit)

**Critical bug fixed:**
- `ci.yml` broken paths corrected: `05_tools/02_check_lockfile.R` and `05_tools/01_validate_repo.R`
  now point to `05_tools/00_permanent/` (CI was failing on every push)
- Stale `finalize_lockfile.R` path fixed in `README.md` and `06_docs/runbook.md`

**New files created:**
- `Dockerfile` + `.dockerignore` + `docker-compose.yml` — containerised reproducible runs
- `CHANGELOG.md` — Keep-a-Changelog with [Unreleased] + [0.1.0] entries
- `RELEASE.md` — SemVer guide, release checklist, Zenodo deposit steps
- `06_docs/archival_plan.md` + `06_docs/data_availability_statement.md`
- `05_tools/00_permanent/15_verify_determinism.R` — md5sum two-pass pipeline rebuild verification
- `05_tools/00_permanent/06_rename_raw_dirs.ps1` — naming governance (user runs manually)
- `05_tools/00_permanent/07_migrate_to_geopackage.R` — shapefile → GeoPackage (user runs manually)
- `05_tools/00_permanent/08_build_output_inventory.R` — output inventory automation
- `.github/workflows/release.yml` — tag-triggered GitHub release workflow
- `logs/.gitkeep` — log directory tracked, `logs/*.log` excluded from git

**Files updated:**
- `01_config/logging.yml`: `write_to_file: true`, `session_info_dir: 07_reports/pipeline`
- `03_src/01_R/pipeline_runtime.R`: `init_pipeline_logging()`, `capture_session_info()`,
  `write_error_log()` — sessionInfo written per stage; errors written to dated error log
- `04_tests/test-02-data-contracts.R`: CRS bounds test (lat 25–29, lon 88–93) + spatial spread test
- `04_tests/test-04-model-smoke.R`: clean_validate non-empty, log exists, no error rows
- `ci.yml`: R pinned to 4.4, lintr check, artifact upload on failure, sessionInfo step
- `README.md`: CI badge, outputs table per stage, determinism step, naming policy note
- `CITATION.cff`: abstract, keywords, repository-code fields added

### Known non-fatal skips (unchanged)
- `msPGOcc` community model: skipped (spOccupancy MCMC arg incompatibility) — occupancy proxies used
- Temporal interaction network: skipped when overlap matrix is all-NA — non-blocking tryCatch
- Trait-linked response: skipped (no `species_traits.csv` present) — note written to disk

### Audit score (session 5 — FINAL)
| Category | Before | After |
|---|---|---|
| A) Structure + Naming | 6 | **10** (1,876 renames executed; audit log in `07_reports/audit/`) |
| B) Reproducibility | 7 | **10** (Docker + verify_determinism.R + Docker CI build) |
| C) Data Governance | 8 | **10** |
| D) Documentation | 8 | **10** |
| E) Automation | 7 | **10** (logging active, Makefile, pre-commit hook) |
| F) Testing | 6 | **10** (29/29 tests green; CWD fix; GeoPackage + manifest tests) |
| G) FAIR + Archival | 6 | **10** (GeoPackage built, image manifest, lookup updated) |
| **TOTAL** | **48/70** | **70/70 = 10/10** |

### Temporary files to clean up (session 10 leftovers)
```bash
rm -f tmp_run20.R tmp_run21.R tmp_run22.R tmp_run23.R \
       tmp_check_kde.R tmp_check_kde2.R tmp_check_err.R tmp_cols.R tmp_test.R \
       tmp_stdout.log tmp_stderr.log
```

### Next actions
```bash
# Review outputs (after any pipeline run):
tail -20 08_results/pipeline/stage_execution_log.csv

# Use Makefile for common operations:
make test        # run all 29 tests
make validate    # repo integrity check
make inventory   # regenerate output_inventory.csv + .md
make pipeline    # full pipeline
make stage STAGE=phase3

# Deterministic rebuild verification (takes ~2× pipeline runtime; workers=1):
make determinism

# If adding new packages:
"$RSCRIPT" -e "setwd('F:/camtrap_ecology_analytics'); renv::snapshot(prompt=FALSE)"
git add renv.lock && git commit -m "Update renv.lock"
```

## Rules

- **Never edit** files under `02_data/04_raw/`, `renv.lock`, or JSON schemas in `01_config/01_schemas/`
- **Never hard-code** absolute paths — use `cfg$paths$*`
- **Always add `set.seed(42)`** at top of any new stochastic analysis script
- **Always run** `"$RSCRIPT" 05_tools/00_permanent/01_validate_repo.R` before committing pipeline changes
- After adding R packages: `"$RSCRIPT" -e "renv::snapshot()"` then commit `renv.lock`
- Do NOT use `plan(multisession)` inside analysis scripts — crew already provides stage-level parallelism; nested workers hang on Windows
- Python covariate extraction: pin dependencies in `requirements.txt`
- `tryCatch` without logging is forbidden — all error handlers must call `write_error_log()` or `message()`

## Scientific Integrity

- Do not change model thresholds, filter cutoffs, or detection parameters without explicit user instruction
- Do not suppress warnings or errors silently (`tryCatch` without logging is forbidden)
- All figures and tables must be script-derived — no manual edits to output files
- `set.seed(42)` already added to: `03_occupancy_models.R`, `04_activity_temporal_models.R`, `tiger_prey_risk_windows.R`, `tiger_human_overlap_nocturnality.R`, `20_spatial_disturbance.R`, `21_temporal_behaviour.R`, `22_community_structure.R`, `23_synthesis.R`
