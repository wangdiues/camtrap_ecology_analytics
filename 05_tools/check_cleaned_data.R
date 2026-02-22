################################################################################
# check_cleaned_data.R — Quick summary of camera_trap_data_cleaned.csv
################################################################################

f <- "F:/camtrap_ecology_analytics/02_data/04_raw/station_metadata/camera_trap_data_cleaned.csv"
d <- read.csv(f, stringsAsFactors = FALSE)

cat("=== camera_trap_data_cleaned.csv ===\n")
cat("Rows     :", nrow(d), "\n")
cat("Columns  :", paste(names(d), collapse = ", "), "\n")
cat("Stations :", length(unique(d$station)), "\n")
cat("Species  :", length(unique(d$Species)), "\n")
cat("Dates    :", min(d$Date, na.rm = TRUE), "to", max(d$Date, na.rm = TRUE), "\n\n")

cat("=== SPECIES COUNTS (camera_trap_data_cleaned.csv) ===\n")
sp <- sort(table(d$Species), decreasing = TRUE)
print(as.data.frame(sp))

cat("\n=== DATE ANOMALIES ===\n")
dates <- as.Date(d$Date)
cat("Pre-2020 records:\n")
odd <- d[!is.na(dates) & dates < as.Date("2020-01-01"), c("station","Species","Date")]
print(odd)

cat("Post-2025 records:\n")
future <- d[!is.na(dates) & dates > as.Date("2025-01-01"), c("station","Species","Date")]
print(future)
