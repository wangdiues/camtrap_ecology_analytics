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
  "config/config.yml",
  "src/pipelines/_targets.R",
  ".gitignore",
  "LICENSE",
  "CITATION.cff",
  "docs/runbook.md",
  "docs/model_registry.md",
  "HISTORY.md",
  "tools/02_check_lockfile.R"
)
invisible(lapply(critical, assert_non_empty))

schemas <- c(
  "config/schemas/cleaned_data.schema.json",
  "config/schemas/record_table.schema.json",
  "config/schemas/station_metadata.schema.json"
)
invisible(lapply(schemas, assert_non_empty))

tests <- c(
  "tests/testthat.R",
  "tests/test-01-architecture.R",
  "tests/test-02-data-contracts.R",
  "tests/test-03-cleaning-rules.R",
  "tests/test-04-model-smoke.R"
)
invisible(lapply(tests, assert_non_empty))

cat("[OK] repository validation passed\n")
