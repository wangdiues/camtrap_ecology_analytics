cat("=== HUMAN PRESSURE GRADIENT MODELS (QuasiPoisson GLM) ===\n\n")
df <- read.csv("08_results/extended/human_gradient_models.csv")
print(df, row.names = FALSE, digits = 4)

cat("\n\n=== STATION SUMMARY (for context) ===\n")
ss <- read.csv("08_results/extended/station_summary_extended.csv")
cat("Stations:", nrow(ss), "\n")
cat("Human rate range:", round(min(ss$human_rate_100d), 2), "to",
    round(max(ss$human_rate_100d), 2), "events/100d\n")
cat("Tiger rate range:", round(min(ss$tiger_rate_100d), 2), "to",
    round(max(ss$tiger_rate_100d), 2), "events/100d\n")
cat("Prey rate range: ", round(min(ss$prey_rate_100d), 2), "to",
    round(max(ss$prey_rate_100d), 2), "events/100d\n\n")

cat("Spearman correlations with human_rate_100d:\n")
cat("  Tiger:", round(cor(ss$human_rate_100d, ss$tiger_rate_100d,
                          method="spearman", use="complete.obs"), 3), "\n")
cat("  Prey: ", round(cor(ss$human_rate_100d, ss$prey_rate_100d,
                          method="spearman", use="complete.obs"), 3), "\n")
