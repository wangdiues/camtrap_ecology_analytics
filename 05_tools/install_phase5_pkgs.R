setwd("F:/camtrap_ecology_analytics")
# Packages needed for scripts 08-12 not already covered by install_phase4_pkgs.R
pkgs_needed <- c(
  "tidyverse",    # meta-package needed for library(tidyverse) in scripts 09-11
  "gstat",        # geostatistics for script 07
  "biomod2",      # ensemble SDMs (CRAN-only, no Java needed for basic use)
  "dismo",        # species distribution modeling
  "purrr",        # functional programming (usually installed but ensure)
  "tibble",       # tibble package
  "stringr"       # string manipulation
)
installed <- installed.packages()[,"Package"]
to_install <- pkgs_needed[!pkgs_needed %in% installed]
if (length(to_install) == 0) {
  message("All packages already installed.")
} else {
  message("Installing via renv: ", paste(to_install, collapse = ", "))
  renv::install(to_install)
  renv::snapshot(prompt = FALSE)
  message("Done.")
}
