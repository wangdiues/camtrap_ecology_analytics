# Contributing

Guidelines for contributing to the camera trap ecology analytics pipeline.

## Quick Start

1. Clone the repository:

```bash
git clone https://github.com/wangdiues/camtrap_ecology_analytics.git
cd camtrap_ecology_analytics
```

2. Install R dependencies (requires R 4.4.0):

```r
install.packages("renv", repos = "https://cloud.r-project.org")
renv::consent(TRUE)
renv::restore(prompt = FALSE)
```

3. Run the test suite:

```bash
Rscript 04_tests/test-00-testthat.R
```

4. Validate repository integrity:

```bash
Rscript 05_tools/00_permanent/01_validate_repo.R
```

## Development Workflow

1. Create a branch from `main`:

```bash
git checkout -b feature/my-change main
```

2. Make your changes.

3. Run the test suite and repo validation:

```bash
Rscript 04_tests/test-00-testthat.R
Rscript 05_tools/00_permanent/01_validate_repo.R
```

4. Commit with a clear message (see commit format below).

5. Open a pull request against `main`.

## Adding a New Pipeline Stage

To add a new analysis stage to the pipeline:

1. **Create the analysis script** in `03_src/02_analysis_scripts/` with the next available number prefix (e.g., `26_my_analysis.R`). Include `set.seed(42)` at the top if the script uses any stochastic methods.

2. **Register the stage** in `03_src/01_R/stage_registry.R` by adding an entry to the `ct_stage_map()` named vector:

```r
my_stage = "stage_my_stage"
```

3. **Add the stage to configuration** in `01_config/config.yml` under the `stages:` key:

```yaml
my_stage:
  scripts:
    - 26_my_analysis.R
```

4. **Add the stage to the targets DAG** in `03_src/03_pipelines/_targets.R` by adding a dependency entry to `stage_deps`:

```r
my_stage = c("stage_clean_validate")  # list upstream dependencies
```

5. **Run the stage** to verify it works:

```bash
Rscript -e "setwd('F:/camtrap_ecology_analytics'); source('03_src/01_R/pipeline_runtime.R'); cfg <- load_project_config(); run_stage('my_stage', cfg)"
```

6. **Add tests** in `04_tests/` if the stage produces outputs that can be validated.

7. **Update CHANGELOG.md** with a summary of the new stage.

## Code Style

- Follow tidyverse style conventions.
- Use `set.seed(42)` at the top of any script that uses stochastic methods (bootstrapping, MCMC, random sampling).
- Use `theme_bw(base_size = 12)` for ggplot figures (or set globally with `theme_set(theme_bw(base_size = 12))`).
- Save figures at 300 DPI using `ggsave(dpi = 300)`.
- Use `cfg$paths$*` for all file paths; never hard-code absolute paths.
- Wrap error-prone code in `tryCatch()` with a call to `write_error_log()` or `message()`. Silent error suppression is not permitted.
- Do not use `plan(multisession)` inside analysis scripts. The crew controller handles stage-level parallelism.

## Testing

- Test files live in `04_tests/` and use the `testthat` framework.
- Run all tests: `Rscript 04_tests/test-00-testthat.R`
- When adding a new test file, follow the naming convention `test-NN-description.R`.
- Tests should set and restore the working directory using `on.exit(setwd(old_wd))`.

## Commit Message Format

Use a short summary line (imperative mood, under 72 characters), followed by a blank line and an optional body with details:

```
Add station-level prey adequacy analysis

Compute summed prey RAI across 6 prey species for each tiger-detection
station. Output saved to 08_results/community_structure/.
```

Prefix the summary with a verb: `Add`, `Fix`, `Update`, `Remove`, `Refactor`.

## Pull Request Checklist

Before submitting a pull request, verify:

- [ ] All tests pass (`Rscript 04_tests/test-00-testthat.R`)
- [ ] Repo validation passes (`Rscript 05_tools/00_permanent/01_validate_repo.R`)
- [ ] No temporary files (`tmp_*.R`, `tmp_*.log`) are included
- [ ] `CHANGELOG.md` is updated with a summary of changes
- [ ] New R packages (if any) are captured: `Rscript -e "renv::snapshot(prompt=FALSE)"` and `renv.lock` is committed
- [ ] Figures use 300 DPI and `theme_bw(base_size = 12)`
- [ ] Any new stochastic code includes `set.seed(42)`

## Files You Should Not Edit

- `02_data/04_raw/` -- raw data is immutable
- `renv.lock` -- managed by `renv::snapshot()`; do not edit manually
- `01_config/01_schemas/` -- JSON schemas are fixed contracts
