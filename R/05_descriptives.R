# ==============================================================================
# 05_descriptives.R — Descriptive Stats, Correlations, Temporal Dynamics
# ==============================================================================
source("R/00_setup.R")
library(corrplot)

df <- readRDS(file.path(data_proc, "04_construct_scores.rds"))

constructs <- c("JS", "OC", "JE", "TI", "JP", "JAlt", "PS", "PL", "IPC", "EPC")

# ==============================================================================
# PART 1: DESCRIPTIVE STATISTICS
# ==============================================================================
cat("=== Descriptive Statistics ===\n\n")

# Full descriptive table across all time points
desc_all <- tibble()
for (ct in constructs) {
  for (tp in c("T12", "T6", "T0")) {
    col <- paste0(ct, "_", tp)
    if (col %in% names(df)) {
      vals <- df[[col]]
      desc_all <- bind_rows(desc_all, tibble(
        construct  = ct,
        time_point = tp,
        n          = sum(!is.na(vals)),
        mean       = round(mean(vals, na.rm = TRUE), 3),
        sd         = round(sd(vals, na.rm = TRUE), 3),
        median     = round(median(vals, na.rm = TRUE), 2),
        skewness   = round(psych::skew(vals), 3),
        kurtosis   = round(psych::kurtosi(vals), 3)
      ))
    }
  }
}

cat("Descriptive statistics:\n")
print(desc_all, n = 40)
write_csv(desc_all, file.path(tables_dir, "05_descriptive_stats.csv"))

# ==============================================================================
# PART 2: TEMPORAL TRAJECTORY PLOTS
# ==============================================================================
cat("\n=== Temporal Trajectories ===\n")

# Reshape to long format for plotting
temporal_long <- df %>%
  select(respondent_id, matches("^(JS|OC|JE|TI|JP|JAlt|PS|PL|IPC|EPC)_(T12|T6|T0)$")) %>%
  pivot_longer(-respondent_id,
               names_to = c("construct", "time"),
               names_pattern = "^(.+)_(T12|T6|T0)$",
               values_to = "score") %>%
  mutate(
    time = factor(time, levels = c("T12", "T6", "T0"),
                  labels = c("T-12", "T-6", "T0")),
    time_num = as.numeric(time)
  )

# Mean trajectory plot
p_trajectory <- temporal_long %>%
  group_by(construct, time) %>%
  summarise(
    mean_score = mean(score, na.rm = TRUE),
    se = sd(score, na.rm = TRUE) / sqrt(n()),
    .groups = "drop"
  ) %>%
  ggplot(aes(x = time, y = mean_score, color = construct, group = construct)) +
  geom_line(linewidth = 1) +
  geom_point(size = 3) +
  geom_errorbar(aes(ymin = mean_score - 1.96 * se, ymax = mean_score + 1.96 * se),
                width = 0.1) +
  scale_color_viridis_d() +
  labs(title = "Construct Mean Trajectories (T-12 to T0)",
       subtitle = "Error bars = 95% CI",
       x = "Time Point", y = "Mean Score (1-5)", color = "Construct") +
  coord_cartesian(ylim = c(1, 5))

ggsave(file.path(figures_dir, "05_temporal_trajectories.png"),
       p_trajectory, width = 10, height = 6, dpi = 150)

# Faceted version
p_traj_facet <- temporal_long %>%
  group_by(construct, time) %>%
  summarise(
    mean_score = mean(score, na.rm = TRUE),
    se = sd(score, na.rm = TRUE) / sqrt(n()),
    .groups = "drop"
  ) %>%
  ggplot(aes(x = time, y = mean_score, group = 1)) +
  geom_line(color = "#2166AC", linewidth = 1) +
  geom_point(color = "#2166AC", size = 3) +
  geom_ribbon(aes(ymin = mean_score - 1.96 * se, ymax = mean_score + 1.96 * se),
              alpha = 0.2, fill = "#2166AC") +
  facet_wrap(~construct, scales = "free_y", ncol = 3) +
  labs(title = "Temporal Trajectories by Construct",
       x = "Time Point", y = "Mean Score")

ggsave(file.path(figures_dir, "05_trajectories_faceted.png"),
       p_traj_facet, width = 12, height = 10, dpi = 150)

# ==============================================================================
# PART 3: PAIRED COMPARISONS ACROSS TIME
# ==============================================================================
cat("\n=== Temporal Change Tests ===\n")

change_tests <- tibble()
for (ct in constructs) {
  t12 <- df[[paste0(ct, "_T12")]]
  t0  <- df[[paste0(ct, "_T0")]]
  if (is.null(t12) | is.null(t0)) next

  # Paired t-test (T0 vs T-12)
  tt <- t.test(t0, t12, paired = TRUE)
  # Cohen's d
  d <- mean(t0 - t12, na.rm = TRUE) / sd(t0 - t12, na.rm = TRUE)

  change_tests <- bind_rows(change_tests, tibble(
    construct   = ct,
    mean_T12    = round(mean(t12, na.rm = TRUE), 3),
    mean_T0     = round(mean(t0, na.rm = TRUE), 3),
    mean_change = round(mean(t0 - t12, na.rm = TRUE), 3),
    t_stat      = round(tt$statistic, 3),
    p_value     = round(tt$p.value, 4),
    cohens_d    = round(d, 3),
    sig         = case_when(
      tt$p.value < 0.001 ~ "***",
      tt$p.value < 0.01  ~ "**",
      tt$p.value < 0.05  ~ "*",
      TRUE ~ "ns"
    )
  ))
}

cat("Temporal change (T0 - T12):\n")
print(change_tests)
write_csv(change_tests, file.path(tables_dir, "05_temporal_change_tests.csv"))

# ==============================================================================
# PART 4: CORRELATION ANALYSIS
# ==============================================================================
cat("\n=== Correlation Analysis (T0) ===\n")

# Construct-level correlations at T0
t0_cols <- paste0(constructs, "_T0")
t0_cols <- t0_cols[t0_cols %in% names(df)]

cor_data <- df %>% select(all_of(t0_cols)) %>% na.omit()
cor_mat <- cor(cor_data)

# Rename for clean display
colnames(cor_mat) <- rownames(cor_mat) <- str_remove(colnames(cor_mat), "_T0")

cat("Correlation matrix at T0:\n")
print(round(cor_mat, 3))
write_csv(as.data.frame(cor_mat) %>% rownames_to_column("construct"),
          file.path(tables_dir, "05_correlation_matrix_T0.csv"))

# Correlation plot
png(file.path(figures_dir, "05_correlation_heatmap_T0.png"),
    width = 800, height = 800, res = 150)
plot_corr(cor_mat, title = "Construct Correlations at T0")
dev.off()

# Correlations with TI specifically
cat("\nCorrelations with Turnover Intention (TI) at T0:\n")
ti_cors <- cor_mat["TI", ]
print(sort(ti_cors, decreasing = TRUE))

# ==============================================================================
# PART 5: CORRELATIONS WITH TREND SCORES
# ==============================================================================
cat("\n=== Trend Score Correlations ===\n")

trend_cols <- paste0(constructs, "_Trend")
trend_cols <- trend_cols[trend_cols %in% names(df)]

if (length(trend_cols) > 2) {
  trend_data <- df %>% select(all_of(trend_cols)) %>% na.omit()
  trend_cor <- cor(trend_data)
  colnames(trend_cor) <- rownames(trend_cor) <- str_remove(colnames(trend_cor), "_Trend")

  cat("Trend score correlation matrix:\n")
  print(round(trend_cor, 3))

  png(file.path(figures_dir, "05_trend_correlations.png"),
      width = 800, height = 800, res = 150)
  plot_corr(trend_cor, title = "Trend Score Correlations")
  dev.off()
}

# ==============================================================================
# PART 6: CROSS-LAGGED CORRELATIONS
# ==============================================================================
cat("\n=== Cross-Lagged Correlations ===\n")

# Does JS at T-12 predict TI at T0 (controlling for TI at T-12)?
ivs <- c("JS", "OC", "JE", "JP", "JAlt")

cross_lag <- tibble()
for (iv in ivs) {
  iv_t12 <- df[[paste0(iv, "_T12")]]
  ti_t12 <- df$TI_T12
  ti_t0  <- df$TI_T0

  if (any(is.null(c(iv_t12, ti_t12, ti_t0)))) next

  # Partial correlation: IV_T12 with TI_T0, controlling for TI_T12
  mod <- lm(ti_t0 ~ ti_t12 + iv_t12, data = df)
  s <- summary(mod)
  coef_iv <- s$coefficients["iv_t12", ]

  cross_lag <- bind_rows(cross_lag, tibble(
    IV          = iv,
    beta        = round(coef_iv["Estimate"], 3),
    se          = round(coef_iv["Std. Error"], 3),
    t_value     = round(coef_iv["t value"], 3),
    p_value     = round(coef_iv["Pr(>|t|)"], 4)
  ))
}

cat("Cross-lagged effects: IV(T-12) -> TI(T0), controlling for TI(T-12):\n")
print(cross_lag)
write_csv(cross_lag, file.path(tables_dir, "05_cross_lagged_effects.csv"))

cat("\n=== Descriptive analysis complete ===\n")
