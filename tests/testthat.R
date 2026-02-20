suppressPackageStartupMessages({
  library(testthat)
})

test_dir("tests", reporter = "summary", pattern = "^test-.*\\.[Rr]$")
