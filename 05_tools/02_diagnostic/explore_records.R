################################################################################
# explore_records.R  — Quick EDA on the camtrapR record table
################################################################################

rt <- read.csv(
  "F:/camtrap_ecology_analytics/02_data/03_processed/camtrap_records/record_table/recordTable_final.csv",
  stringsAsFactors = FALSE
)

cat("=== RECORD TABLE SUMMARY ===\n")
cat("Total records :", nrow(rt), "\n")
cat("Stations      :", length(unique(rt$Station)), "\n")
cat("Date range    :", min(rt$Date, na.rm = TRUE), "to", max(rt$Date, na.rm = TRUE), "\n\n")

cat("=== RAW SPECIES LIST (", length(unique(rt$Species)), "names) ===\n")
sp_counts <- sort(table(rt$Species), decreasing = TRUE)
df_sp <- data.frame(
  species = names(sp_counts),
  n_records = as.integer(sp_counts),
  stringsAsFactors = FALSE
)
print(df_sp, row.names = FALSE)

cat("\n=== TOP 20 STATIONS BY RECORDS ===\n")
st_counts <- sort(table(rt$Station), decreasing = TRUE)[1:20]
print(as.data.frame(st_counts))

cat("\n=== RECORDS PER MONTH ===\n")
rt$YearMonth <- substr(rt$Date, 1, 7)
print(sort(table(rt$YearMonth)))

# Write species list to CSV for review
write.csv(df_sp,
  "F:/camtrap_ecology_analytics/02_data/06_data_context/raw_species_counts.csv",
  row.names = FALSE
)
cat("\nWrote: 02_data/06_data_context/raw_species_counts.csv\n")
