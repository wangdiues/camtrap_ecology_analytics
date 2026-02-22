setwd("F:/camtrap_ecology_analytics")
# Phase 4-5 packages installable from CRAN without external system dependencies
pkgs_needed <- c(
  # Phase 4 script 05 (multi-species occupancy)
  "spOccupancy", "MCMCvis", "coda", "ggcorrplot",
  # Phase 4 script 06 (community models) - JAGS-based (JAGS 4.3.1 is installed)
  "rjags", "R2jags", "boral",
  # Phase 5 spatial (script 07)
  "terra", "spdep", "sp", "raster", "randomForest", "gbm",
  "igraph", "gdistance", "RColorBrewer",
  # Common utilities
  "janitor", "kableExtra", "cluster", "boot", "factoextra",
  "FactoMineR", "betareg", "entropy", "mice", "VIM",
  "network", "ggnetwork", "forcats", "DT",
  # Additional analysis
  "spatstat.geom", "doParallel", "foreach"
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
