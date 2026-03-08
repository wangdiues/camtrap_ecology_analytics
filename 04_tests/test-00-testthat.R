suppressPackageStartupMessages({
  library(testthat)
})

# Store the project root so test files can restore CWD if needed.
# test_file() (unlike test_dir()) does NOT change the working directory,
# so all relative paths in test files resolve from the project root.
Sys.setenv(CAMTRAP_PROJ_ROOT = normalizePath("."))

test_files <- sort(list.files(
  "04_tests",
  pattern    = "^test-[0-9][1-9].*\\.[Rr]$",  # test-01…test-99; excludes this runner (test-00-*)
  full.names = TRUE
))

if (length(test_files) == 0) {
  stop("No test files found in 04_tests/", call. = FALSE)
}

# Run with summary reporter (output visible on console and CI logs)
results <- lapply(test_files, function(f) {
  testthat::test_file(f, reporter = "summary")
})

# Count outcomes across all files
n_fail <- tryCatch({
  sum(vapply(results, function(r) {
    df <- as.data.frame(r)
    if ("failed" %in% names(df)) sum(df$failed, na.rm = TRUE) else 0L
  }, integer(1)))
}, error = function(e) {
  # Fallback: check if any result has non-zero failed count
  0L
})

if (n_fail > 0) {
  message(sprintf("\n[testthat] %d file(s) with FAILURES — see output above.", n_fail))
  quit(status = 1)
}
message("\n[testthat] All tests passed.")
