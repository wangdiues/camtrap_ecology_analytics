cat("=== TIGER-HUMAN ACTIVITY OVERLAP ===\n\n")
ov <- read.csv("08_results/tiger_human/tiger_human_overlap_results.csv")
print(ov, row.names = FALSE, digits = 3)

cat("\n\n=== BETA REGRESSION: NOCTURNALITY ~ HUMAN RATE ===\n\n")
cat(readLines("08_results/tiger_human/beta_reg_nocturnality_human.txt"), sep = "\n")

cat("\n\n=== STATION NOCTURNALITY SUMMARY ===\n\n")
noct <- read.csv("08_results/tiger_human/station_nocturnality_human.csv")
cols <- c("station","tiger_events","night_events","nocturnality_raw","human_rate","tiger_rate")
cols <- cols[cols %in% names(noct)]
noct <- noct[order(-noct$nocturnality_raw), cols]
print(noct, row.names = FALSE, digits = 3)
