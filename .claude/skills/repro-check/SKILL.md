# Skill: repro-check

Verify reproducibility of the pipeline and flag gaps that could cause non-deterministic results.

## Trigger

User says `/repro-check` or asks to "check reproducibility" / "verify seeds".

## Steps

1. **Seeds** — grep all `.R` files under `src/` for `set.seed(`. Report any stochastic scripts missing it.
   Stochastic indicators: `sample(`, `rnorm(`, `rbinom(`, `runif(`, `jags`, `stan`, `mcmc`, `randomForest`, `ranger`, `occupancy`.
2. **R environment** — confirm `renv.lock` exists and is committed (`git status renv.lock`).
3. **Python environment** — check for `requirements.txt`; flag as MISSING if absent.
4. **Hard-coded paths** — grep `src/` for string literals matching `/home/`, `/Users/`, `/mnt/`, `C:\\`; report hits.
5. **Dual run test** — if user confirms, run `Rscript run_stage.R clean_validate` twice and diff `data/raw/station_metadata/camera_trap_data_cleaned.csv` checksums.
6. **Lockfile currency** — check if any `.R` file under `src/` is newer than `renv.lock`; warn if so.
7. Write summary to `reports/repro/repro_check_<YYYY-MM-DD>.md`.

## Output

- `reports/repro/repro_check_<YYYY-MM-DD>.md`
- Console table: PASS / WARN / FAIL per check

## Notes

- Do not add `set.seed()` to scripts automatically — flag and ask the user to confirm placement.
- A missing `requirements.txt` is a WARN, not a FAIL (Python script is optional).
