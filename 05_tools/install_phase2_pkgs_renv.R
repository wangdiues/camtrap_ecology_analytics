# Install missing phase2 packages via renv
setwd("F:/camtrap_ecology_analytics")

pkgs_needed <- c("viridis","rnaturalearth","rnaturalearthdata",
                 "gridExtra","circular","vegan","overlap","ggmap","patchwork")

installed <- installed.packages()[,"Package"]
to_install <- pkgs_needed[!pkgs_needed %in% installed]

if (length(to_install) == 0) {
  message("All packages already installed.")
} else {
  message("Installing via renv: ", paste(to_install, collapse = ", "))
  renv::install(to_install)
  message("Done. Updating renv.lock ...")
  renv::snapshot(prompt = FALSE)
  message("renv.lock updated.")
}
