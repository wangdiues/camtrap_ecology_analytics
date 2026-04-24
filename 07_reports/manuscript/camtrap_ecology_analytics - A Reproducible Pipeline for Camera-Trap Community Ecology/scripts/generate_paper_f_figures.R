#!/usr/bin/env Rscript
# Generate Paper F figures: architecture diagram + comparison table
# Run: RENV_ACTIVATE_PROJECT="" Rscript --vanilla this_script.R

set.seed(42)
suppressPackageStartupMessages({
  library(ggplot2)
  library(dplyr)
  library(grid)
  library(gridExtra)
})

theme_set(theme_bw(base_size = 12))

fig_dir <- "F:/camtrap_ecology_analytics/07_reports/manuscript/camtrap_ecology_analytics - A Reproducible Pipeline for Camera-Trap Community Ecology/figures"
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)

# ============================================================
# Figure 1: Pipeline Architecture Diagram
# ============================================================
cat("Generating Fig 1: Pipeline architecture diagram...\n")

# Define stages with positions for a DAG-like layout
stages <- data.frame(
  stage = c(
    "Raw Data\n(149 stations)", "clean_validate", "covariates",
    "phase2\n(Baseline EDA)", "phase3\n(Single-sp. Occupancy)", "phase4\n(Circular Activity)",
    "phase5\n(Multi-sp. Occupancy)", "behaviormap\n(BEWS Index)",
    "tiger_prey\n(Predator-Prey)", "tiger_human\n(Human Overlap)",
    "extensions\n(Dynamic Occupancy)", "bayesian\n(Bayesian Models)",
    "community_ecology\n(RAI, Overlap)", "spatial_disturbance\n(Disturbance)",
    "temporal_behaviour\n(Diel Activity)", "community_structure\n(NMDS, Co-occ.)",
    "synthesis\n(Master Tables)", "advanced_models\n(Two-sp., N-mix)",
    "mark_recapture\n(SECR)", "331 Outputs\n(159 PNG + 126 CSV)"
  ),
  x = c(
    1, 2, 2,
    3, 3, 3,
    4, 4,
    4, 4,
    5, 5,
    5, 5,
    6, 6,
    7, 7,
    7, 8
  ),
  y = c(
    3, 4, 2,
    5, 3.5, 2,
    5, 3.5,
    2, 0.5,
    5, 3.5,
    2, 0.5,
    4, 2,
    4, 2,
    0.5, 3
  ),
  group = c(
    "input", "core", "core",
    "analysis", "analysis", "analysis",
    "analysis", "analysis",
    "analysis", "analysis",
    "analysis", "analysis",
    "analysis", "analysis",
    "analysis", "analysis",
    "synthesis", "synthesis",
    "synthesis", "output"
  ),
  stringsAsFactors = FALSE
)

group_colors <- c(
  "input" = "#E8F5E9",
  "core" = "#BBDEFB",
  "analysis" = "#FFF3E0",
  "synthesis" = "#F3E5F5",
  "output" = "#FFEBEE"
)

group_borders <- c(
  "input" = "#2E7D32",
  "core" = "#1565C0",
  "analysis" = "#E65100",
  "synthesis" = "#6A1B9A",
  "output" = "#C62828"
)

# Define edges (from -> to)
edges <- data.frame(
  from_x = c(1, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 5, 5, 5, 5, 6, 6, 7, 7, 7),
  from_y = c(3, 4, 4, 4, 4, 2, 2, 2, 2, 5, 3.5, 3.5, 2, 5, 3.5, 5, 3.5, 2, 0.5, 4, 2, 4, 2, 0.5),
  to_x   = c(2, 3, 3, 3, 4, 3, 4, 4, 4, 5, 5, 4, 4, 5, 5, 6, 6, 6, 6, 7, 7, 8, 8, 8),
  to_y   = c(4, 5, 3.5, 2, 5, 2, 3.5, 2, 0.5, 5, 3.5, 3.5, 2, 2, 0.5, 4, 2, 4, 2, 4, 2, 3, 3, 3)
)

p1 <- ggplot() +
  # Draw edges
  geom_segment(
    data = edges,
    aes(x = from_x, y = from_y, xend = to_x, yend = to_y),
    colour = "grey60", linewidth = 0.3,
    arrow = arrow(length = unit(0.08, "inches"), type = "closed")
  ) +
  # Draw boxes
  geom_label(
    data = stages,
    aes(x = x, y = y, label = stage, fill = group),
    colour = "grey20", size = 2.2, fontface = "bold",
    label.padding = unit(0.2, "lines"),
    label.r = unit(0.15, "lines"),
    show.legend = FALSE
  ) +
  scale_fill_manual(values = group_colors) +
  # Infrastructure annotations
  annotate("text", x = 4.5, y = -0.5, label = "targets DAG + crew parallelism + renv + Docker",
           size = 3, colour = "grey40", fontface = "italic") +
  annotate("text", x = 4.5, y = -1, label = "22 analysis scripts | 22 infrastructure tools | 7 test files | MD5 verification",
           size = 2.8, colour = "grey50") +
  scale_x_continuous(limits = c(0.3, 8.7), expand = c(0, 0)) +
  scale_y_continuous(limits = c(-1.5, 5.8), expand = c(0, 0)) +
  labs(title = "camtrap_ecology_analytics Pipeline Architecture") +
  theme_void(base_size = 12) +
  theme(
    plot.title = element_text(hjust = 0.5, face = "bold", size = 13),
    plot.margin = margin(10, 10, 10, 10)
  )

ggsave(file.path(fig_dir, "fig1_pipeline_architecture.png"), p1,
       width = 12, height = 6, dpi = 300, bg = "white")
cat("  Saved fig1_pipeline_architecture.png\n")

# ============================================================
# Figure 2: Feature Comparison Table
# ============================================================
cat("Generating Fig 2: Feature comparison...\n")

comp <- data.frame(
  Feature = c(
    "Data ingestion + QC", "Occupancy modelling", "Community ordination",
    "Co-occurrence analysis", "Behavioural indicators", "Spatial prioritisation",
    "Temporal overlap", "Reproducible DAG", "Determinism verification",
    "Docker containerisation", "Automated tests", "Package management",
    "Open source"
  ),
  camtrap = c(1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1),
  CamtrapR = c(1, 0, 0, 0, 0, 0, 0.5, 0, 0, 0, 1, 0, 1),
  WildlifeInsights = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0.5, 0, 0, 0),
  trapper = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1),
  stringsAsFactors = FALSE
)

library(tidyr)
comp_long <- comp %>%
  pivot_longer(-Feature, names_to = "Tool", values_to = "Support") %>%
  mutate(
    Tool = recode(Tool,
      camtrap = "camtrap_ecology_analytics",
      CamtrapR = "CamtrapR",
      WildlifeInsights = "Wildlife Insights",
      trapper = "trapper"
    ),
    Tool = factor(Tool, levels = c("camtrap_ecology_analytics", "CamtrapR",
                                    "Wildlife Insights", "trapper")),
    Feature = factor(Feature, levels = rev(comp$Feature)),
    Label = case_when(
      Support == 1 ~ "\u2713",
      Support == 0.5 ~ "~",
      TRUE ~ "\u2717"
    )
  )

p2 <- ggplot(comp_long, aes(x = Tool, y = Feature, fill = Support)) +
  geom_tile(colour = "white", linewidth = 1.5) +
  geom_text(aes(label = Label), size = 5, colour = "white", fontface = "bold") +
  scale_fill_gradient2(low = "#EF5350", mid = "#FFA726", high = "#66BB6A",
                       midpoint = 0.5, limits = c(0, 1),
                       guide = "none") +
  scale_x_discrete(position = "top") +
  labs(title = "Feature Comparison: Camera-Trap Software Tools",
       x = NULL, y = NULL) +
  theme_minimal(base_size = 11) +
  theme(
    plot.title = element_text(hjust = 0.5, face = "bold", size = 13),
    axis.text.x = element_text(angle = 15, hjust = 0, face = "bold", size = 10),
    axis.text.y = element_text(size = 10),
    panel.grid = element_blank(),
    plot.margin = margin(10, 20, 10, 10)
  )

ggsave(file.path(fig_dir, "fig2_feature_comparison.png"), p2,
       width = 9, height = 7, dpi = 300, bg = "white")
cat("  Saved fig2_feature_comparison.png\n")

cat("All Paper F figures generated.\n")
