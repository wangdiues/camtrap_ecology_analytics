setwd("F:/camtrap_ecology_analytics")
t0 <- proc.time()
all_files <- list.files(".", recursive = TRUE, full.names = TRUE, all.files = FALSE, no.. = TRUE)
elapsed <- (proc.time() - t0)["elapsed"]
message(sprintf("list.files took %.1f seconds, found %d files", elapsed, length(all_files)))
