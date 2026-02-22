df <- read.csv("08_results/extended/dynamic_occupancy_proxy.csv")
df <- df[order(-df$occupancy_stability), ]
cat("Species with >=100 independent detections included.\n")
cat("colonization = prob. empty->occupied; extinction = prob. occupied->empty\n")
cat("occupancy_stability = 1 - extinction\n\n")
print(df, row.names = FALSE, digits = 3)
