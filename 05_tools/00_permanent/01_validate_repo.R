args <- commandArgs(trailingOnly = TRUE)

fail <- function(msg) {
  cat(sprintf("[FAIL] %s\n", msg))
  quit(status = 1)
}

assert_non_empty <- function(path) {
  if (!file.exists(path)) fail(sprintf("Missing file: %s", path))
  size <- file.info(path)$size
  if (is.na(size) || size <= 0) fail(sprintf("File is empty: %s", path))
}

critical <- c(
  "README.md",
  "01_config/config.yml",
  "03_src/03_pipelines/_targets.R",
  ".gitignore",
  "LICENSE",
  "CITATION.cff",
  # 06_docs/ is excluded from git (archived separately); skip runbook/registry checks
  "HISTORY.md",
  "05_tools/00_permanent/02_check_lockfile.R"
)
invisible(lapply(critical, assert_non_empty))

schemas <- c(
  "01_config/01_schemas/cleaned_data.schema.json",
  "01_config/01_schemas/record_table.schema.json",
  "01_config/01_schemas/station_metadata.schema.json"
)
invisible(lapply(schemas, assert_non_empty))

tests <- c(
  "04_tests/test-00-testthat.R",
  "04_tests/test-01-architecture.R",
  "04_tests/test-02-data-contracts.R",
  "04_tests/test-03-cleaning-rules.R",
  "04_tests/test-04-model-smoke.R"
)
invisible(lapply(tests, assert_non_empty))

# Check output sizes (warn on bloated files)
output_files <- list.files("08_results", pattern = "\\.(png|csv|rds)$",
                           recursive = TRUE, full.names = TRUE)
if (length(output_files) > 0) {
  sizes <- file.info(output_files)$size
  large_png <- output_files[grepl("\\.png$", output_files) & sizes > 5 * 1024 * 1024]
  large_csv <- output_files[grepl("\\.csv$", output_files) & sizes > 10 * 1024 * 1024]
  if (length(large_png) > 0) cat(sprintf("[WARN] %d PNG(s) > 5MB\n", length(large_png)))
  if (length(large_csv) > 0) cat(sprintf("[WARN] %d CSV(s) > 10MB\n", length(large_csv)))
}

cat("[OK] repository validation passed\n")
