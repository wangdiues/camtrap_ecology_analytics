df <- read.csv("08_results/extended/conservation_priority_sites.csv")
cols <- c("station","lat","lon","trap_days","species_richness","chao1",
          "tiger_rate_100d","human_rate_100d","mean_turnover","priority_score","priority_rank")
cols <- cols[cols %in% names(df)]
out <- df[order(df$priority_rank), cols]
print(out, row.names = FALSE, digits = 3)
