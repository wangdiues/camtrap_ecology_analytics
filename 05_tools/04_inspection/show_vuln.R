df <- read.csv("08_results/tiger_prey/tiger_prey_vulnerability_index.csv")
cat("Columns:", paste(names(df), collapse=", "), "\n\n")
cols <- c("species_next","n_prey","overlap","ci_lower","ci_upper",
          "median_lag","prop_short","vulnerability_index")
cols <- cols[cols %in% names(df)]
out <- df[order(-df$vulnerability_index), cols]
print(out, row.names = FALSE, digits = 3)
