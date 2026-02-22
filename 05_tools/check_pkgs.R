pkgs <- c("ggplot2","dplyr","lubridate","readr","tidyr","viridis","sf",
          "rnaturalearth","rnaturalearthdata","gridExtra","circular","vegan",
          "overlap","ggmap","scales","patchwork","knitr")
installed <- installed.packages()[,"Package"]
status <- data.frame(
  package = pkgs,
  installed = pkgs %in% installed,
  stringsAsFactors = FALSE
)
print(status, row.names = FALSE)
