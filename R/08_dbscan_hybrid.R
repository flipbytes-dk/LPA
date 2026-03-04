# ==============================================================================
# 08_dbscan_hybrid.R — DBSCAN + UMAP + Hybrid Comparison with LPA
# ==============================================================================
source("R/00_setup.R")
library(dbscan)
library(umap)
library(factoextra)

df <- readRDS(file.path(data_proc, "07_lpa_assigned.rds"))

lpa_vars <- c("JS_T0", "OC_T0", "JE_T0", "JP_T0", "JAlt_T0")

# Prepare data (complete cases, standardized)
df_complete <- df %>%
  filter(!is.na(lpa_profile)) %>%
  drop_na(all_of(lpa_vars))

scaled_data <- df_complete %>%
  select(all_of(lpa_vars)) %>%
  scale()

cat(sprintf("Working with %d complete cases, %d variables\n",
            nrow(scaled_data), ncol(scaled_data)))

# ==============================================================================
# PART 1: UMAP DIMENSIONALITY REDUCTION
# ==============================================================================
cat("\n=== UMAP Dimensionality Reduction ===\n")

set.seed(42)
umap_result <- umap(scaled_data, n_neighbors = 15, min_dist = 0.1, n_components = 2)

df_complete <- df_complete %>%
  mutate(
    umap_1 = umap_result$layout[, 1],
    umap_2 = umap_result$layout[, 2]
  )

# ==============================================================================
# PART 2: DBSCAN PARAMETER SELECTION
# ==============================================================================
cat("\n=== DBSCAN Parameter Selection ===\n")

# k-NN distance plot to find optimal eps
png(file.path(figures_dir, "08_knn_distance_plot.png"), width = 800, height = 500, res = 150)
kNNdistplot(scaled_data, k = 5)
abline(h = 1.5, lty = 2, col = "red")
title("k-NN Distance Plot (k=5) — Find Elbow for eps")
dev.off()

# Compute k-NN distances for programmatic elbow detection
knn_dist <- sort(kNNdist(scaled_data, k = 5))
cat("Suggested eps values to try: ")
# Look for the elbow region
candidate_eps <- c(1.0, 1.5, 2.0, 2.5)
cat(paste(candidate_eps, collapse = ", "), "\n")

# ==============================================================================
# PART 3: DBSCAN EXECUTION
# ==============================================================================
cat("\n=== DBSCAN Clustering ===\n")

# Try multiple eps values and compare
dbscan_results <- tibble()
for (eps_val in candidate_eps) {
  db <- dbscan(scaled_data, eps = eps_val, minPts = 5)
  n_clusters <- max(db$cluster)
  n_noise <- sum(db$cluster == 0)
  dbscan_results <- bind_rows(dbscan_results, tibble(
    eps = eps_val,
    n_clusters = n_clusters,
    n_noise = n_noise,
    pct_noise = round(100 * n_noise / nrow(scaled_data), 1)
  ))
  cat(sprintf("  eps=%.1f: %d clusters, %d noise points (%.1f%%)\n",
              eps_val, n_clusters, n_noise, 100 * n_noise / nrow(scaled_data)))
}

# Select eps that gives reasonable number of clusters (2-8) with <20% noise
best_eps_row <- dbscan_results %>%
  filter(n_clusters >= 2, n_clusters <= 8, pct_noise < 25) %>%
  slice_min(pct_noise)

if (nrow(best_eps_row) > 0) {
  best_eps <- best_eps_row$eps[1]
} else {
  best_eps <- 1.5  # fallback
}
cat(sprintf("\nSelected eps = %.1f\n", best_eps))

# Final DBSCAN
db_final <- dbscan(scaled_data, eps = best_eps, minPts = 5)
df_complete$dbscan_cluster <- db_final$cluster

cat(sprintf("DBSCAN result: %d clusters + noise\n", max(db_final$cluster)))
print(table(db_final$cluster))

# ==============================================================================
# PART 4: VISUALIZATION — UMAP colored by different methods
# ==============================================================================
cat("\n=== UMAP Visualizations ===\n")

# (a) Colored by LPA profile
p_umap_lpa <- df_complete %>%
  ggplot(aes(x = umap_1, y = umap_2, color = factor(lpa_profile))) +
  geom_point(alpha = 0.6, size = 1.5) +
  scale_color_brewer(palette = "Set1") +
  labs(title = "UMAP — Colored by LPA Profile",
       x = "UMAP 1", y = "UMAP 2", color = "LPA Profile")

# (b) Colored by DBSCAN cluster
p_umap_dbscan <- df_complete %>%
  mutate(dbscan_label = ifelse(dbscan_cluster == 0, "Noise", as.character(dbscan_cluster))) %>%
  ggplot(aes(x = umap_1, y = umap_2, color = dbscan_label)) +
  geom_point(alpha = 0.6, size = 1.5) +
  scale_color_manual(values = c("Noise" = "grey50",
                                setNames(viridis::viridis(max(db_final$cluster)),
                                         as.character(1:max(db_final$cluster))))) +
  labs(title = "UMAP — Colored by DBSCAN Cluster",
       x = "UMAP 1", y = "UMAP 2", color = "DBSCAN Cluster")

# (c) Colored by PWS segment
p_umap_pws <- df_complete %>%
  filter(!is.na(pws_segment)) %>%
  ggplot(aes(x = umap_1, y = umap_2, color = pws_segment)) +
  geom_point(alpha = 0.6, size = 1.5) +
  scale_color_manual(values = c(
    "ES" = "#2166AC", "RS" = "#FDAE61", "EL" = "#D73027", "RL" = "#7570B3"
  )) +
  labs(title = "UMAP — Colored by PWS Segment",
       x = "UMAP 1", y = "UMAP 2", color = "PWS Segment")

# Combined plot
library(patchwork)
p_combined <- p_umap_lpa + p_umap_dbscan + p_umap_pws +
  plot_layout(ncol = 3) +
  plot_annotation(title = "UMAP Embeddings: Three Clustering Lenses",
                  theme = theme(plot.title = element_text(size = 16, face = "bold")))

ggsave(file.path(figures_dir, "08_umap_three_lenses.png"),
       p_combined, width = 18, height = 6, dpi = 150)

# Individual saves
ggsave(file.path(figures_dir, "08_umap_lpa.png"), p_umap_lpa, width = 8, height = 6, dpi = 150)
ggsave(file.path(figures_dir, "08_umap_dbscan.png"), p_umap_dbscan, width = 8, height = 6, dpi = 150)
ggsave(file.path(figures_dir, "08_umap_pws.png"), p_umap_pws, width = 8, height = 6, dpi = 150)

# ==============================================================================
# PART 5: HYBRID COMPARISON
# ==============================================================================
cat("\n=== Hybrid Comparison: LPA vs DBSCAN ===\n")

# Cross-tabulation
cross_db_lpa <- table(DBSCAN = df_complete$dbscan_cluster, LPA = df_complete$lpa_profile)
cat("DBSCAN x LPA cross-tabulation:\n")
print(cross_db_lpa)

# Identify noise points — potential anomalies
noise_points <- df_complete %>% filter(dbscan_cluster == 0)
cat(sprintf("\nNoise points (DBSCAN anomalies): %d\n", nrow(noise_points)))

if (nrow(noise_points) > 0) {
  cat("Noise point profiles (mean scores):\n")
  noise_points %>%
    summarise(
      across(all_of(c(lpa_vars, "TI_T0")), ~round(mean(.x, na.rm = TRUE), 2))
    ) %>%
    print()

  cat("\nNoise points LPA profile distribution:\n")
  print(table(noise_points$lpa_profile))

  cat("Noise points PWS segment distribution:\n")
  print(table(noise_points$pws_segment))
}

# Transitional state indicator: where LPA and DBSCAN disagree
# (respondents in DBSCAN cluster that spans multiple LPA profiles)
cluster_lpa_entropy <- df_complete %>%
  filter(dbscan_cluster > 0) %>%
  group_by(dbscan_cluster) %>%
  summarise(
    n = n(),
    n_lpa_profiles = n_distinct(lpa_profile),
    dominant_profile = names(sort(table(lpa_profile), decreasing = TRUE))[1],
    dominant_pct = round(100 * max(table(lpa_profile)) / n(), 1),
    .groups = "drop"
  )

cat("\nDBSCAN cluster composition by LPA profile:\n")
print(cluster_lpa_entropy)

# Flag transitional respondents (in mixed DBSCAN clusters)
mixed_clusters <- cluster_lpa_entropy %>%
  filter(n_lpa_profiles > 1, dominant_pct < 80) %>%
  pull(dbscan_cluster)

df_complete <- df_complete %>%
  mutate(
    is_noise = dbscan_cluster == 0,
    is_transitional = dbscan_cluster %in% mixed_clusters
  )

cat(sprintf("\nTransitional state respondents: %d\n",
            sum(df_complete$is_transitional)))

# ==============================================================================
# PART 6: SILHOUETTE ANALYSIS
# ==============================================================================
cat("\n=== Silhouette Analysis ===\n")

# LPA silhouette
lpa_sil <- cluster::silhouette(df_complete$lpa_profile, dist(scaled_data))
cat(sprintf("LPA average silhouette width: %.3f\n", mean(lpa_sil[, 3])))

# DBSCAN silhouette (excluding noise)
if (sum(df_complete$dbscan_cluster > 0) > 10) {
  db_subset <- df_complete$dbscan_cluster > 0
  db_sil <- cluster::silhouette(df_complete$dbscan_cluster[db_subset],
                                 dist(scaled_data[db_subset, ]))
  cat(sprintf("DBSCAN average silhouette width (excl. noise): %.3f\n", mean(db_sil[, 3])))
}

# ==============================================================================
# PART 7: SAVE
# ==============================================================================

# Merge DBSCAN results back to main df
df <- df %>%
  left_join(
    df_complete %>% select(respondent_id, dbscan_cluster, is_noise, is_transitional,
                           umap_1, umap_2),
    by = "respondent_id"
  )

saveRDS(df, file.path(data_proc, "08_hybrid_clusters.rds"))

cat("\n=== DBSCAN Hybrid Analysis complete ===\n")
