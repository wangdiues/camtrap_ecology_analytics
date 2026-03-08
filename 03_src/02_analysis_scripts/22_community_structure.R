################################################################################
# COMMUNITY STRUCTURE — Six integrated analyses
#   1. Shared prep (data loading, RAI matrix, Bray-Curtis distance)
#   2. Beta diversity + NMDS ordination
#   3. Species co-occurrence analysis (null model + network/heatmap)
#   4. Station clustering + indicator species
#   5. Tiger KDE spatial use
#   6. Prey adequacy per tiger station
################################################################################

suppressPackageStartupMessages({
    library(dplyr)
    library(tidyr)
    library(readr)
    library(lubridate)
    library(ggplot2)
    library(viridis)
    library(patchwork)
    library(scales)
    library(vegan)
    library(sf)
    library(cluster)
})

# Check optional packages availability
has_adehabitatHR <- "adehabitatHR" %in% rownames(installed.packages())
has_indicspecies <- "indicspecies" %in% rownames(installed.packages())
has_igraph       <- "igraph"       %in% rownames(installed.packages())
has_ggnewscale   <- "ggnewscale"   %in% rownames(installed.packages())

if (has_adehabitatHR) suppressPackageStartupMessages(library(adehabitatHR))
if (has_indicspecies) suppressPackageStartupMessages(library(indicspecies))
if (has_igraph) suppressPackageStartupMessages(library(igraph))

# Reassert dplyr verbs — sf/terra mask select/filter
select <- dplyr::select
filter <- dplyr::filter
mutate <- dplyr::mutate
arrange <- dplyr::arrange
summarise <- dplyr::summarise
group_by <- dplyr::group_by
ungroup <- dplyr::ungroup
left_join <- dplyr::left_join
rename <- dplyr::rename

set.seed(42)

theme_set(
    theme_bw(base_size = 12) +
        theme(
            plot.title       = element_text(size = 14, face = "bold"),
            plot.subtitle    = element_text(size = 10, color = "grey40"),
            axis.title       = element_text(size = 11, face = "bold"),
            axis.text        = element_text(size = 9, color = "black"),
            legend.title     = element_text(size = 10, face = "bold"),
            legend.text      = element_text(size = 9),
            panel.grid.minor = element_blank(),
            panel.grid.major = element_line(color = "grey88", linewidth = 0.35),
            strip.background = element_rect(fill = "grey95", color = "grey75"),
            strip.text       = element_text(size = 9, face = "bold"),
            plot.margin      = ggplot2::margin(8, 8, 8, 8)
        )
)

EXCL_HUMAN <- c("Human", "human", "HUMAN")

out_dir <- file.path(cfg$paths$results_dir, "community_structure")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

cat("=== 22: COMMUNITY STRUCTURE ===\n")

# ==============================================================================
# SECTION 1 — DATA LOADING AND SHARED PREPARATION
# ==============================================================================

# Helper functions
to_date_flexible <- function(x) {
    x_chr <- as.character(x)
    out <- rep(as.Date(NA), length(x_chr))
    as_num <- suppressWarnings(as.numeric(x_chr))
    is_excel <- !is.na(as_num) & as_num > 1000 & as_num < 100000
    out[is_excel] <- as.Date(as_num[is_excel], origin = "1899-12-30")
    non_excel <- !is_excel
    if (any(non_excel)) {
        out[non_excel] <- as.Date(suppressWarnings(ymd(x_chr[non_excel], quiet = TRUE)))
    }
    out
}

to_posix <- function(x) {
    p <- suppressWarnings(ymd_hms(x, quiet = TRUE, tz = "UTC"))
    if (all(is.na(p))) p <- suppressWarnings(as.POSIXct(x, tz = "UTC"))
    p
}

# Load canonical data
dat_raw <- read_csv(cfg$paths$cleaned_data_file, show_col_types = FALSE)

# Load species lookup
lookup_path <- file.path(cfg$paths$interim_dir, "species_lookup.csv")
lookup <- read_csv(lookup_path, show_col_types = FALSE)
lookup_unique <- lookup %>% distinct(raw_name, .keep_all = TRUE)
canon_map <- setNames(lookup_unique$canonical_name, lookup_unique$raw_name)
guild_map <- setNames(lookup_unique$functional_group, lookup_unique$raw_name)

# Exclude humans, parse datetime, add canonical species + guild
dat <- dat_raw %>%
    filter(!Species %in% EXCL_HUMAN) %>%
    mutate(
        dt          = to_posix(DateTimeOriginal),
        hour_dec    = hour(dt) + minute(dt) / 60,
        time_rad    = (hour_dec / 24) * 2 * pi,
        month_num   = month(dt),
        Species_can = coalesce(canon_map[Species], Species),
        guild       = coalesce(guild_map[Species], "Unknown")
    )

# Join WorldClim bioclimatic covariates for climate-gradient analyses
bio_path_22 <- file.path(cfg$paths$interim_dir, "station_bioclim.csv")
station_bio_22 <- if (file.exists(bio_path_22)) {
  read_csv(bio_path_22, show_col_types = FALSE) %>%
    select(station, bio1, bio12, bio15)
} else {
  cat("[22] station_bioclim.csv not found — bioclim envfit vectors will be skipped\n")
  NULL
}

# Trap-nights per station — setup→retrieval span (primary) + detection span (cross-check)
# See 06_docs/known_limitations.md (Trap night calculation).
station_effort <- dat %>%
    distinct(station, setup_date, retrieval_date, latitude, longitude) %>%
    mutate(
        setup_dt        = to_date_flexible(setup_date),
        retrieval_dt    = to_date_flexible(retrieval_date),
        setup_final     = pmin(setup_dt, retrieval_dt, na.rm = TRUE),
        retrieval_final = pmax(setup_dt, retrieval_dt, na.rm = TRUE),
        trap_nights     = pmax(as.numeric(retrieval_final - setup_final), 1)
    ) %>%
    select(station, latitude, longitude, setup_final, retrieval_final, trap_nights)

# Add operational_days (first→last detection) as conservative effort cross-check
op_days_22 <- dat %>%
    group_by(station) %>%
    summarise(
        first_detection  = as.Date(min(dt, na.rm = TRUE)),
        last_detection   = as.Date(max(dt, na.rm = TRUE)),
        operational_days = pmax(as.numeric(last_detection - first_detection) + 1, 1),
        .groups = "drop"
    )
station_effort <- station_effort %>%
    left_join(op_days_22, by = "station")

# Independent detections (20-min threshold)
dat_indep <- dat %>%
    arrange(station, Species_can, dt) %>%
    group_by(station, Species_can) %>%
    mutate(
        dt_lag      = lag(dt),
        delta_mins  = as.numeric(difftime(dt, dt_lag, units = "mins")),
        independent = is.na(delta_mins) | delta_mins >= 20
    ) %>%
    ungroup() %>%
    filter(independent)

cat(sprintf(
    "[22] Independent detections (20-min threshold): %d / %d raw\n",
    nrow(dat_indep), nrow(dat)
))

# RAI per station per species
det_long <- dat_indep %>%
    count(station, Species_can, name = "detections") %>%
    left_join(station_effort %>% select(station, trap_nights), by = "station") %>%
    filter(!is.na(trap_nights)) %>%
    mutate(RAI = detections / trap_nights * 100)

# Load pre-computed RAI matrix
rai_matrix_path <- file.path(cfg$paths$results_dir, "community_ecology", "rai_matrix.csv")
if (file.exists(rai_matrix_path)) {
    rai_wide <- read_csv(rai_matrix_path, show_col_types = FALSE)
    cat(sprintf(
        "[22] Loaded pre-computed RAI matrix: %d stations x %d species\n",
        nrow(rai_wide), ncol(rai_wide) - 1
    ))
} else {
    cat("[22] Pre-computed RAI matrix not found, building from scratch...\n")
    rai_wide <- det_long %>%
        select(station, Species_can, RAI) %>%
        pivot_wider(names_from = Species_can, values_from = RAI, values_fill = 0)
}

rai_mat_num <- as.matrix(rai_wide %>% select(-station))
rownames(rai_mat_num) <- rai_wide$station

# Bray-Curtis distance (used in multiple sections)
bc_dist <- vegdist(rai_mat_num, method = "bray")

cat(sprintf(
    "[22] Shared prep complete: %d stations, %d canonical species\n",
    nrow(station_effort), n_distinct(dat_indep$Species_can)
))

# ==============================================================================
# SECTION 2 — BETA DIVERSITY + NMDS ORDINATION
# ==============================================================================
tryCatch(
    {
        cat("\n[22] Section 2: NMDS ordination...\n")

        set.seed(42)
        nmds <- metaMDS(bc_dist, k = 2, trymax = 100, trace = FALSE)

        cat(sprintf("[22]   NMDS stress: %.4f\n", nmds$stress))
        if (nmds$stress > 0.3) {
          warning("NMDS stress > 0.3 -- ordination NOT interpretable; increase k or review data")
        } else if (nmds$stress > 0.2) {
          warning("NMDS stress > 0.2 -- interpret ordination with caution")
        }
        write_csv(data.frame(stress = nmds$stress, k = 2, trymax = 100),
                  file.path(out_dir, "nmds_stress.csv"))

        nmds_scores <- data.frame(
            station = rownames(nmds$points),
            NMDS1 = nmds$points[, 1],
            NMDS2 = nmds$points[, 2],
            stringsAsFactors = FALSE
        ) %>%
            mutate(region = substr(station, 1, 3))

        write_csv(nmds_scores, file.path(out_dir, "nmds_scores.csv"))

        # Try envfit with available variables
        env_df <- station_effort %>%
            filter(station %in% nmds_scores$station) %>%
            select(station, latitude, longitude, trap_nights)

        # Check if disturbance metrics from script 20 are available
        dist_metrics_path <- file.path(
            cfg$paths$results_dir, "spatial_disturbance",
            "station_disturbance_metrics.csv"
        )
        if (file.exists(dist_metrics_path)) {
            dist_metrics <- read_csv(dist_metrics_path, show_col_types = FALSE)
            env_df <- env_df %>%
                left_join(dist_metrics %>% select(station, dist_road_m), by = "station")
        }

        # Add WorldClim bioclim vectors (bio1=temp, bio12=precip, bio15=precip seasonality)
        if (!is.null(station_bio_22)) {
            env_df <- env_df %>%
                left_join(station_bio_22, by = "station") %>%
                mutate(
                    bio1  = ifelse(is.na(bio1),  median(bio1,  na.rm = TRUE), bio1),
                    bio12 = ifelse(is.na(bio12), median(bio12, na.rm = TRUE), bio12),
                    bio15 = ifelse(is.na(bio15), median(bio15, na.rm = TRUE), bio15)
                )
        }

        # Match order to NMDS scores
        env_df <- env_df %>%
            filter(station %in% nmds_scores$station) %>%
            arrange(match(station, nmds_scores$station))

        # Build environmental matrix (numeric only)
        env_cols <- intersect(
            c("latitude", "longitude", "trap_nights", "dist_road_m",
              "bio1", "bio12", "bio15"),
            names(env_df)
        )
        env_mat <- env_df %>% select(all_of(env_cols))

        # Remove any rows/cols with all NAs

        env_mat <- env_mat[, colSums(!is.na(env_mat)) > 0, drop = FALSE]
        # Fill remaining NAs with column means for envfit
        for (col in names(env_mat)) {
            env_mat[[col]][is.na(env_mat[[col]])] <- mean(env_mat[[col]], na.rm = TRUE)
        }

        set.seed(42)
        ef <- tryCatch(
            envfit(nmds, env_mat, perm = 999),
            error = function(e) NULL
        )

        # Significant vectors for overlay
        sig_vectors <- NULL
        if (!is.null(ef)) {
            ef_df <- data.frame(
                var = rownames(ef$vectors$arrows),
                NMDS1 = ef$vectors$arrows[, 1],
                NMDS2 = ef$vectors$arrows[, 2],
                r2 = ef$vectors$r,
                p_value = ef$vectors$pvals,
                stringsAsFactors = FALSE
            )
            sig_vectors <- ef_df %>% filter(p_value < 0.05)
            write_csv(ef_df, file.path(out_dir, "nmds_envfit_results.csv"))
        }

        stress_label <- sprintf("Stress = %.3f", nmds$stress)

        p_nmds <- ggplot(nmds_scores, aes(x = NMDS1, y = NMDS2, color = region)) +
            geom_point(size = 2.5, alpha = 0.8) +
            stat_ellipse(aes(color = region),
                level = 0.95, linewidth = 0.7,
                linetype = "dashed"
            ) +
            scale_color_viridis_d(option = "turbo", name = "Region") +
            annotate("text",
                x = Inf, y = -Inf, hjust = 1.1, vjust = -0.5,
                label = stress_label, size = 3.5, color = "grey30"
            ) +
            labs(
                title = "NMDS Ordination of Camera Stations (Bray-Curtis)",
                subtitle = sprintf(
                    "k=2; %d stations; 95%% confidence ellipses by region prefix",
                    nrow(nmds_scores)
                ),
                x = "NMDS Axis 1",
                y = "NMDS Axis 2"
            ) +
            theme(legend.position = "bottom")

        # Add envfit vectors if significant
        if (!is.null(sig_vectors) && nrow(sig_vectors) > 0) {
            arrow_scale <- max(abs(c(nmds_scores$NMDS1, nmds_scores$NMDS2))) * 0.8
            p_nmds <- p_nmds +
                geom_segment(
                    data = sig_vectors,
                    aes(
                        x = 0, y = 0, xend = NMDS1 * arrow_scale,
                        yend = NMDS2 * arrow_scale
                    ),
                    arrow = arrow(length = unit(0.2, "cm")),
                    color = "grey30", linewidth = 0.7, inherit.aes = FALSE
                ) +
                geom_text(
                    data = sig_vectors,
                    aes(
                        x = NMDS1 * arrow_scale * 1.1, y = NMDS2 * arrow_scale * 1.1,
                        label = var
                    ),
                    size = 3, color = "grey20", inherit.aes = FALSE
                )
        }

        ggsave(file.path(out_dir, "nmds_station_ordination.png"),
            p_nmds,
            width = 9, height = 7, dpi = 300
        )

        cat(sprintf("[22]   NMDS stress: %.3f\n", nmds$stress))
        cat("[22]   Saved: nmds_scores.csv + nmds_station_ordination.png\n")
    },
    error = function(e) {
        message(sprintf("[22] Section 2 ERROR: %s", conditionMessage(e)))
    }
)

# ==============================================================================
# SECTION 3 — SPECIES CO-OCCURRENCE ANALYSIS
# ==============================================================================
tryCatch(
    {
        cat("\n[22] Section 3: Species co-occurrence analysis...\n")

        # Build presence/absence matrix from dat_indep
        pa_df <- dat_indep %>%
            distinct(station, Species_can) %>%
            mutate(present = 1L) %>%
            pivot_wider(names_from = Species_can, values_from = present, values_fill = 0L)

        pa_mat <- as.matrix(pa_df %>% select(-station))
        rownames(pa_mat) <- pa_df$station

        # Filter to species present at >= 5 stations for meaningful analysis
        sp_freq <- colSums(pa_mat > 0)
        keep_sp <- names(sp_freq[sp_freq >= 5])
        pa_mat <- pa_mat[, keep_sp, drop = FALSE]

        cat(sprintf(
            "[22]   P/A matrix: %d stations x %d species (freq >= 5)\n",
            nrow(pa_mat), ncol(pa_mat)
        ))

        n_sp <- ncol(pa_mat)
        n_sites <- nrow(pa_mat)

        # Pairwise co-occurrence: observed vs expected under null
        cooc_results <- list()

        # Null model: row-sum preserving permutation (999 iterations)
        n_perm <- 999

        for (i in seq_len(n_sp - 1)) {
            for (j in (i + 1):n_sp) {
                sp1 <- colnames(pa_mat)[i]
                sp2 <- colnames(pa_mat)[j]

                obs_cooccur <- sum(pa_mat[, i] == 1 & pa_mat[, j] == 1)
                exp_cooccur <- sum(pa_mat[, i]) * sum(pa_mat[, j]) / n_sites

                # Simple null model: shuffle each column independently
                set.seed(42 + i * 100 + j)
                null_cooccurs <- replicate(n_perm, {
                    perm_i <- sample(pa_mat[, i])
                    perm_j <- sample(pa_mat[, j])
                    sum(perm_i == 1 & perm_j == 1)
                })

                null_mean <- mean(null_cooccurs)
                null_sd <- sd(null_cooccurs)

                SES <- if (null_sd > 0) (obs_cooccur - null_mean) / null_sd else 0

                cooc_results[[paste(sp1, sp2, sep = "|")]] <- data.frame(
                    sp1 = sp1,
                    sp2 = sp2,
                    obs = obs_cooccur,
                    exp = round(exp_cooccur, 2),
                    SES = round(SES, 3),
                    direction = if (SES > 0) "positive" else "negative",
                    stringsAsFactors = FALSE
                )
            }
        }

        cooc_tbl <- bind_rows(cooc_results)
        write_csv(cooc_tbl, file.path(out_dir, "species_cooccurrence_pairs.csv"))

        cat(sprintf(
            "[22]   Total pairs: %d, significant (|SES|>1.96): %d\n",
            nrow(cooc_tbl), sum(abs(cooc_tbl$SES) > 1.96)
        ))

        # --- Network or heatmap of significant pairs ---
        sig_pairs <- cooc_tbl %>% filter(abs(SES) > 1.96)

        if (has_igraph && has_ggnewscale && nrow(sig_pairs) > 0) {
            cat("[22]   Using igraph for network plot...\n")

            # Node attributes: size = total RAI, color = guild
            total_rai_sp <- det_long %>%
                group_by(Species_can) %>%
                summarise(total_RAI = sum(RAI, na.rm = TRUE), .groups = "drop")

            all_sp <- unique(c(sig_pairs$sp1, sig_pairs$sp2))
            node_df <- data.frame(species = all_sp, stringsAsFactors = FALSE) %>%
                left_join(total_rai_sp, by = c("species" = "Species_can")) %>%
                mutate(
                    total_RAI = coalesce(total_RAI, 0),
                    guild = coalesce(guild_map[species], "Unknown")
                )

            g <- graph_from_data_frame(
                sig_pairs %>% select(from = sp1, to = sp2, SES, direction),
                directed = FALSE,
                vertices = node_df
            )

            guild_colors <- c(
                "Carnivore" = "firebrick",
                "Ungulate"  = "forestgreen",
                "Primate"   = "darkorange",
                "Bird"      = "steelblue4",
                "Rodent"    = "purple3",
                "Reptile"   = "goldenrod",
                "Pangolin"  = "brown",
                "Unknown"   = "grey50",
                "Domestic"  = "grey70"
            )

            # igraph layout
            set.seed(42)
            layout_coords <- layout_with_fr(g)

            # Convert to ggplot-friendly format
            edge_df <- sig_pairs %>%
                mutate(
                    x_from = layout_coords[match(sp1, all_sp), 1],
                    y_from = layout_coords[match(sp1, all_sp), 2],
                    x_to = layout_coords[match(sp2, all_sp), 1],
                    y_to = layout_coords[match(sp2, all_sp), 2],
                    edge_color = if_else(direction == "positive", "green3", "red3")
                )

            node_plot_df <- node_df %>%
                mutate(
                    x = layout_coords[, 1],
                    y = layout_coords[, 2]
                )

            p_net <- ggplot() +
                geom_segment(
                    data = edge_df,
                    aes(
                        x = x_from, y = y_from, xend = x_to, yend = y_to,
                        linewidth = abs(SES), color = direction
                    ),
                    alpha = 0.5
                ) +
                scale_linewidth_continuous(name = "|SES|", range = c(0.3, 2.5)) +
                scale_color_manual(
                    name = "Association",
                    values = c("positive" = "green3", "negative" = "red3")
                ) +
                ggnewscale::new_scale_color() +
                geom_point(
                    data = node_plot_df,
                    aes(x = x, y = y, size = log1p(total_RAI), color = guild),
                    alpha = 0.9
                ) +
                scale_color_manual(name = "Guild", values = guild_colors) +
                scale_size_continuous(name = "log1p(RAI)", range = c(3, 10)) +
                geom_text(
                    data = node_plot_df,
                    aes(x = x, y = y, label = species),
                    size = 2.2, vjust = -1.2, color = "grey20"
                ) +
                labs(
                    title = "Species Co-occurrence Network",
                    subtitle = sprintf(
                        "Significant pairs (|SES| > 1.96): %d; green = positive, red = negative",
                        nrow(sig_pairs)
                    ),
                    x = NULL, y = NULL
                ) +
                theme_void(base_size = 12) +
                theme(
                    plot.title = element_text(size = 14, face = "bold"),
                    plot.subtitle = element_text(size = 10, color = "grey40"),
                    legend.position = "right"
                )

            tryCatch(
                {
                    ggsave(file.path(out_dir, "species_cooccurrence_network.png"),
                        p_net,
                        width = 12, height = 12, dpi = 300
                    )
                    cat("[22]   Saved: species_cooccurrence_network.png (igraph)\n")
                },
                error = function(e) {
                    # ggnewscale may not be available — fallback to heatmap
                    cat(sprintf(
                        "[22]   igraph plot failed (%s), falling back to heatmap\n",
                        conditionMessage(e)
                    ))
                    has_igraph <<- FALSE
                }
            )
        }

        if (!has_igraph || !has_ggnewscale || nrow(sig_pairs) == 0) {
            # Fallback: SES heatmap
            cat("[22]   Using heatmap fallback for co-occurrence...\n")

            # Keep top 20 most common species for readability
            top_sp <- det_long %>%
                group_by(Species_can) %>%
                summarise(total = sum(detections), .groups = "drop") %>%
                arrange(desc(total)) %>%
                head(20) %>%
                pull(Species_can)

            hm_data <- cooc_tbl %>%
                filter(sp1 %in% top_sp, sp2 %in% top_sp)

            if (nrow(hm_data) > 0) {
                # Make symmetric
                hm_sym <- bind_rows(
                    hm_data %>% select(sp1, sp2, SES),
                    hm_data %>% select(sp1 = sp2, sp2 = sp1, SES)
                ) %>%
                    mutate(
                        sp1 = factor(sp1, levels = top_sp),
                        sp2 = factor(sp2, levels = top_sp)
                    )

                p_hm <- ggplot(hm_sym, aes(x = sp1, y = sp2, fill = SES)) +
                    geom_tile(color = "white", linewidth = 0.2) +
                    scale_fill_gradient2(
                        low = "red3", mid = "white", high = "green4",
                        midpoint = 0, name = "SES",
                        limits = c(
                            -max(abs(hm_sym$SES), na.rm = TRUE),
                            max(abs(hm_sym$SES), na.rm = TRUE)
                        )
                    ) +
                    labs(
                        title = "Species Co-occurrence SES Heatmap (Top 20)",
                        subtitle = "SES > 1.96 = positive association; SES < -1.96 = negative association",
                        x = NULL, y = NULL
                    ) +
                    theme(
                        axis.text.x = element_text(angle = 55, hjust = 1, size = 7),
                        axis.text.y = element_text(size = 7)
                    )

                ggsave(file.path(out_dir, "species_cooccurrence_network.png"),
                    p_hm,
                    width = 12, height = 12, dpi = 300
                )
                cat("[22]   Saved: species_cooccurrence_network.png (heatmap)\n")
            }
        }

        cat("[22]   Saved: species_cooccurrence_pairs.csv\n")
    },
    error = function(e) {
        message(sprintf("[22] Section 3 ERROR: %s", conditionMessage(e)))
    }
)

# ==============================================================================
# SECTION 4 — STATION CLUSTERING + INDICATOR SPECIES
# ==============================================================================
tryCatch(
    {
        cat("\n[22] Section 4: Station clustering + indicator species...\n")

        # Hierarchical clustering (Ward's D2)
        hc <- hclust(bc_dist, method = "ward.D2")

        # Determine optimal k: silhouette analysis for k = 2:6
        sil_avg <- sapply(2:6, function(k) {
            cl <- cutree(hc, k = k)
            sil <- silhouette(cl, bc_dist)
            mean(sil[, 3])
        })

        k_opt <- which.max(sil_avg) + 1 # offset because we start at k=2
        cat(sprintf(
            "[22]   Optimal clusters (max avg silhouette): k = %d (sil = %.3f)\n",
            k_opt, sil_avg[k_opt - 1]
        ))

        cluster_id <- cutree(hc, k = k_opt)

        # Map: stations coloured by cluster_id
        cluster_df <- data.frame(
            station = names(cluster_id),
            cluster_id = factor(cluster_id),
            stringsAsFactors = FALSE
        )

        # Build sf for stations
        stations_sf_cl <- station_effort %>%
            filter(
                !is.na(latitude), !is.na(longitude),
                station %in% cluster_df$station
            ) %>%
            left_join(cluster_df, by = "station") %>%
            st_as_sf(coords = c("longitude", "latitude"), crs = 4326)

        # Load AOI
        gpkg_path <- file.path(cfg$paths$data_dir, "01_external", "spatial_data.gpkg")
        aoi <- st_read(gpkg_path, layer = "study_area", quiet = TRUE) %>%
            st_union() %>%
            st_transform(4326)

        p_cluster <- ggplot() +
            geom_sf(data = aoi, fill = NA, color = "black", linewidth = 1.0) +
            geom_sf(
                data = stations_sf_cl,
                aes(color = cluster_id), size = 2.5, alpha = 0.85
            ) +
            scale_color_viridis_d(option = "turbo", name = "Cluster") +
            labs(
                title = "Station Clusters Based on Community Composition",
                subtitle = sprintf(
                    "Ward's D2 on Bray-Curtis distance; k = %d (max avg silhouette = %.3f)",
                    k_opt, sil_avg[k_opt - 1]
                )
            ) +
            theme(legend.position = "right")

        ggsave(file.path(out_dir, "station_clusters_map.png"),
            p_cluster,
            width = 9, height = 7, dpi = 300
        )

        # --- Indicator species ---
        if (has_indicspecies) {
            cat("[22]   Running indicspecies::multipatt...\n")

            # Need P/A matrix aligned to cluster assignments
            pa_for_indval <- dat_indep %>%
                filter(station %in% names(cluster_id)) %>%
                distinct(station, Species_can) %>%
                mutate(present = 1L) %>%
                pivot_wider(names_from = Species_can, values_from = present, values_fill = 0L)

            pa_mat_iv <- as.matrix(pa_for_indval %>% select(-station))
            rownames(pa_mat_iv) <- pa_for_indval$station

            # Align cluster vector
            cl_vec <- cluster_id[pa_for_indval$station]

            set.seed(42)
            indval <- tryCatch(
                multipatt(pa_mat_iv, cl_vec,
                    func = "IndVal.g",
                    control = how(nperm = 999)
                ),
                error = function(e) NULL
            )

            if (!is.null(indval)) {
                indval_summary <- summary(indval)

                # Determine which cluster each species is an indicator for
                # s.1, s.2, ... columns mark cluster membership (1/0)
                s_cols <- grep("^s\\.", names(indval$sign), value = TRUE)
                if (length(s_cols) > 0) {
                    cluster_assign <- apply(
                        indval$sign[, s_cols, drop = FALSE], 1,
                        function(row) as.integer(sub("s\\.", "", names(which.max(row))))
                    )
                } else {
                    cluster_assign <- rep(1L, nrow(indval$sign))
                }

                # Extract results
                iv_df <- data.frame(
                    species = rownames(indval$sign),
                    cluster = cluster_assign,
                    stat    = indval$sign$stat,
                    p_value = indval$sign$p.value,
                    stringsAsFactors = FALSE
                ) %>%
                    filter(p_value < 0.05) %>%
                    group_by(cluster) %>%
                    arrange(desc(stat)) %>%
                    slice_head(n = 3) %>%
                    ungroup() %>%
                    rename(IndVal = stat)

                write_csv(iv_df, file.path(out_dir, "indicator_species_table.csv"))
                cat(sprintf(
                    "[22]   Indicator species found: %d (top 3 per cluster, p<0.05)\n",
                    nrow(iv_df)
                ))
            } else {
                cat("[22]   indicspecies::multipatt failed, using relative RAI fallback\n")
                has_indicspecies <- FALSE
            }
        }

        if (!has_indicspecies) {
            # Fallback: top 3 by relative RAI per cluster
            cat("[22]   Using relative RAI fallback for indicator species\n")
            cluster_rai <- det_long %>%
                filter(station %in% names(cluster_id)) %>%
                mutate(cluster = cluster_id[station]) %>%
                group_by(cluster, Species_can) %>%
                summarise(mean_RAI = mean(RAI, na.rm = TRUE), .groups = "drop")

            overall_mean <- det_long %>%
                group_by(Species_can) %>%
                summarise(overall_RAI = mean(RAI, na.rm = TRUE), .groups = "drop")

            indicator_fb <- cluster_rai %>%
                left_join(overall_mean, by = "Species_can") %>%
                mutate(relRAI = mean_RAI / pmax(overall_RAI, 0.01)) %>%
                group_by(cluster) %>%
                arrange(desc(relRAI)) %>%
                slice_head(n = 3) %>%
                ungroup() %>%
                select(cluster, species = Species_can, IndVal_or_relRAI = relRAI) %>%
                mutate(p_value = NA_real_)

            write_csv(indicator_fb, file.path(out_dir, "indicator_species_table.csv"))
            cat(sprintf("[22]   Indicator species (relative RAI): %d\n", nrow(indicator_fb)))
        }

        cat("[22]   Saved: station_clusters_map.png + indicator_species_table.csv\n")
    },
    error = function(e) {
        message(sprintf("[22] Section 4 ERROR: %s", conditionMessage(e)))
    }
)

# ==============================================================================
# SECTION 5 — TIGER KDE SPATIAL USE
# ==============================================================================
tryCatch(
    {
        cat("\n[22] Section 5: Tiger KDE spatial use...\n")

        # Tiger detection points (one per station)
        # dat_indep already carries latitude/longitude from raw data — no join needed
        tiger_pts <- dat_indep %>%
            filter(Species_can == "Tiger") %>%
            distinct(station, .keep_all = TRUE) %>%
            filter(!is.na(latitude), !is.na(longitude))

        if (nrow(tiger_pts) < 5) {
            cat("[22]   Too few tiger stations for KDE (<5). Skipping.\n")
        } else {
            tiger_sf <- st_as_sf(tiger_pts, coords = c("longitude", "latitude"), crs = 4326)

            # Load AOI
            gpkg_path <- file.path(cfg$paths$data_dir, "01_external", "spatial_data.gpkg")
            aoi <- st_read(gpkg_path, layer = "study_area", quiet = TRUE) %>%
                st_union() %>%
                st_transform(4326)

            if (has_adehabitatHR) {
                cat("[22]   Using adehabitatHR for KDE...\n")
                tiger_sp <- as(tiger_sf, "Spatial")

                tryCatch(
                    {
                        kud <- kernelUD(tiger_sp, h = "href")
                        kde95 <- getverticeshr(kud, percent = 95)
                        kde50 <- getverticeshr(kud, percent = 50)

                        kde95_sf <- st_as_sf(kde95) %>% st_transform(4326)
                        kde50_sf <- st_as_sf(kde50) %>% st_transform(4326)

                        p_tiger <- ggplot() +
                            geom_sf(data = aoi, fill = NA, color = "black", linewidth = 1.0) +
                            geom_sf(
                                data = kde95_sf, fill = "gold", alpha = 0.2, color = "gold3",
                                linewidth = 0.7
                            ) +
                            geom_sf(
                                data = kde50_sf, fill = "darkorange", alpha = 0.3,
                                color = "darkorange3", linewidth = 0.7
                            ) +
                            geom_sf(data = tiger_sf, color = "firebrick", size = 2, alpha = 0.9) +
                            labs(
                                title = "Tiger Spatial Use \u2014 Kernel Density Estimation",
                                subtitle = "Gold = 95% KDE; Orange = 50% core area; Points = detection stations",
                                x = NULL, y = NULL
                            ) +
                            theme(legend.position = "none")

                        ggsave(file.path(out_dir, "tiger_spatial_use_kde.png"),
                            p_tiger,
                            width = 9, height = 7, dpi = 300
                        )

                        cat("[22]   Saved: tiger_spatial_use_kde.png (adehabitatHR)\n")
                    },
                    error = function(e) {
                        cat(sprintf(
                            "[22]   adehabitatHR KDE failed: %s, using MASS fallback\n",
                            conditionMessage(e)
                        ))
                        has_adehabitatHR <<- FALSE
                    }
                )
            }

            if (!has_adehabitatHR) {
                cat("[22]   Using MASS::kde2d fallback for tiger KDE...\n")

                lon_vec <- tiger_pts$longitude
                lat_vec <- tiger_pts$latitude

                k <- MASS::kde2d(lon_vec, lat_vec,
                    n = 200,
                    lims = c(
                        range(lon_vec) + c(-0.1, 0.1),
                        range(lat_vec) + c(-0.1, 0.1)
                    )
                )

                kde_df <- data.frame(
                    expand.grid(x = k$x, y = k$y),
                    z = as.vector(k$z)
                )

                q50 <- quantile(k$z, 0.5)
                q95 <- quantile(k$z, 0.05)

                p_tiger <- ggplot() +
                    geom_sf(data = aoi, fill = NA, color = "black", linewidth = 1.0) +
                    geom_contour_filled(
                        data = kde_df, aes(x = x, y = y, z = z),
                        bins = 8, alpha = 0.6
                    ) +
                    scale_fill_viridis_d(option = "inferno", name = "KDE\nDensity") +
                    geom_sf(data = tiger_sf, color = "orange", size = 2, alpha = 0.9) +
                    labs(
                        title = "Tiger Spatial Use \u2014 Kernel Density Estimation",
                        subtitle = "MASS::kde2d fallback; orange points = detection stations",
                        x = NULL, y = NULL
                    ) +
                    theme(legend.position = "right")

                ggsave(file.path(out_dir, "tiger_spatial_use_kde.png"),
                    p_tiger,
                    width = 9, height = 7, dpi = 300
                )

                cat("[22]   Saved: tiger_spatial_use_kde.png (MASS fallback)\n")
            }
        }
    },
    error = function(e) {
        message(sprintf("[22] Section 5 ERROR: %s", conditionMessage(e)))
    }
)

# ==============================================================================
# SECTION 6 — PREY ADEQUACY PER TIGER STATION
# ==============================================================================
tryCatch(
    {
        cat("\n[22] Section 6: Prey adequacy per tiger station...\n")

        # Prey species (canonical names — checked against species_lookup)
        prey_species <- c(
            "Sambar", "Barking Deer", "Gaur", "Wild Boar",
            "Himalayan Serow", "Asiatic Water Buffalo"
        )

        # Tiger stations
        tiger_stations_list <- dat_indep %>%
            filter(Species_can == "Tiger") %>%
            distinct(station) %>%
            pull(station)

        # Tiger RAI per station
        tiger_rai <- det_long %>%
            filter(Species_can == "Tiger") %>%
            select(station, tiger_RAI = RAI)

        # Prey RAI per station
        prey_rai <- det_long %>%
            filter(Species_can %in% prey_species) %>%
            group_by(station) %>%
            summarise(prey_RAI = sum(RAI, na.rm = TRUE), .groups = "drop")

        # Build table
        prey_tbl <- station_effort %>%
            select(station, latitude, longitude, trap_nights) %>%
            left_join(tiger_rai, by = "station") %>%
            left_join(prey_rai, by = "station") %>%
            mutate(
                tiger_RAI = coalesce(tiger_RAI, 0),
                prey_RAI = coalesce(prey_RAI, 0),
                in_tiger_territory = station %in% tiger_stations_list,
                region = substr(station, 1, 3),
                short_effort = trap_nights <= 7
            )

        write_csv(prey_tbl %>% select(
            station, tiger_RAI, prey_RAI, trap_nights, in_tiger_territory, region
        ), file.path(out_dir, "prey_tiger_station_table.csv"))

        # SHORT_EFFORT_THRESH for flagging
        SHORT_EFFORT_THRESH <- 7

        # Correlation (exclude short-effort stations)
        df_normal <- prey_tbl %>% filter(!short_effort)
        ct <- tryCatch(
            cor.test(log1p(df_normal$prey_RAI), log1p(df_normal$tiger_RAI),
                method = "pearson"
            ),
            error = function(e) NULL
        )

        cor_label <- if (!is.null(ct) && nrow(df_normal) >= 3) {
            sprintf(
                "r = %.2f, p = %.3f\n(n = %d; short-effort excluded)",
                ct$estimate, ct$p.value, nrow(df_normal)
            )
        } else {
            sprintf("n = %d normal-effort stations", nrow(df_normal))
        }

        # Break values for back-transformed axis labels
        raw_breaks <- c(0, 1, 5, 10, 50, 100, 500, 1000)
        log_breaks <- log1p(raw_breaks)

        p_prey <- ggplot(prey_tbl, aes(x = log1p(prey_RAI), y = log1p(tiger_RAI))) +
            geom_smooth(
                data = prey_tbl %>% filter(!short_effort),
                method = "lm", se = TRUE, color = "firebrick",
                fill = "firebrick", alpha = 0.15, linewidth = 0.9,
                formula = y ~ x
            ) +
            geom_point(
                aes(
                    color = region,
                    shape = if_else(short_effort,
                        "Short effort (\u22647 TN)", "Normal effort"
                    )
                ),
                alpha = 0.8, size = 2.8
            ) +
            scale_color_viridis_d(option = "turbo", name = "Region") +
            scale_shape_manual(
                name   = "Effort",
                values = c("Normal effort" = 16, "Short effort (\u22647 TN)" = 17)
            ) +
            scale_x_continuous(
                name   = "log1p(Prey RAI)",
                breaks = log_breaks,
                labels = raw_breaks
            ) +
            scale_y_continuous(
                name   = "log1p(Tiger RAI)",
                breaks = log_breaks,
                labels = raw_breaks
            ) +
            annotate("text",
                x = Inf, y = -Inf, hjust = 1.05, vjust = -0.5,
                label = cor_label, size = 3.4, color = "grey30"
            ) +
            labs(
                title    = "Prey Adequacy: Prey RAI vs Tiger RAI per Station",
                subtitle = "Prey = Sambar, Barking Deer, Gaur, Wild Boar, Serow, Water Buffalo\nOrange triangles = stations with \u22647 trap-nights (RAI inflated)"
            ) +
            theme(legend.position = "bottom")

        ggsave(file.path(out_dir, "prey_adequacy_tiger_scatter.png"),
            p_prey,
            width = 8, height = 7, dpi = 300
        )

        cat("[22]   Saved: prey_tiger_station_table.csv + prey_adequacy_tiger_scatter.png\n")
    },
    error = function(e) {
        message(sprintf("[22] Section 6 ERROR: %s", conditionMessage(e)))
    }
)

cat("\n=== 22: COMMUNITY STRUCTURE COMPLETE ===\n")
cat(sprintf("Outputs written to: %s\n", out_dir))
