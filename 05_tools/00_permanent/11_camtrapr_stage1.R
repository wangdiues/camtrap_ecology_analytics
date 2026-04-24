################################################################################
# camtrapr_stage1.R
# Camera-trap Stage-1 pipeline (camtrapR + ExifTool)
#
# Produces:
#   record_table/recordTable_final.csv
#   detection_history/camera_operation.csv
#   detection_history/detection_history_<species>.csv   (one per species)
#   detection_history/effort_<species>.csv              (one per species)
#   detection_history/detectionHistory_all_species.rds  (combined list)
#   station_metadata_clean.csv
#
# Folder structure assumed:
#   images/<station>/<species>/image_files.jpg
################################################################################

# ----------------------------- USER PATHS -------------------------------------
script_args  <- commandArgs(trailingOnly = FALSE)
script_file  <- sub("^--file=", "", script_args[grep("^--file=", script_args)])
script_dir   <- if (length(script_file) > 0) dirname(normalizePath(script_file, winslash = "/")) else getwd()
project_dir  <- normalizePath(file.path(script_dir, "..", ".."), winslash = "/", mustWork = TRUE)
image_root   <- file.path(project_dir, "02_data/04_raw/images")
station_xlsx <- file.path(project_dir, "02_data/04_raw/station_metadata/station_metadata_refined.xlsx")
exiftool_exe <- file.path(project_dir, "05_tools/bin/exiftool.exe")

out_dir             <- file.path(project_dir, "02_data/03_processed/camtrap_records")
recordtable_out_dir <- file.path(out_dir, "record_table")
dethist_out_dir     <- file.path(out_dir, "detection_history")

tz                <- "Asia/Thimphu"
min_delta_minutes <- 30       # independence threshold (min)
occasion_length   <- 1        # detection occasion length in days

# --------------------------- PACKAGE SETUP ------------------------------------
req_pkgs <- c("camtrapR", "readxl", "dplyr", "stringr", "janitor", "lubridate", "fs")
to_install <- req_pkgs[!req_pkgs %in% installed.packages()[, "Package"]]
if (length(to_install) > 0) {
  message("Installing: ", paste(to_install, collapse = ", "))
  install.packages(to_install, dependencies = TRUE)
}

library(camtrapR); library(readxl); library(dplyr)
library(stringr);  library(janitor); library(lubridate); library(fs)

# --------------------------- DIR SETUP ----------------------------------------
dir_create(out_dir)
dir_create(recordtable_out_dir)
dir_create(dethist_out_dir)

# --------------------------- EXIFTOOL CHECK -----------------------------------
if (!file.exists(exiftool_exe)) stop("ExifTool not found at: ", exiftool_exe)

exif_dir <- dirname(exiftool_exe)
Sys.setenv(PATH = paste(exif_dir, Sys.getenv("PATH"), sep = ";"))

exif_ver <- suppressWarnings(
  system2(exiftool_exe, args = "-ver", stdout = TRUE, stderr = TRUE)
)
if (length(exif_ver) == 0) {
  stop("ExifTool did not run. Check permissions and path.")
}
message("ExifTool version: ", exif_ver[1])

# --------------------------- IMAGE ROOT CHECK ---------------------------------
if (!dir_exists(image_root)) stop("Image root not found: ", image_root)
station_folders <- dir_ls(image_root, type = "directory", recurse = FALSE)
img_stations    <- basename(station_folders)
message("Station folders found: ", length(img_stations))

# ------------------------ READ + VALIDATE STATION METADATA --------------------
if (!file.exists(station_xlsx)) stop("Station xlsx not found: ", station_xlsx)

st_raw <- read_excel(station_xlsx) |> janitor::clean_names()

if (!"station" %in% names(st_raw))
  stop("No 'station' column found. Columns: ", paste(names(st_raw), collapse = ", "))

possible_setup    <- c("setup_date", "start_date", "deployment_date", "camera_start")
possible_retrieve <- c("retrieval_date", "end_date", "recovery_date", "camera_end")

setup_col <- intersect(possible_setup,    names(st_raw))[1]
retr_col  <- intersect(possible_retrieve, names(st_raw))[1]

if (is.na(setup_col) || is.na(retr_col))
  stop("Could not find setup/retrieval date columns. Present: ",
       paste(names(st_raw), collapse = ", "))

message("Using date columns: setup='", setup_col, "'  retrieval='", retr_col, "'")

# Robust date parsing: handles Date objects, DMY strings, ISO strings, Excel serials
parse_dates <- function(x) {
  # Already Date/POSIXct (readxl sometimes returns these)
  if (inherits(x, "Date"))   return(x)
  if (inherits(x, "POSIXt")) return(as.Date(x))

  x_chr <- trimws(as.character(x))

  # Try DMY first (DD-MM-YYYY or DD/MM/YYYY) — the format in this project
  d <- suppressWarnings(lubridate::dmy(x_chr, quiet = TRUE))

  # Fill remaining NAs with YMD
  na_idx <- is.na(d)
  if (any(na_idx))
    d[na_idx] <- suppressWarnings(lubridate::ymd(x_chr[na_idx], quiet = TRUE))

  # Fill remaining NAs with Excel serial (numeric string)
  na_idx <- is.na(d)
  if (any(na_idx)) {
    num_val <- suppressWarnings(as.numeric(x_chr[na_idx]))
    d[na_idx] <- suppressWarnings(as.Date(num_val, origin = "1899-12-30"))
  }

  d
}

st <- st_raw |>
  mutate(
    station        = gsub("__+", "_", trimws(as.character(station))),
    setup_date     = parse_dates(.data[[setup_col]]),
    retrieval_date = parse_dates(.data[[retr_col]])
  )

# QC
stopifnot("NA stations in metadata" = !any(is.na(st$station)))
dups <- st$station[duplicated(st$station)]
if (length(dups) > 0) stop("Duplicate stations: ", paste(unique(dups), collapse = ", "))

bad_dates <- st |> filter(is.na(setup_date) | is.na(retrieval_date)) |> pull(station)
if (length(bad_dates) > 0)
  stop("Missing dates for stations: ", paste(bad_dates, collapse = ", "))

bad_order <- st |> filter(retrieval_date <= setup_date) |> pull(station)
if (length(bad_order) > 0) {
  message("WARNING: Retrieval on/before setup — these stations will be EXCLUDED:\n  ",
          paste(bad_order, collapse = "\n  "))
  write.csv(
    st |> filter(station %in% bad_order),
    file.path(out_dir, "excluded_stations_bad_dates.csv"),
    row.names = FALSE
  )
  st <- st |> filter(!station %in% bad_order)
  message("Continuing with ", nrow(st), " valid stations.")
}

message("Metadata stations validated: ", nrow(st))

# ------------------- STATION MATCH CHECK -------------------------------------
in_meta_not_img <- setdiff(st$station, img_stations)
in_img_not_meta <- setdiff(img_stations, st$station)

# Stations in images but not in (valid) metadata — skip from recordTable
if (length(in_img_not_meta) > 0)
  message("NOTE: ", length(in_img_not_meta),
          " image folder(s) have no valid metadata and will be skipped by camtrapR: ",
          paste(in_img_not_meta, collapse = ", "))

if (length(in_meta_not_img) > 0)
  message("NOTE: ", length(in_meta_not_img),
          " metadata station(s) have no image folder: ",
          paste(in_meta_not_img, collapse = ", "))

message("Proceeding with ", nrow(st), " valid stations.")

write.csv(st, file.path(out_dir, "station_metadata_clean.csv"), row.names = FALSE)

# ---------------------- BUILD RECORD TABLE ------------------------------------
record_csv <- file.path(recordtable_out_dir, "recordTable_final.csv")

if (file.exists(record_csv)) {
  message("\n[1/3] Record table CSV found — loading from disk (skipping ExifTool scan) ...")
  rc_table <- read.csv(record_csv, stringsAsFactors = FALSE)
  rc_table$Station <- gsub("__+", "_", rc_table$Station)
  rc_table$DateTimeOriginal <- as.POSIXct(rc_table$DateTimeOriginal,
                                           format = "%Y-%m-%d %H:%M:%S", tz = tz)
  message("Record table rows: ", nrow(rc_table),
          " | Species: ", length(unique(rc_table$Species)),
          " | Stations: ", length(unique(rc_table$Station)))
} else {
  message("\n[1/3] Building record table via camtrapR + ExifTool ...")

  setwd(project_dir)

  rc_table <- recordTable(
    inDir                = image_root,
    IDfrom               = "directory",
    cameraID             = "filename",
    camerasIndependent   = FALSE,
    minDeltaTime         = min_delta_minutes,
    deltaTimeComparedTo  = "lastRecord",
    timeZone             = tz,
    stationCol           = "Station",
    exclude              = "",
    writecsv             = TRUE,
    outDir               = recordtable_out_dir,
    removeDuplicateRecords = TRUE
  )

  write.csv(rc_table, record_csv, row.names = FALSE)
  message("Record table rows: ", nrow(rc_table),
          " | Species: ", length(unique(rc_table$Species)),
          " | Stations: ", length(unique(rc_table$Station)))
  message("Wrote: ", record_csv)
}

# ---------------------- CAMERA OPERATION MATRIX -------------------------------
message("\n[2/3] Building camera operation matrix ...")

# Build camtrapR-compatible station table
camtrap_st <- st |>
  transmute(
    Station             = station,
    cameraSetupDate     = format(setup_date, "%Y-%m-%d"),
    cameraRetrievalDate = format(retrieval_date, "%Y-%m-%d")
  )

cam_op <- cameraOperation(
  CTtable          = camtrap_st,
  stationCol       = "Station",
  setupCol         = "cameraSetupDate",
  retrievalCol     = "cameraRetrievalDate",
  hasProblems      = FALSE,
  dateFormat       = "%Y-%m-%d",
  writecsv         = TRUE,
  outDir           = dethist_out_dir
)

write.csv(as.data.frame(cam_op),
          file.path(dethist_out_dir, "camera_operation.csv"))
message("Camera operation matrix: ", nrow(cam_op), " stations x ", ncol(cam_op), " days")

# ---------------------- DETECTION HISTORY (per species) -----------------------
message("\n[3/3] Building detection history for each species ...")

# camtrapR requires recordTable stations ⊆ camOp stations.
# Filter out records from stations excluded (bad dates) from cam_op.
camop_stations <- rownames(cam_op)
rc_excluded    <- rc_table[!rc_table$Station %in% camop_stations, ]
if (nrow(rc_excluded) > 0) {
  message("Filtering ", nrow(rc_excluded), " records from stations excluded from cam_op: ",
          paste(unique(rc_excluded$Station), collapse = ", "))
  write.csv(rc_excluded,
            file.path(out_dir, "excluded_records_no_camop.csv"), row.names = FALSE)
}
rc_table_dh <- rc_table[rc_table$Station %in% camop_stations, ]
message("Records for detection history: ", nrow(rc_table_dh),
        " (", nrow(rc_excluded), " excluded)")

species_list <- sort(unique(rc_table_dh$Species))
message("Species: ", paste(species_list, collapse = ", "))

all_dh <- list()

for (sp in species_list) {
  sp_safe <- gsub("[^A-Za-z0-9_]", "_", sp)   # safe filename
  message("  Processing: ", sp)

  dh <- tryCatch(
    detectionHistory(
      recordTable          = rc_table_dh,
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
      message("    WARN: ", sp, " — ", conditionMessage(e))
      NULL
    }
  )

  if (!is.null(dh)) {
    all_dh[[sp]] <- dh

    write.csv(dh$detection_history,
              file.path(dethist_out_dir, paste0("detection_history_", sp_safe, ".csv")))
    write.csv(dh$effort,
              file.path(dethist_out_dir, paste0("effort_", sp_safe, ".csv")))
  }
}

saveRDS(all_dh, file.path(dethist_out_dir, "detectionHistory_all_species.rds"))
message("Detection history saved for ", length(all_dh), "/", length(species_list), " species")

# ---------------------- SUMMARY -----------------------------------------------
message("\n========================================")
message(" Stage-1 Complete")
message("========================================")
message(" Record table rows   : ", nrow(rc_table))
message(" Species             : ", length(species_list))
message(" Stations            : ", length(unique(rc_table$Station)))
message(" Detection histories : ", length(all_dh))
message(" Outputs             : ", out_dir)
message("========================================\n")
