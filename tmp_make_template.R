setwd('F:/camtrap_ecology_analytics')

# Species to include in annotation template
# Tiger: stripe patterns (standard individual ID)
# Common Leopard: rosette patterns (standard individual ID)
# Gaur: ear notches + body marks (feasible but harder; optional)
target_species <- c("tiger", "common_leopard")

img_root <- "02_data/04_raw/images"
all_rows  <- list()

for (sp in target_species) {
  # Find all jpg files for this species across all stations
  imgs <- list.files(file.path(img_root), pattern = "\\.jpg$",
                     recursive = TRUE, full.names = TRUE)
  imgs <- imgs[grepl(paste0("/", sp, "/"), imgs, ignore.case = TRUE)]

  cat(sprintf("%-20s : %d images\n", sp, length(imgs)))

  for (img_path in imgs) {
    parts <- strsplit(basename(img_path), "-")[[1]]

    # Filename format: {station}-{YYYY-MM-DD}_{HH-MM-SS}-{camID}.jpg
    # e.g. PWS_001_Chakamari-2022-03-31_14-43-15-CA700701.jpg
    fname <- tools::file_path_sans_ext(basename(img_path))

    # Extract date/time via regex
    dt_match <- regmatches(fname, regexpr("\\d{4}-\\d{2}-\\d{2}_\\d{2}-\\d{2}-\\d{2}", fname))
    date_str  <- if (length(dt_match) > 0) substr(dt_match, 1, 10)             else NA_character_
    time_str  <- if (length(dt_match) > 0) gsub("-", ":", substr(dt_match, 12, 19)) else NA_character_

    # Station = folder two levels up from image
    station   <- basename(dirname(dirname(img_path)))

    # Camera ID = last hyphen-separated segment before .jpg
    cam_id    <- gsub("\\.jpg$", "", tail(strsplit(fname, "-")[[1]], 1))

    all_rows[[length(all_rows) + 1]] <- data.frame(
      image_path    = img_path,
      station       = station,
      species       = sp,
      date          = date_str,
      time          = time_str,
      camera_id     = cam_id,
      individual_id = NA_character_,   # <-- USER FILLS THIS IN
      flank_visible = NA_character_,   # LEFT / RIGHT / BOTH / UNKNOWN
      image_quality = NA_character_,   # GOOD / POOR / UNUSABLE
      notes         = NA_character_,
      stringsAsFactors = FALSE
    )
  }
}

template <- do.call(rbind, all_rows)

# Sort: species → station → date → time
template <- template[order(template$species, template$station,
                           template$date, template$time), ]

# Group burst shots: images within 30 seconds at same station = same detection event
# Add a burst_group column so annotator knows they're the same animal
template$datetime_sec <- as.numeric(as.POSIXct(
  paste(template$date, template$time), format = "%Y-%m-%d %H:%M:%S", tz = "UTC"
))
template$burst_group <- NA_integer_
grp <- 0L
for (i in seq_len(nrow(template))) {
  if (i == 1) {
    grp <- grp + 1L
    template$burst_group[i] <- grp
    next
  }
  same_stn <- template$station[i] == template$station[i - 1]
  same_sp  <- template$species[i]  == template$species[i - 1]
  dt_secs  <- abs(template$datetime_sec[i] - template$datetime_sec[i - 1])
  if (same_stn && same_sp && !is.na(dt_secs) && dt_secs <= 30) {
    template$burst_group[i] <- grp
  } else {
    grp <- grp + 1L
    template$burst_group[i] <- grp
  }
}
template$datetime_sec <- NULL  # remove helper column

out_path <- "02_data/02_interim/individual_id_annotation_template.csv"
write.csv(template, out_path, row.names = FALSE, na = "")

cat(sprintf("\nTemplate written: %s\n", out_path))
cat(sprintf("Total images : %d\n", nrow(template)))
cat(sprintf("Tiger        : %d images\n", sum(template$species == "tiger")))
cat(sprintf("Leopard      : %d images\n", sum(template$species == "common_leopard")))
cat(sprintf("Burst groups : %d detection events\n", max(template$burst_group, na.rm = TRUE)))
cat("\nINSTRUCTIONS for annotation:\n")
cat("  1. Open this CSV in Excel alongside your image viewer\n")
cat("  2. Images within the same burst_group are burst shots of the same visit\n")
cat("     — assign the same individual_id to all rows in a burst_group\n")
cat("  3. individual_id format: TIGER_001, TIGER_002 ... or LEO_001, LEO_002 ...\n")
cat("  4. flank_visible: LEFT / RIGHT / BOTH / UNKNOWN\n")
cat("  5. image_quality: GOOD / POOR / UNUSABLE\n")
cat("  6. Save as individual_id_annotation_template.csv when done\n")
cat("  7. Run 25_mark_recapture.R — it reads this file automatically\n")
