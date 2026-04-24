## camtrap_ecology_analytics — common operations
## Usage: make <target>
## All R commands use the repo-local renv library.

RSCRIPT := $(shell which Rscript 2>/dev/null || echo "C:/Program Files/R/R-4.4.0/bin/Rscript.exe")

.PHONY: all pipeline reproduce stage test validate inventory sync-layout \
        docker-build docker-run gpkg determinism determinism-quick \
        preflight benchmark hash elevation bioclim \
        snapshot lockfile clean-cache help

## Default: run full pipeline
all: pipeline

## Run the full targets pipeline
pipeline:
	$(RSCRIPT) run_all.R

## Run pipeline + inventory rebuild + collaborator-facing layout sync
reproduce:
	powershell -ExecutionPolicy Bypass -File scripts/run_reproducible_pipeline.ps1

## Run a single stage: make stage STAGE=phase3
stage:
	$(RSCRIPT) run_stage.R $(STAGE)

## Run all tests
test:
	$(RSCRIPT) 04_tests/test-00-testthat.R

## Run repository integrity validation
validate:
	$(RSCRIPT) 05_tools/00_permanent/01_validate_repo.R

## Rebuild output inventory (07_reports/output_inventory.csv + .md)
inventory:
	$(RSCRIPT) 05_tools/00_permanent/08_build_output_inventory.R

## Refresh root-level results/ and manuscript/ mirrors
sync-layout:
	powershell -ExecutionPolicy Bypass -File scripts/sync_repo_layout.ps1

## Migrate shapefiles to GeoPackage
gpkg:
	$(RSCRIPT) 05_tools/00_permanent/07_migrate_to_geopackage.R

## Verify deterministic rebuild (runs pipeline twice, compares checksums)
## WARNING: takes 2× pipeline runtime and requires workers=1 in _targets.R
determinism:
	$(RSCRIPT) 05_tools/00_permanent/15_verify_determinism.R

## Snapshot current packages into renv.lock
snapshot:
	$(RSCRIPT) -e "renv::snapshot(prompt=FALSE)"

## Finalize lockfile after dependency changes
lockfile:
	$(RSCRIPT) 05_tools/00_permanent/12_finalize_lockfile.R

## Clear the targets cache
clean-cache:
	$(RSCRIPT) -e "targets::tar_destroy(ask=FALSE)"

## Build Docker image
docker-build:
	docker build -t camtrap_ecology_analytics:latest .

## Run pipeline in Docker container
docker-run:
	docker compose up

## Quick determinism check on a single stage: make determinism-quick STAGE=phase2
determinism-quick:
	$(RSCRIPT) 05_tools/00_permanent/21_verify_determinism_quick.R $(STAGE)

## Preflight environment check
preflight:
	$(RSCRIPT) 05_tools/00_permanent/19_preflight_check.R

## Hash input data files
hash:
	$(RSCRIPT) 05_tools/00_permanent/20_input_data_hashing.R

## Run pipeline benchmark with per-stage timings
benchmark:
	$(RSCRIPT) 05_tools/00_permanent/22_benchmark_pipeline.R

## Extract DEM elevation for all stations → 02_data/02_interim/station_elevation.csv
elevation:
	$(RSCRIPT) 05_tools/00_permanent/23_extract_dem_elevation.R

## Extract WorldClim bioclim covariates for all stations → 02_data/02_interim/station_bioclim.csv
bioclim:
	$(RSCRIPT) 05_tools/00_permanent/24_extract_bioclim_covariates.R

## Show available targets
help:
	@grep -E '^## ' $(MAKEFILE_LIST) | sed 's/## //'
