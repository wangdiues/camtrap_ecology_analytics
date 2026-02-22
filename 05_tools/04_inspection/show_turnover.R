cat("=== STATION TURNOVER SUMMARY (mean Jaccard dissimilarity) ===\n\n")
st <- read.csv("08_results/extended/station_turnover_summary.csv")
st <- st[order(-st$mean_turnover), ]
print(st, row.names = FALSE, digits = 3)

cat("\n\n=== TEMPORAL TURNOVER BY TRANSITION (all station-month pairs) ===\n\n")
tv <- read.csv("08_results/extended/temporal_turnover_jaccard.csv")
cat("Total transitions:", nrow(tv), "\n")
cat("Mean Jaccard dissimilarity:", round(mean(tv$jaccard_dissimilarity, na.rm=TRUE), 3), "\n")
cat("SD:                        ", round(sd(tv$jaccard_dissimilarity, na.rm=TRUE), 3), "\n")
cat("Range:                     ", round(min(tv$jaccard_dissimilarity, na.rm=TRUE), 3),
    "to", round(max(tv$jaccard_dissimilarity, na.rm=TRUE), 3), "\n\n")

cat("Distribution of dissimilarity:\n")
print(round(quantile(tv$jaccard_dissimilarity, c(0,.1,.25,.5,.75,.9,1), na.rm=TRUE), 3))

cat("\nMonthly transitions (all stations pooled):\n")
tv$month_from <- as.Date(tv$month_from)
monthly <- aggregate(jaccard_dissimilarity ~ month_from, data=tv,
                     FUN=function(x) round(mean(x, na.rm=TRUE), 3))
monthly <- monthly[order(monthly$month_from), ]
print(monthly, row.names=FALSE)
