setwd("F:/camtrap_ecology_analytics")
pkgs_needed <- c("activity", "mixtools", "mgcv", "ggridges", "plotly")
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
