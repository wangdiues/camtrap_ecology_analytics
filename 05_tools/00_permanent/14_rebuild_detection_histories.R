################################################################################
# rebuild_detection_histories.R
# Rebuilds detection histories using the filtered record table (cam_op stations
# only). Skips ExifTool scan and cameraOperation — uses existing outputs.
################################################################################

library(camtrapR)
library(dplyr)

script_args     <- commandArgs(trailingOnly = FALSE)
script_file     <- sub("^--file=", "", script_args[grep("^--file=", script_args)])
script_dir      <- if (length(script_file) > 0) dirname(normalizePath(script_file, winslash = "/")) else getwd()
project_dir     <- normalizePath(file.path(script_dir, "..", ".."), winslash = "/", mustWork = TRUE)
proc_dir        <- file.path(project_dir, "02_data/03_processed/camtrap_records")
dethist_out_dir <- file.path(proc_dir, "detection_history")
tz              <- "Asia/Thimphu"
occasion_length <- 1

# ── Load existing outputs ─────────────────────────────────────────────────────
cat("Loading record table ...\n")
rc_table <- read.csv(
  file.path(proc_dir, "record_table/recordTable_final.csv"),
  stringsAsFactors = FALSE
)
rc_table$Station <- gsub("__+", "_", rc_table$Station)
rc_table$DateTimeOriginal <- as.POSIXct(
  rc_table$DateTimeOriginal, format = "%Y-%m-%d %H:%M:%S", tz = tz
)
cat("  Records:", nrow(rc_table), " | Stations:", length(unique(rc_table$Station)), "\n")

cat("Loading camera operation matrix ...\n")
cam_op <- as.matrix(
  read.csv(file.path(dethist_out_dir, "camera_operation.csv"),
           row.names = 1, check.names = FALSE)
)
cat("  cam_op:", nrow(cam_op), "stations x", ncol(cam_op), "days\n")

# ── Filter recordTable to cam_op stations ─────────────────────────────────────
camop_stations <- rownames(cam_op)
rc_excluded    <- rc_table[!rc_table$Station %in% camop_stations, ]
if (nrow(rc_excluded) > 0) {
  cat("Excluding", nrow(rc_excluded), "records from stations not in cam_op:",
      paste(unique(rc_excluded$Station), collapse = ", "), "\n")
  write.csv(rc_excluded,
            file.path(proc_dir, "excluded_records_no_camop.csv"), row.names = FALSE)
}
rc_dh <- rc_table[rc_table$Station %in% camop_stations, ]
cat("Records for detection history:", nrow(rc_dh), "\n\n")

# ── Build detection histories ─────────────────────────────────────────────────
species_list <- sort(unique(rc_dh$Species))
cat("Building detection histories for", length(species_list), "species ...\n\n")

all_dh <- list()
n_ok   <- 0
n_fail <- 0

for (sp in species_list) {
  sp_safe <- gsub("[^A-Za-z0-9_]", "_", sp)

  dh <- tryCatch(
    detectionHistory(
      recordTable          = rc_dh,
      camOp                = cam_op,
      stationCol           = "Station",
      speciesCol           = "Species",
      recordDateTimeCol    = "DateTimeOriginal",
      recordDateTimeFormat = "%Y-%m-%d %H:%M:%S",
      species              = sp,
      occasionLength       = occasion_length,
      day1                 = "station",
      includeEffort        = TRUE,
      timeZone             = tz,
      output               = "binary"
    ),
    error = function(e) {
      message("  WARN [", sp, "]: ", conditionMessage(e))
      NULL
    }
  )

  if (!is.null(dh)) {
    all_dh[[sp]] <- dh
    n_ok <- n_ok + 1

    write.csv(dh$detection_history,
              file.path(dethist_out_dir, paste0("detection_history_", sp_safe, ".csv")))
    write.csv(dh$effort,
              file.path(dethist_out_dir, paste0("effort_", sp_safe, ".csv")))

    stations_w_det <- sum(apply(dh$detection_history, 1,
                                function(r) any(r == 1, na.rm = TRUE)))
    cat(sprintf("  %-45s  %3d stations  %3d detections\n",
                sp, stations_w_det, sum(dh$detection_history, na.rm = TRUE)))
  } else {
    n_fail <- n_fail + 1
  }
}

saveRDS(all_dh, file.path(dethist_out_dir, "detectionHistory_all_species.rds"))

cat("\n========================================\n")
cat(" Detection History Rebuild Complete\n")
cat("========================================\n")
cat(" Records used   :", nrow(rc_dh), "\n")
cat(" Species tried  :", length(species_list), "\n")
cat(" Succeeded      :", n_ok, "\n")
cat(" Failed         :", n_fail, "\n")
cat(" Output         :", dethist_out_dir, "\n")
cat("========================================\n")
