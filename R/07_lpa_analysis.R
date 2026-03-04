# ==============================================================================
# 07_lpa_analysis.R — Latent Profile Analysis
# ==============================================================================
source("R/00_setup.R")
library(tidyLPA)
library(mclust)

df <- readRDS(file.path(data_proc, "06_pws_segmented.rds"))

# ==============================================================================
# PART 1: VARIABLE SELECTION FOR LPA
# ==============================================================================
cat("=== LPA Variable Selection ===\n\n")

lpa_vars <- c("JS_T0", "OC_T0", "JE_T0", "JP_T0", "JAlt_T0")
cat("LPA indicator variables:", paste(lpa_vars, collapse = ", "), "\n")

lpa_data <- df %>%
  select(respondent_id, all_of(lpa_vars)) %>%
  drop_na()

cat(sprintf("Complete cases for LPA: %d / %d\n", nrow(lpa_data), nrow(df)))

# ==============================================================================
# PART 2: LPA MODEL ESTIMATION
# ==============================================================================
cat("\n=== Estimating LPA Models ===\n")

# Model 1: Equal variances, zero covariances (EEI)
cat("\n--- Model 1 (equal variances, zero covariances) ---\n")
lpa_m1 <- lpa_data %>%
  select(all_of(lpa_vars)) %>%
  estimate_profiles(2:7, variances = "equal", covariances = "zero")

fit_m1 <- get_fit(lpa_m1)
cat("Model 1 fit:\n")
print(fit_m1)

# Model 3: Varying variances, zero covariances (VVI)
# Only try 2-3 profiles as higher counts fail to converge
cat("\n--- Model 3 (varying variances, zero covariances) ---\n")
fit_m3 <- tryCatch({
  lpa_m3 <- lpa_data %>%
    select(all_of(lpa_vars)) %>%
    estimate_profiles(2:3, variances = "varying", covariances = "zero")
  get_fit(lpa_m3)
}, error = function(e) {
  cat("Model 3 failed:", e$message, "\n")
  cat("Proceeding with Model 1 only.\n")
  NULL
})
if (!is.null(fit_m3)) {
  cat("Model 3 fit:\n")
  print(fit_m3)
} else {
  lpa_m3 <- NULL
}

# ==============================================================================
# PART 3: MODEL SELECTION
# ==============================================================================
cat("\n=== Model Selection ===\n")

# Combine fit stats
fit_all <- if (!is.null(fit_m3)) bind_rows(fit_m1, fit_m3) else fit_m1
cat("\nAll fit indices:\n")
print(fit_all %>% select(Model, Classes, LogLik, AIC, BIC, Entropy, n_min, BLRT_p))
write_csv(fit_all, file.path(tables_dir, "07_lpa_fit_indices.csv"))

# Plot BIC
p_bic <- fit_all %>%
  mutate(model_type = paste0("Model ", Model)) %>%
  ggplot(aes(x = Classes, y = BIC, color = model_type, group = model_type)) +
  geom_line(linewidth = 1) +
  geom_point(size = 3) +
  scale_color_viridis_d(name = "Variance\nStructure") +
  labs(title = "LPA Model Comparison: BIC by Number of Profiles",
       x = "Number of Profiles", y = "BIC (lower = better)") +
  scale_x_continuous(breaks = 2:7)

ggsave(file.path(figures_dir, "07_lpa_bic_comparison.png"),
       p_bic, width = 10, height = 6, dpi = 150)

# Entropy plot
p_entropy <- fit_all %>%
  filter(!is.na(Entropy)) %>%
  mutate(model_type = paste0("Model ", Model)) %>%
  ggplot(aes(x = Classes, y = Entropy, color = model_type, group = model_type)) +
  geom_line(linewidth = 1) +
  geom_point(size = 3) +
  geom_hline(yintercept = 0.80, linetype = "dashed", color = "red") +
  scale_color_viridis_d(name = "Variance\nStructure") +
  labs(title = "LPA Entropy by Number of Profiles",
       subtitle = "Red dashed line = 0.80 threshold",
       x = "Number of Profiles", y = "Entropy") +
  scale_x_continuous(breaks = 2:7)

ggsave(file.path(figures_dir, "07_lpa_entropy.png"),
       p_entropy, width = 10, height = 6, dpi = 150)

# ==============================================================================
# PART 4: SELECT BEST MODEL
# ==============================================================================
cat("\n=== Selecting Best Model ===\n")

# Candidates: entropy >= 0.70, smallest class > 5%
best_candidates <- fit_all %>%
  filter(!is.na(Entropy), Entropy >= 0.70) %>%
  filter(n_min >= nrow(lpa_data) * 0.05) %>%
  arrange(BIC)

cat("Top candidates (BIC-sorted, entropy >= 0.70, min class >= 5%):\n")
print(head(best_candidates, 10) %>% select(Model, Classes, BIC, Entropy, n_min, BLRT_p))

# Select best
if (nrow(best_candidates) > 0) {
  best_model_type <- best_candidates$Model[1]
  best_n_profiles <- best_candidates$Classes[1]
  cat(sprintf("\nSelected: Model %d with %d profiles (BIC=%.1f, Entropy=%.3f)\n",
              best_model_type, best_n_profiles,
              best_candidates$BIC[1], best_candidates$Entropy[1]))
} else {
  # Fallback
  best_model_type <- 1
  best_n_profiles <- 3
  cat("\nNo model met all criteria. Defaulting to Model 1, 3 profiles.\n")
}

# Re-estimate selected model
if (best_model_type == 1) {
  lpa_best <- lpa_data %>%
    select(all_of(lpa_vars)) %>%
    single_imputation() %>%
    estimate_profiles(best_n_profiles, variances = "equal", covariances = "zero")
} else {
  lpa_best <- lpa_data %>%
    select(all_of(lpa_vars)) %>%
    single_imputation() %>%
    estimate_profiles(best_n_profiles, variances = "varying", covariances = "zero")
}

lpa_assigned <- get_data(lpa_best)

# ==============================================================================
# PART 5: PROFILE CHARACTERIZATION
# ==============================================================================
cat("\n=== Profile Characterization ===\n")

profile_means <- lpa_assigned %>%
  group_by(Class) %>%
  summarise(
    n = n(),
    pct = round(100 * n() / nrow(lpa_assigned), 1),
    across(all_of(lpa_vars), ~round(mean(.x, na.rm = TRUE), 2)),
    .groups = "drop"
  )

cat("Profile means:\n")
print(profile_means)
write_csv(profile_means, file.path(tables_dir, "07_lpa_profile_means.csv"))

# Profile plot
profile_plot_data <- lpa_assigned %>%
  group_by(Class) %>%
  summarise(across(all_of(lpa_vars), ~mean(.x, na.rm = TRUE)), .groups = "drop") %>%
  pivot_longer(-Class, names_to = "variable", values_to = "mean_score") %>%
  mutate(variable = str_remove(variable, "_T0"), Class = factor(Class))

p_profiles <- profile_plot_data %>%
  ggplot(aes(x = variable, y = mean_score, group = Class, color = Class)) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 3) +
  scale_color_brewer(palette = "Set1") +
  labs(title = sprintf("LPA Profiles (%d-Profile Solution)", best_n_profiles),
       subtitle = "Mean construct scores at T0 per profile",
       x = "Construct", y = "Mean Score (1-5)", color = "Profile") +
  coord_cartesian(ylim = c(1, 5))

ggsave(file.path(figures_dir, "07_lpa_profile_plot.png"),
       p_profiles, width = 10, height = 6, dpi = 150)

# Classification certainty
prob_cols <- names(lpa_assigned)[str_detect(names(lpa_assigned), "^CPROB")]
if (length(prob_cols) > 0) {
  max_probs <- apply(lpa_assigned[, prob_cols], 1, max)
  cat(sprintf("\nClassification certainty:\n  Mean max posterior: %.3f\n  Min:  %.3f\n  %% > 0.70: %.1f%%\n",
              mean(max_probs), min(max_probs), 100 * mean(max_probs > 0.70)))
}

# ==============================================================================
# PART 6: PROFILE VALIDATION
# ==============================================================================
cat("\n=== Profile Validation ===\n")

# Merge back
lpa_merged <- tibble(
  respondent_id = lpa_data$respondent_id,
  lpa_profile = lpa_assigned$Class
)

df <- df %>%
  left_join(lpa_merged, by = "respondent_id")

# ANOVA: TI by profile
df_lpa <- df %>% filter(!is.na(lpa_profile))
ti_anova <- aov(TI_T0 ~ factor(lpa_profile), data = df_lpa)
cat("\nANOVA: TI_T0 by LPA profile:\n")
print(summary(ti_anova))

cat("\nTI by LPA profile:\n")
df_lpa %>%
  group_by(lpa_profile) %>%
  summarise(n = n(), mean_TI = round(mean(TI_T0, na.rm = TRUE), 2),
            sd_TI = round(sd(TI_T0, na.rm = TRUE), 2), .groups = "drop") %>%
  print()

cat("\nPS, PL by LPA profile:\n")
df_lpa %>%
  group_by(lpa_profile) %>%
  summarise(
    mean_PS = round(mean(PS_T0, na.rm = TRUE), 2),
    mean_PL = round(mean(PL_T0, na.rm = TRUE), 2),
    mean_IPC = round(mean(IPC_T0, na.rm = TRUE), 2),
    mean_EPC = round(mean(EPC_T0, na.rm = TRUE), 2),
    .groups = "drop") %>%
  print()

# ==============================================================================
# PART 7: PWS x LPA CROSS-TABULATION
# ==============================================================================
cat("\n=== PWS x LPA Cross-Tabulation ===\n")

cross_tab <- table(PWS = df$pws_segment, LPA = df$lpa_profile)
cat("Cross-tabulation:\n")
print(cross_tab)

chi_test <- chisq.test(cross_tab)
cat(sprintf("\nChi-square: %.2f, df = %d, p = %.4f\n",
            chi_test$statistic, chi_test$parameter, chi_test$p.value))

p_cross <- df %>%
  filter(!is.na(pws_segment) & !is.na(lpa_profile)) %>%
  dplyr::count(pws_segment, lpa_profile) %>%
  ggplot(aes(x = pws_segment, y = n, fill = factor(lpa_profile))) +
  geom_col(position = "fill", alpha = 0.8) +
  scale_fill_brewer(palette = "Set2") +
  labs(title = "LPA Profile Distribution Within PWS Segments",
       x = "PWS Segment", y = "Proportion", fill = "LPA Profile") +
  scale_y_continuous(labels = percent)

ggsave(file.path(figures_dir, "07_pws_lpa_crosstab.png"),
       p_cross, width = 8, height = 6, dpi = 150)

# ==============================================================================
# SAVE
# ==============================================================================
saveRDS(df, file.path(data_proc, "07_lpa_assigned.rds"))
saveRDS(lpa_m1, file.path(data_proc, "07_lpa_model1.rds"))
if (!is.null(lpa_m3)) saveRDS(lpa_m3, file.path(data_proc, "07_lpa_model3.rds"))

cat("\n=== LPA Analysis complete ===\n")
cat(sprintf("Best solution: %d profiles (Model %d)\n", best_n_profiles, best_model_type))
cat("Profile distribution:\n")
print(table(df$lpa_profile, useNA = "ifany"))
