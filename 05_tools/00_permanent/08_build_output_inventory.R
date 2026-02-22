#!/usr/bin/env Rscript
# 08_build_output_inventory.R
# Scans 08_results/ recursively and writes:
#   07_reports/output_inventory.csv  — tabular inventory
#   07_reports/output_inventory.md   — Markdown table grouped by stage
#
# USAGE (from repo root):
#   Rscript 05_tools/00_permanent/08_build_output_inventory.R

RESULTS_DIR <- "08_results"
REPORT_DIR  <- "07_reports"

dir.create(REPORT_DIR, recursive = TRUE, showWarnings = FALSE)

files <- list.files(RESULTS_DIR, recursive = TRUE, full.names = TRUE)
files <- files[!file.info(files)$isdir %in% TRUE]

if (length(files) == 0) {
  message("[inventory] No output files found in ", RESULTS_DIR)
  quit(status = 0)
}

fi <- file.info(files)

# Derive stage from top-level subdir under 08_results/
stage_from_path <- function(path) {
  rel <- sub(paste0("^", RESULTS_DIR, "/"), "", path)
  parts <- strsplit(rel, "/")[[1]]
  if (length(parts) >= 1) parts[1] else "."
}

inv <- data.frame(
  path          = sub(paste0("^", RESULTS_DIR, "/"), "", files),
  type          = tools::file_ext(files),
  size_kb       = round(fi$size / 1024, 1),
  stage         = sapply(files, stage_from_path),
  modified_date = format(fi$mtime, "%Y-%m-%d"),
  stringsAsFactors = FALSE
)
inv <- inv[order(inv$stage, inv$path), ]
rownames(inv) <- NULL

# CSV
csv_path <- file.path(REPORT_DIR, "output_inventory.csv")
write.csv(inv, csv_path, row.names = FALSE)
message(sprintf("[inventory] CSV written: %s (%d files)", csv_path, nrow(inv)))

# Markdown grouped by stage
md_lines <- c("# Output Inventory", "",
              sprintf("_Generated %s — %d files in `%s/`_",
                      format(Sys.Date(), "%Y-%m-%d"), nrow(inv), RESULTS_DIR), "")

for (stg in unique(inv$stage)) {
  sub_inv <- inv[inv$stage == stg, ]
  md_lines <- c(md_lines,
    sprintf("## %s", stg), "",
    "| File | Type | Size (KB) | Modified |",
    "|---|---|---|---|"
  )
  for (i in seq_len(nrow(sub_inv))) {
    row <- sub_inv[i, ]
    md_lines <- c(md_lines,
      sprintf("| `%s` | %s | %s | %s |",
              row$path, toupper(row$type), row$size_kb, row$modified_date))
  }
  md_lines <- c(md_lines, "")
}

md_path <- file.path(REPORT_DIR, "output_inventory.md")
writeLines(md_lines, md_path)
message(sprintf("[inventory] Markdown written: %s", md_path))
