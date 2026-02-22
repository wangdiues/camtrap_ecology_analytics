pkgs_needed <- c("viridis","rnaturalearth","rnaturalearthdata",
                 "gridExtra","circular","vegan","overlap","ggmap","patchwork")

installed <- installed.packages()[,"Package"]
to_install <- pkgs_needed[!pkgs_needed %in% installed]

if (length(to_install) == 0) {
  message("All packages already installed.")
} else {
  message("Installing: ", paste(to_install, collapse = ", "))
  install.packages(to_install, dependencies = TRUE, repos = "https://cloud.r-project.org")
  message("Installation complete.")
}
