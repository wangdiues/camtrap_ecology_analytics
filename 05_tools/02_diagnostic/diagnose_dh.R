################################################################################
# diagnose_dh.R — Diagnose why major species failed in detectionHistory()
################################################################################

library(camtrapR)
library(dplyr)

project_dir <- "F:/camtrap_ecology_analytics"
proc_dir    <- file.path(project_dir, "02_data/03_processed/camtrap_records")

# Load data
rc_table <- read.csv(file.path(proc_dir, "record_table/recordTable_final.csv"),
                     stringsAsFactors = FALSE)
rc_table$Station <- gsub("__+", "_", rc_table$Station)
rc_table$DateTimeOriginal <- as.POSIXct(rc_table$DateTimeOriginal,
                             format = "%Y-%m-%d %H:%M:%S", tz = "Asia/Thimphu")

cam_op <- as.matrix(
  read.csv(file.path(proc_dir, "detection_history/camera_operation.csv"),
           row.names = 1, check.names = FALSE)
)

cat("recordTable stations:", length(unique(rc_table$Station)), "\n")
cat("camOp stations      :", nrow(cam_op), "\n")

extra_in_rc <- setdiff(unique(rc_table$Station), rownames(cam_op))
cat("Stations in rc but NOT in camOp:", length(extra_in_rc), "\n")
cat(" ", paste(extra_in_rc, collapse = "\n  "), "\n\n")

# Check Gaur specifically
cat("=== GAUR DIAGNOSTIC ===\n")
gaur_rc <- rc_table[rc_table$Species == "Gaur", ]
cat("Gaur records total   :", nrow(gaur_rc), "\n")
cat("Gaur stations        :", length(unique(gaur_rc$Station)), "\n")
gaur_extra <- setdiff(unique(gaur_rc$Station), rownames(cam_op))
cat("Gaur stations missing from camOp:", length(gaur_extra), "\n")
if (length(gaur_extra) > 0)
  cat(" ", paste(gaur_extra, collapse = "\n  "), "\n")

# Try detectionHistory for Gaur — catch the actual error
cat("\nAttempting detectionHistory(Gaur) ...\n")
err <- tryCatch({
  dh <- detectionHistory(
    recordTable          = rc_table,
    camOp                = cam_op,
    stationCol           = "Station",
    speciesCol           = "Species",
    recordDateTimeCol    = "DateTimeOriginal",
    recordDateTimeFormat = "%Y-%m-%d %H:%M:%S",
    species              = "Gaur",
    occasionLength       = 1,
    day1                 = "station",
    includeEffort        = TRUE,
    timeZone             = "Asia/Thimphu",
    output               = "binary"
  )
  cat("SUCCESS! stations_w_det:", sum(apply(dh$detection_history, 1, function(r) any(r==1,na.rm=TRUE))), "\n")
  NULL
}, error = function(e) {
  cat("ERROR:", conditionMessage(e), "\n")
  conditionMessage(e)
})

# Try with Tiger
cat("\n=== TIGER DIAGNOSTIC ===\n")
tiger_rc <- rc_table[rc_table$Species == "Tiger", ]
cat("Tiger records:", nrow(tiger_rc), "stations:", length(unique(tiger_rc$Station)), "\n")

err2 <- tryCatch({
  dh2 <- detectionHistory(
    recordTable          = rc_table,
    camOp                = cam_op,
    stationCol           = "Station",
    speciesCol           = "Species",
    recordDateTimeCol    = "DateTimeOriginal",
    recordDateTimeFormat = "%Y-%m-%d %H:%M:%S",
    species              = "Tiger",
    occasionLength       = 1,
    day1                 = "station",
    includeEffort        = TRUE,
    timeZone             = "Asia/Thimphu",
    output               = "binary"
  )
  cat("SUCCESS! stations_w_det:", sum(apply(dh2$detection_history, 1, function(r) any(r==1,na.rm=TRUE))), "\n")
  NULL
}, error = function(e) {
  cat("ERROR:", conditionMessage(e), "\n")
  conditionMessage(e)
})

# Try with day1="survey" instead of "station"
cat("\n=== RETRY Tiger with day1='survey' ===\n")
err3 <- tryCatch({
  dh3 <- detectionHistory(
    recordTable          = rc_table,
    camOp                = cam_op,
    stationCol           = "Station",
    speciesCol           = "Species",
    recordDateTimeCol    = "DateTimeOriginal",
    recordDateTimeFormat = "%Y-%m-%d %H:%M:%S",
    species              = "Tiger",
    occasionLength       = 1,
    day1                 = "survey",
    includeEffort        = TRUE,
    timeZone             = "Asia/Thimphu",
    output               = "binary"
  )
  cat("SUCCESS! stations_w_det:", sum(apply(dh3$detection_history, 1, function(r) any(r==1,na.rm=TRUE))), "\n")
  cat("Matrix dim:", paste(dim(dh3$detection_history), collapse=" x "), "\n")
  NULL
}, error = function(e) {
  cat("ERROR:", conditionMessage(e), "\n")
  conditionMessage(e)
})
