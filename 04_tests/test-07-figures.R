suppressPackageStartupMessages({
  library(testthat)
})

# testthat changes CWD to the test directory; restore to project root for
# this file only, then allow testthat to restore its own CWD on exit.
proj_root <- Sys.getenv("CAMTRAP_PROJ_ROOT", unset = normalizePath(".."))
old_wd <- setwd(proj_root)
on.exit(setwd(old_wd), add = TRUE)

# Map of stage names to the directories where their PNG figures are stored.
# Some stages place PNGs in a figures/ subdirectory, others at the top level.
stage_figure_dirs <- list(
  phase2              = "08_results/phase2/figures",
  phase3              = "08_results/phase3/figures",
  phase4              = "08_results/phase4/figures",
  phase5              = "08_results/phase5/figures",
  behaviormap         = "08_results/behaviormap",
  tiger_prey          = "08_results/tiger_prey",
  tiger_human         = "08_results/tiger_human",
  community_ecology   = "08_results/community_ecology",
  spatial_disturbance = "08_results/spatial_disturbance",
  temporal_behaviour  = "08_results/temporal_behaviour",
  community_structure = "08_results/community_structure",
  synthesis           = "08_results/synthesis",
  advanced_models     = "08_results/advanced_models"
)

# ---------------------------------------------------------------------------
# Each figure-producing stage has at least one PNG
# ---------------------------------------------------------------------------
test_that("each figure-producing stage has at least one PNG", {
  missing_stages <- character(0)
  for (stage in names(stage_figure_dirs)) {
    fig_dir <- stage_figure_dirs[[stage]]
    if (!dir.exists(fig_dir)) next
    pngs <- list.files(fig_dir, pattern = "\\.png$", full.names = FALSE,
                       recursive = FALSE)
    if (length(pngs) == 0) {
      missing_stages <- c(missing_stages, stage)
    }
  }
  # Only fail if at least one stage directory exists but contains no PNGs
  existing_dirs <- names(stage_figure_dirs)[
    vapply(stage_figure_dirs, dir.exists, logical(1))
  ]
  skip_if(length(existing_dirs) == 0, "No output directories found (pipeline not run).")
  expect_equal(length(missing_stages), 0,
    info = paste("Stages with 0 PNGs:", paste(missing_stages, collapse = ", ")))
})

# ---------------------------------------------------------------------------
# No figure exceeds 5 MB (bloat check)
# ---------------------------------------------------------------------------
test_that("no figure exceeds 5 MB", {
  all_pngs <- character(0)
  for (fig_dir in unlist(stage_figure_dirs, use.names = FALSE)) {
    if (!dir.exists(fig_dir)) next
    pngs <- list.files(fig_dir, pattern = "\\.png$", full.names = TRUE,
                       recursive = FALSE)
    all_pngs <- c(all_pngs, pngs)
  }
  skip_if(length(all_pngs) == 0, "No PNGs found (pipeline not run).")
  sizes <- file.size(all_pngs)
  max_bytes <- 5 * 1024 * 1024  # 5 MB
  bloated <- all_pngs[!is.na(sizes) & sizes > max_bytes]
  expect_equal(length(bloated), 0,
    info = sprintf("Figures > 5 MB: %s",
                   paste(basename(bloated), collapse = ", ")))
})

# ---------------------------------------------------------------------------
# No figure is smaller than 1 KB (degenerate plot check)
# ---------------------------------------------------------------------------
test_that("no figure is smaller than 1 KB", {
  all_pngs <- character(0)
  for (fig_dir in unlist(stage_figure_dirs, use.names = FALSE)) {
    if (!dir.exists(fig_dir)) next
    pngs <- list.files(fig_dir, pattern = "\\.png$", full.names = TRUE,
                       recursive = FALSE)
    all_pngs <- c(all_pngs, pngs)
  }
  skip_if(length(all_pngs) == 0, "No PNGs found (pipeline not run).")
  sizes <- file.size(all_pngs)
  min_bytes <- 1024  # 1 KB
  degenerate <- all_pngs[!is.na(sizes) & sizes < min_bytes]
  expect_equal(length(degenerate), 0,
    info = sprintf("Figures < 1 KB (degenerate): %s",
                   paste(basename(degenerate), collapse = ", ")))
})
