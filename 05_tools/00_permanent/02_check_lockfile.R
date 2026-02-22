lockfile <- "renv.lock"

fail <- function(msg) {
  cat(sprintf("[FAIL] %s\n", msg))
  quit(status = 1)
}

if (!file.exists(lockfile)) {
  fail("Missing renv.lock")
}

txt <- paste(readLines(lockfile, warn = FALSE), collapse = "\n")

if (grepl('"Packages"\\s*:\\s*\\{\\s*\\}', txt, perl = TRUE)) {
  fail("renv.lock has an empty Packages block")
}

required <- c("renv", "yaml", "testthat", "targets", "crew", "furrr")
for (pkg in required) {
  pattern <- sprintf('"%s"\\s*:', pkg)
  if (!grepl(pattern, txt, perl = TRUE)) {
    fail(sprintf("renv.lock missing required package entry: %s", pkg))
  }
}

cat("[OK] renv.lock sanity check passed\n")
