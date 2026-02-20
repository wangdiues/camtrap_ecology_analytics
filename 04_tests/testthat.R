suppressPackageStartupMessages({
  library(testthat)
})

test_dir("04_tests", reporter = "summary", pattern = "^test-.*\\.[Rr]$")
