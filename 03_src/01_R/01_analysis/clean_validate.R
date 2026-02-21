suppressPackageStartupMessages({
  library(dplyr)
  library(lubridate)
  library(readr)
  library(stringr)
})

ct_fix_date_to_2022 <- function(date_value) {
  if (is.na(date_value) || as.character(date_value) %in% c("", "NA")) return(as.Date(NA))
  txt <- as.character(date_value)

  suppressWarnings({
    num <- as.numeric(txt)
  })
  if (!is.na(num) && num > 1000 && num < 100000) {
    dt <- as.Date(num, origin = "1899-12-30")
  } else if (str_detect(txt, "^\\d{4}-\\d{2}-\\d{2}$")) {
    dt <- as.Date(txt, format = "%Y-%m-%d")
  } else if (str_detect(txt, "^\\d{2}-\\d{2}-\\d{4}$")) {
    dt <- as.Date(txt, format = "%d-%m-%Y")
  } else if (str_detect(txt, "^\\d{2}/\\d{2}/\\d{4}$")) {
    dt <- as.Date(txt, format = "%d/%m/%Y")
  } else {
    dt <- suppressWarnings(as.Date(txt))
  }

  if (is.na(dt)) return(as.Date(NA))
  as.Date(sprintf("2022-%s", format(dt, "%m-%d")))
}

ct_standardize_species <- function(data_raw) {
  species_mapping <- c(
    "Barking deer" = "Barking Deer",
    "barking deer" = "Barking Deer",
    "BARKING DEER" = "Barking Deer",
    "Sambar" = "Sambar Deer",
    "sambar" = "Sambar Deer",
    "Sambar deer" = "Sambar Deer",
    "sambar deer" = "Sambar Deer",
    "SAMBAR" = "Sambar Deer",
    "Wild pig" = "Wild Pig",
    "wild pig" = "Wild Pig",
    "WILD PIG" = "Wild Pig",
    "Birds" = "Bird",
    "birds" = "Bird",
    "BIRDS" = "Bird"
  )

  data_raw %>%
    mutate(
      Species_Original = Species,
      Species = case_when(
        Species %in% names(species_mapping) ~ species_mapping[Species],
        TRUE ~ Species
      )
    )
}

ct_clean_records <- function(cfg) {
  in_path <- cfg$paths$raw_records_file
  if (!file.exists(in_path)) {
    stop(sprintf("Input records not found: %s", cfg$paths$raw_records_file), call. = FALSE)
  }

  data_raw <- read_csv(in_path, locale = locale(encoding = "UTF-8"), show_col_types = FALSE)
  data_cleaned <- ct_standardize_species(data_raw)

  data_cleaned <- data_cleaned %>%
    mutate(
      DateTimeOriginal_Raw = DateTimeOriginal,
      datetime_parsed = ymd_hms(DateTimeOriginal, quiet = TRUE),
      DateTimeOriginal_Fixed = if_else(
        !is.na(datetime_parsed),
        make_datetime(
          year = 2022,
          month = month(datetime_parsed),
          day = day(datetime_parsed),
          hour = hour(datetime_parsed),
          min = minute(datetime_parsed),
          sec = second(datetime_parsed)
        ),
        as_datetime(NA)
      ),
      Date = as.Date(DateTimeOriginal_Fixed),
      Time = format(DateTimeOriginal_Fixed, "%H:%M:%S"),
      setup_date = as.Date(vapply(setup_date, ct_fix_date_to_2022, FUN.VALUE = as.Date(NA))),
      retrieval_date = as.Date(vapply(retrieval_date, ct_fix_date_to_2022, FUN.VALUE = as.Date(NA)))
    ) %>%
    select(-datetime_parsed)

  data_with_deltas <- data_cleaned %>%
    arrange(station, Species, DateTimeOriginal_Fixed) %>%
    group_by(station, Species) %>%
    mutate(
      delta.time.secs  = as.numeric(difftime(DateTimeOriginal_Fixed, lag(DateTimeOriginal_Fixed), units = "secs")),
      delta.time.mins  = delta.time.secs / 60,
      delta.time.hours = delta.time.secs / 3600,
      delta.time.days  = delta.time.secs / 86400,
      delta.time.secs  = ifelse(is.na(delta.time.secs),  0, delta.time.secs),
      delta.time.mins  = ifelse(is.na(delta.time.mins),  0, delta.time.mins),
      delta.time.hours = ifelse(is.na(delta.time.hours), 0, delta.time.hours),
      delta.time.days  = ifelse(is.na(delta.time.days),  0, delta.time.days)
    ) %>%
    ungroup() %>%
    transmute(
      station,
      Species,
      DateTimeOriginal = DateTimeOriginal_Fixed,
      Date,
      Time,
      delta.time.secs,
      delta.time.mins,
      delta.time.hours,
      delta.time.days,
      Directory,
      FileName,
      n_images,
      latitude,
      longitude,
      setup_date,
      retrieval_date,
      Species_Original,
      DateTimeOriginal_Raw
    )

  # Log dropped rows with drop reason before filtering
  drop_log <- bind_rows(
    data_with_deltas %>% filter(is.na(latitude))        %>% mutate(drop_reason = "missing_latitude"),
    data_with_deltas %>% filter(is.na(longitude))       %>% mutate(drop_reason = "missing_longitude"),
    data_with_deltas %>% filter(is.na(DateTimeOriginal))%>% mutate(drop_reason = "missing_datetime"),
    data_with_deltas %>% filter(is.na(Species))         %>% mutate(drop_reason = "missing_species"),
    data_with_deltas %>% filter(is.na(station))         %>% mutate(drop_reason = "missing_station")
  ) %>% distinct()

  if (nrow(drop_log) > 0) {
    message(sprintf("[clean_validate] Dropping %d rows. See drop_log.csv for details.", nrow(drop_log)))
    drop_log_path <- file.path(cfg$paths$results_dir, "clean_validate", "drop_log.csv")
    dir.create(dirname(drop_log_path), recursive = TRUE, showWarnings = FALSE)
    write_csv(drop_log, drop_log_path)
  }

  data_final <- data_with_deltas %>%
    filter(
      !is.na(latitude),
      !is.na(longitude),
      !is.na(DateTimeOriginal),
      !is.na(Species),
      !is.na(station)
    )

  out_clean <- cfg$paths$cleaned_data_file
  dir.create(dirname(out_clean), recursive = TRUE, showWarnings = FALSE)
  write_csv(data_final, out_clean)

  dir.create(file.path(cfg$paths$results_dir, "clean_validate"), recursive = TRUE, showWarnings = FALSE)

  species_ref <- data_final %>%
    filter(Species != Species_Original) %>%
    distinct(Species_Original, Species) %>%
    arrange(Species, Species_Original)
  write_csv(species_ref, file.path(cfg$paths$results_dir, "clean_validate", "species_name_changes.csv"))

  summary_tbl <- tibble(
    metric = c("total_records", "total_stations", "total_species", "start_date", "end_date"),
    value = c(
      as.character(nrow(data_final)),
      as.character(n_distinct(data_final$station)),
      as.character(n_distinct(data_final$Species)),
      as.character(min(data_final$Date, na.rm = TRUE)),
      as.character(max(data_final$Date, na.rm = TRUE))
    )
  )
  write_csv(summary_tbl, file.path(cfg$paths$results_dir, "clean_validate", "data_cleaning_summary.csv"))

  list(cleaned_path = out_clean, n_rows = nrow(data_final), n_species = n_distinct(data_final$Species))
}

ct_validate_cleaned <- function(cfg, cleaned_path) {
  dat <- read_csv(cleaned_path, show_col_types = FALSE)
  parsed_dt <- suppressWarnings(as.POSIXct(dat$DateTimeOriginal, tz = "UTC"))

  validation <- tibble(
    check = c(
      "has_required_columns",
      "no_missing_station",
      "no_missing_species",
      "datetime_parse_rate_ge_95pct",
      "coords_in_bounds"
    ),
    pass = c(
      all(c("station", "Species", "DateTimeOriginal", "latitude", "longitude") %in% names(dat)),
      sum(is.na(dat$station) | dat$station == "") == 0,
      sum(is.na(dat$Species) | dat$Species == "") == 0,
      mean(!is.na(parsed_dt)) >= 0.95,
      all(as.numeric(dat$latitude) >= -90 & as.numeric(dat$latitude) <= 90 &
            as.numeric(dat$longitude) >= -180 & as.numeric(dat$longitude) <= 180)
    )
  )

  out <- file.path(cfg$paths$results_dir, "clean_validate", "data_validation_results.csv")
  write_csv(validation, out)
  list(validation_path = out, all_pass = all(validation$pass))
}

run_clean_validate_module <- function(cfg) {
  clean_res <- ct_clean_records(cfg)
  val_res   <- ct_validate_cleaned(cfg, clean_res$cleaned_path)

  if (!isTRUE(val_res$all_pass)) {
    stop(
      sprintf(
        "clean_validate: data validation FAILED. Review %s for failing checks.",
        val_res$validation_path
      ),
      call. = FALSE
    )
  }

  list(clean = clean_res, validation = val_res)
}
