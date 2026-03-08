# ---------------------------------------------------------------------------
# Logging helpers
# ---------------------------------------------------------------------------

init_pipeline_logging <- function(cfg) {
  log_cfg_path <- "01_config/logging.yml"
  if (!requireNamespace("yaml", quietly = TRUE)) {
    stop("Package 'yaml' is required for pipeline logging.", call. = FALSE)
  }
  if (!file.exists(log_cfg_path)) {
    stop(sprintf("Configuration file '%s' not found.", log_cfg_path), call. = FALSE)
  }
  log_cfg <- yaml::read_yaml(log_cfg_path)$logging
  if (!isTRUE(log_cfg$write_to_file)) return(invisible(NULL))

  log_path <- log_cfg$file_path %||% "09_logs/pipeline.log"
  dir.create(dirname(log_path), recursive = TRUE, showWarnings = FALSE)

  # Append-mode sink: messages go to file AND console.
  # tryCatch: split=TRUE fails when message connection is already redirected
  # (e.g. MSYS2/bash Rscript context) — fall back to non-split file sink.
  con <- file(log_path, open = "at", encoding = "UTF-8")
  tryCatch(
    sink(con, append = TRUE, type = "message", split = TRUE),
    error = function(e) {
      tryCatch(
        sink(con, append = TRUE, type = "message", split = FALSE),
        error = function(e2) invisible(NULL)   # logging unavailable; continue
      )
    }
  )

  if (isTRUE(log_cfg$include_timestamp)) {
    message(sprintf("[pipeline] logging initialised at %s", format(Sys.time(), tz = "UTC", usetz = TRUE)))
  }

  invisible(log_path)
}

capture_session_info <- function(stage_name, cfg) {
  log_cfg_path <- "01_config/logging.yml"
  if (!file.exists(log_cfg_path) || !requireNamespace("yaml", quietly = TRUE)) {
    return(invisible(NULL))
  }
  log_cfg <- yaml::read_yaml(log_cfg_path)$logging
  si_dir <- log_cfg$session_info_dir %||% "07_reports/pipeline"
  dir.create(si_dir, recursive = TRUE, showWarnings = FALSE)

  ts <- format(Sys.time(), "%Y%m%d_%H%M%S", tz = "UTC")
  si_path <- file.path(si_dir, sprintf("session_info_%s_%s.txt", stage_name, ts))

  tryCatch({
    si <- utils::sessionInfo()
    writeLines(capture.output(print(si)), con = si_path)
  }, error = function(e) {
    message(sprintf("[warn] capture_session_info failed for stage '%s': %s", stage_name, conditionMessage(e)))
  })
  invisible(si_path)
}

write_error_log <- function(stage_name, error_msg, cfg) {
  log_cfg_path <- "01_config/logging.yml"
  si_dir <- "07_reports/pipeline"
  if (file.exists(log_cfg_path) && requireNamespace("yaml", quietly = TRUE)) {
    log_cfg <- yaml::read_yaml(log_cfg_path)$logging
    si_dir <- log_cfg$session_info_dir %||% si_dir
  }
  dir.create(si_dir, recursive = TRUE, showWarnings = FALSE)

  date_str <- format(Sys.Date(), "%Y-%m-%d")
  err_path <- file.path(si_dir, sprintf("error_log_%s.txt", date_str))

  ts <- format(Sys.time(), tz = "UTC", usetz = TRUE)
  line <- sprintf("[%s] stage=%s ERROR: %s\n", ts, stage_name, error_msg)
  cat(line, file = err_path, append = TRUE)
  invisible(err_path)
}

# Minimal infix for NULL coalescing (avoids rlang dependency)
`%||%` <- function(x, y) if (!is.null(x)) x else y

# ---------------------------------------------------------------------------
# Config loading
# ---------------------------------------------------------------------------

load_project_config <- function(path = "01_config/config.yml") {
  if (!requireNamespace("yaml", quietly = TRUE)) {
    stop("Package 'yaml' is required. Install with install.packages('yaml').", call. = FALSE)
  }
  if (!file.exists(path)) {
    stop(sprintf("Config file not found: %s", path), call. = FALSE)
  }
  cfg <- yaml::read_yaml(path)
  validate_project_config(cfg)
  cfg
}

validate_project_config <- function(cfg) {
  required_path_keys <- c("data_dir", "raw_dir", "interim_dir", "results_dir", "scripts_dir", "raw_records_file", "cleaned_data_file")
  missing_path_keys <- required_path_keys[!required_path_keys %in% names(cfg$paths)]
  if (length(missing_path_keys) > 0) {
    stop(
      sprintf("Missing required config paths keys: %s", paste(missing_path_keys, collapse = ", ")),
      call. = FALSE
    )
  }

  if (is.null(cfg$stages) || length(cfg$stages) == 0) {
    stop("Config must define at least one stage in `stages`.", call. = FALSE)
  }

  missing_scripts <- character(0)
  for (stage_name in names(cfg$stages)) {
    scripts <- cfg$stages[[stage_name]]$scripts
    if (is.null(scripts) || length(scripts) == 0) {
      next  # empty scripts list is valid for special-runner stages
    }
    for (script_name in scripts) {
      script_path <- file.path(cfg$paths$scripts_dir, script_name)
      if (!file.exists(script_path)) {
        missing_scripts <- c(missing_scripts, script_path)
      }
    }
  }
  if (length(missing_scripts) > 0) {
    stop(
      sprintf("Stage scripts missing or invalid: %s", paste(missing_scripts, collapse = ", ")),
      call. = FALSE
    )
  }

  invisible(TRUE)
}

list_artifact_files <- function() {
  # Scan project root only (non-recursive).
  # Analysis scripts with bare filenames write to the project root;
  # scripts that use cfg$paths$results_dir already write to 08_results/ directly.
  # Recursive scanning is avoided because 02_data/04_raw/ contains ~400 K images
  # and list.files(recursive=TRUE) would take 17+ seconds before any analysis runs.
  all_files <- list.files(".", recursive = FALSE, full.names = TRUE,
                           all.files = FALSE, no.. = TRUE)
  finfo <- file.info(all_files)
  all_files <- all_files[!isTRUE(finfo$isdir) & !is.na(finfo$isdir)]
  all_files <- gsub("\\\\", "/", all_files)
  # Exclude a small set of dotfiles / lock files that live in the root.
  excluded_suffixes <- c(".lock", ".Rprofile", ".gitignore", ".editorconfig")
  all_files[!sapply(all_files, function(f) any(endsWith(f, excluded_suffixes)))]
}

snapshot_artifacts <- function() {
  files <- list_artifact_files()
  if (length(files) == 0) return(setNames(character(0), character(0)))
  info <- file.info(files)
  sig <- paste0(info$size, "::", as.numeric(info$mtime))
  names(sig) <- files
  sig
}

relocate_stage_artifacts <- function(stage_name, before_sig, cfg) {
  if (!isTRUE(cfg$runtime$collect_artifacts)) return(invisible(NULL))

  after_sig <- snapshot_artifacts()
  persist <- cfg$runtime$persist_root_files
  if (is.null(persist)) persist <- character(0)

  changed <- names(after_sig)[!(names(after_sig) %in% names(before_sig) & after_sig == before_sig[names(after_sig)])]
  if (length(changed) == 0) return(invisible(NULL))

  changed <- changed[!(basename(changed) %in% persist)]
  if (length(changed) == 0) return(invisible(NULL))

  stage_root <- file.path(cfg$paths$results_dir, stage_name, "legacy_artifacts")
  dir.create(stage_root, recursive = TRUE, showWarnings = FALSE)

  for (src in changed) {
    if (!file.exists(src)) next
    dest <- file.path(stage_root, src)
    dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)

    moved <- suppressWarnings(file.rename(src, dest))
    if (!isTRUE(moved)) {
      copied <- file.copy(src, dest, overwrite = TRUE)
      if (isTRUE(copied)) {
        unlink(src, recursive = TRUE, force = TRUE)
      }
    }
  }

  invisible(NULL)
}

prepare_stage_inputs <- function(stage_name, cfg) {
  # No-op: stages read directly from configured paths in cfg.
  invisible(NULL)
}

run_script <- function(script_name, cfg) {
  script_path <- file.path(cfg$paths$scripts_dir, script_name)
  if (!file.exists(script_path)) {
    stop(sprintf("Script not found: %s", script_path), call. = FALSE)
  }
  if (isTRUE(cfg$runtime$verbose)) {
    message(sprintf("[run] %s | cwd: %s", script_path, getwd()))
  }
  # Build a local environment that inherits from globalenv() and exposes cfg.
  local_env <- new.env(parent = globalenv())
  local_env$cfg <- cfg
  tryCatch(
    # withCallingHandlers is correct for forwarding warnings without unwinding.
    withCallingHandlers(
      source(script_path, chdir = FALSE, local = local_env),
      warning = function(w) {
        message(sprintf("[warn] %s: %s", script_path, conditionMessage(w)))
        invokeRestart("muffleWarning")
      }
    ),
    error = function(e) {
      stop(sprintf("Script failed [%s]: %s", script_path, conditionMessage(e)), call. = FALSE)
    }
  )
  invisible(script_path)
}

log_stage_result <- function(result, cfg) {
  log_dir <- file.path(cfg$paths$results_dir, "pipeline")
  dir.create(log_dir, recursive = TRUE, showWarnings = FALSE)
  log_path <- file.path(log_dir, "stage_execution_log.csv")

  row <- data.frame(
    stage        = as.character(result$stage),
    status       = if (!is.null(result$status)) result$status else "success",
    started_at   = format(result$started_at, tz = "UTC", usetz = TRUE),
    finished_at  = format(result$finished_at, tz = "UTC", usetz = TRUE),
    duration_sec = as.numeric(difftime(result$finished_at, result$started_at, units = "secs")),
    scripts      = paste(result$scripts, collapse = "|"),
    error        = if (!is.null(result$error)) as.character(result$error) else NA_character_,
    stringsAsFactors = FALSE
  )

  if (file.exists(log_path)) {
    out <- rbind(read.csv(log_path, stringsAsFactors = FALSE), row)
  } else {
    out <- row
  }
  write.csv(out, log_path, row.names = FALSE)
  invisible(log_path)
}

run_stage <- function(stage_name, cfg) {
  stage_cfg <- cfg$stages[[stage_name]]
  if (is.null(stage_cfg) || is.null(stage_cfg$scripts)) {
    stop(sprintf("Stage '%s' not configured in 01_config/config.yml", stage_name), call. = FALSE)
  }

  capture_session_info(stage_name, cfg)
  prepare_stage_inputs(stage_name, cfg)
  before_sig <- snapshot_artifacts()
  started_at <- Sys.time()
  scripts_run <- character(0)

  tryCatch({
    scripts_run <- vapply(
      stage_cfg$scripts,
      FUN = function(s) {
        run_script(s, cfg)
        s
      },
      FUN.VALUE = character(1)
    )
    relocate_stage_artifacts(stage_name, before_sig, cfg)

    result <- list(
      stage      = stage_name,
      status     = "success",
      started_at = started_at,
      finished_at = Sys.time(),
      scripts    = unname(scripts_run),
      error      = NA_character_
    )
    log_stage_result(result, cfg)
    result

  }, error = function(e) {
    result <- list(
      stage      = stage_name,
      status     = "error",
      started_at = started_at,
      finished_at = Sys.time(),
      scripts    = unname(scripts_run),
      error      = conditionMessage(e)
    )
    log_stage_result(result, cfg)
    write_error_log(stage_name, conditionMessage(e), cfg)
    stop(sprintf("Stage '%s' failed: %s", stage_name, conditionMessage(e)), call. = FALSE)
  })
}
