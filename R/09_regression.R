# ==============================================================================
# 09_regression.R — Hierarchical Regression, Moderation, Within-Profile Models
# ==============================================================================
source("R/00_setup.R")
library(car)
library(broom)

df <- readRDS(file.path(data_proc, "08_hybrid_clusters.rds"))

# ==============================================================================
# PART 1: HIERARCHICAL MULTIPLE REGRESSION — Predicting TI_T0
# ==============================================================================
cat("=== Hierarchical Multiple Regression ===\n\n")

# Prepare data (complete cases on all needed variables)
reg_vars <- c("TI_T0", "JS_T0", "OC_T0", "JE_T0", "JP_T0", "JAlt_T0",
              "pws_segment", "lpa_profile",
              "JS_Trend", "OC_Trend", "JE_Trend", "JP_Trend", "JAlt_Trend")

df_reg <- df %>%
  filter(!is.na(pws_segment) & !is.na(lpa_profile)) %>%
  select(respondent_id, all_of(reg_vars)) %>%
  drop_na() %>%
  mutate(
    pws_segment = factor(pws_segment, levels = c("ES", "RS", "EL", "RL")),
    lpa_profile = factor(lpa_profile)
  )

cat(sprintf("Regression sample: n = %d\n\n", nrow(df_reg)))

# Block 1: Affective forces (JS, OC)
model1 <- lm(TI_T0 ~ JS_T0 + OC_T0, data = df_reg)

# Block 2: Add contextual forces (JE)
model2 <- lm(TI_T0 ~ JS_T0 + OC_T0 + JE_T0, data = df_reg)

# Block 3: Add calculative forces (JAlt, JP)
model3 <- lm(TI_T0 ~ JS_T0 + OC_T0 + JE_T0 + JAlt_T0 + JP_T0, data = df_reg)

# Block 4: Add PWS segment
model4 <- lm(TI_T0 ~ JS_T0 + OC_T0 + JE_T0 + JAlt_T0 + JP_T0 + pws_segment,
             data = df_reg)

# Block 5: Add LPA profile
model5 <- lm(TI_T0 ~ JS_T0 + OC_T0 + JE_T0 + JAlt_T0 + JP_T0 + pws_segment +
               lpa_profile, data = df_reg)

# Block 6: Add trend scores
model6 <- lm(TI_T0 ~ JS_T0 + OC_T0 + JE_T0 + JAlt_T0 + JP_T0 + pws_segment +
               lpa_profile + JS_Trend + OC_Trend + JE_Trend + JP_Trend + JAlt_Trend,
             data = df_reg)

# R-squared comparison
models <- list(
  "Block 1: Affective (JS, OC)" = model1,
  "Block 2: + Contextual (JE)" = model2,
  "Block 3: + Calculative (JAlt, JP)" = model3,
  "Block 4: + PWS Segment" = model4,
  "Block 5: + LPA Profile" = model5,
  "Block 6: + Trend Scores" = model6
)

model_comparison <- tibble(
  block = names(models),
  r_squared = sapply(models, function(m) round(summary(m)$r.squared, 4)),
  adj_r_squared = sapply(models, function(m) round(summary(m)$adj.r.squared, 4)),
  df_resid = sapply(models, function(m) m$df.residual),
  AIC = sapply(models, function(m) round(AIC(m), 1)),
  BIC = sapply(models, function(m) round(BIC(m), 1))
) %>%
  mutate(
    r_sq_change = r_squared - lag(r_squared, default = 0)
  )

cat("Hierarchical regression — R-squared change by block:\n")
print(model_comparison)
write_csv(model_comparison, file.path(tables_dir, "09_hierarchical_regression.csv"))

# F-test for each block addition
cat("\nF-tests for block additions:\n")
cat("Block 2 vs 1: "); print(anova(model1, model2))
cat("Block 3 vs 2: "); print(anova(model2, model3))
cat("Block 4 vs 3: "); print(anova(model3, model4))
cat("Block 5 vs 4: "); print(anova(model4, model5))
cat("Block 6 vs 5: "); print(anova(model5, model6))

# ==============================================================================
# PART 2: FINAL MODEL DIAGNOSTICS
# ==============================================================================
cat("\n=== Final Model (Block 6) Diagnostics ===\n")

# Coefficients
cat("\nFull model summary:\n")
print(summary(model6))

# Standardized betas
cat("\nStandardized coefficients:\n")
# Standardize numeric predictors
df_std <- df_reg %>%
  mutate(across(c(JS_T0, OC_T0, JE_T0, JAlt_T0, JP_T0,
                  JS_Trend, OC_Trend, JE_Trend, JP_Trend, JAlt_Trend),
                ~scale(.x)[, 1]))

model6_std <- lm(TI_T0 ~ JS_T0 + OC_T0 + JE_T0 + JAlt_T0 + JP_T0 + pws_segment +
                   lpa_profile + JS_Trend + OC_Trend + JE_Trend + JP_Trend + JAlt_Trend,
                 data = df_std)

std_coefs <- tidy(model6_std) %>%
  filter(term != "(Intercept)") %>%
  arrange(desc(abs(estimate))) %>%
  mutate(across(c(estimate, std.error, statistic, p.value), ~round(.x, 4)))

cat("\nStandardized betas (sorted by magnitude):\n")
print(std_coefs)
write_csv(std_coefs, file.path(tables_dir, "09_standardized_betas.csv"))

# VIF check
cat("\nVariance Inflation Factors:\n")
vif_vals <- tryCatch(car::vif(model3), error = function(e) NULL)
if (!is.null(vif_vals)) {
  print(vif_vals)
  high_vif <- vif_vals[vif_vals > 5]
  if (length(high_vif) > 0) {
    cat("WARNING: High VIF (>5):\n")
    print(high_vif)
  }
}

# Residual plots
p_resid <- tibble(
  fitted = fitted(model6),
  residuals = residuals(model6)
) %>%
  ggplot(aes(x = fitted, y = residuals)) +
  geom_point(alpha = 0.3) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "red") +
  geom_smooth(method = "loess", se = FALSE, color = "blue") +
  labs(title = "Residuals vs Fitted — Full Model",
       x = "Fitted Values", y = "Residuals")

ggsave(file.path(figures_dir, "09_residual_plot.png"),
       p_resid, width = 8, height = 6, dpi = 150)

# ==============================================================================
# PART 3: MODERATION — PWS Segment x IVs interaction
# ==============================================================================
cat("\n=== Moderation Analysis ===\n")

# Does JS -> TI relationship differ by PWS segment?
mod_js <- lm(TI_T0 ~ JS_T0 * pws_segment + OC_T0 + JE_T0 + JAlt_T0 + JP_T0,
             data = df_reg)

cat("JS x PWS interaction:\n")
print(summary(mod_js)$coefficients[str_detect(rownames(summary(mod_js)$coefficients), ":"), ])

# Test all key IV interactions
ivs_to_test <- c("JS_T0", "OC_T0", "JE_T0", "JAlt_T0", "JP_T0")
moderation_results <- tibble()

for (iv in ivs_to_test) {
  # Model with interaction
  formula_int <- as.formula(
    paste("TI_T0 ~", iv, "* pws_segment +",
          paste(setdiff(ivs_to_test, iv), collapse = " + "))
  )
  # Model without interaction
  formula_main <- as.formula(
    paste("TI_T0 ~", iv, "+ pws_segment +",
          paste(setdiff(ivs_to_test, iv), collapse = " + "))
  )

  mod_int <- lm(formula_int, data = df_reg)
  mod_main <- lm(formula_main, data = df_reg)

  f_test <- anova(mod_main, mod_int)

  moderation_results <- bind_rows(moderation_results, tibble(
    IV = iv,
    F_interaction = round(f_test$F[2], 2),
    p_interaction = round(f_test$`Pr(>F)`[2], 4),
    R2_change = round(summary(mod_int)$r.squared - summary(mod_main)$r.squared, 4),
    sig = case_when(
      f_test$`Pr(>F)`[2] < 0.001 ~ "***",
      f_test$`Pr(>F)`[2] < 0.01 ~ "**",
      f_test$`Pr(>F)`[2] < 0.05 ~ "*",
      TRUE ~ "ns"
    )
  ))
}

cat("\nModeration effects (IV x PWS -> TI):\n")
print(moderation_results)
write_csv(moderation_results, file.path(tables_dir, "09_moderation_results.csv"))

# Interaction plot for significant moderations
sig_mods <- moderation_results %>% filter(p_interaction < 0.05)
if (nrow(sig_mods) > 0) {
  for (iv in sig_mods$IV) {
    p_interact <- df_reg %>%
      ggplot(aes(x = .data[[iv]], y = TI_T0, color = pws_segment)) +
      geom_smooth(method = "lm", se = TRUE, alpha = 0.1) +
      scale_color_manual(values = c(
        "ES" = "#2166AC", "RS" = "#FDAE61", "EL" = "#D73027", "RL" = "#7570B3"
      )) +
      labs(title = paste(iv, "x PWS Segment -> TI (Interaction)"),
           x = str_remove(iv, "_T0"), y = "Turnover Intention",
           color = "PWS Segment")

    ggsave(file.path(figures_dir, paste0("09_interaction_", iv, ".png")),
           p_interact, width = 8, height = 6, dpi = 150)
  }
}

# ==============================================================================
# PART 4: WITHIN-PROFILE REGRESSION
# ==============================================================================
cat("\n=== Within-Profile Regression ===\n")

# Separate regression within each LPA profile
profile_regs <- tibble()

for (p in sort(unique(df_reg$lpa_profile))) {
  df_p <- df_reg %>% filter(lpa_profile == p)
  if (nrow(df_p) < 30) {
    cat(sprintf("  Profile %s: n=%d (too small, skipping)\n", p, nrow(df_p)))
    next
  }

  mod_p <- lm(TI_T0 ~ JS_T0 + OC_T0 + JE_T0 + JAlt_T0 + JP_T0, data = df_p)
  s <- summary(mod_p)

  coefs <- tidy(mod_p) %>%
    filter(term != "(Intercept)") %>%
    mutate(
      profile = p,
      n = nrow(df_p),
      model_r2 = round(s$r.squared, 3),
      .before = 1
    ) %>%
    mutate(across(c(estimate, std.error, statistic, p.value), ~round(.x, 4)))

  profile_regs <- bind_rows(profile_regs, coefs)
}

cat("Within-profile regression coefficients:\n")
profile_regs %>%
  select(profile, n, model_r2, term, estimate, p.value) %>%
  print(n = 50)

write_csv(profile_regs, file.path(tables_dir, "09_within_profile_regression.csv"))

# Coefficient comparison plot
p_coef_compare <- profile_regs %>%
  mutate(term = str_remove(term, "_T0")) %>%
  ggplot(aes(x = term, y = estimate, fill = factor(profile))) +
  geom_col(position = position_dodge(width = 0.8), alpha = 0.8) +
  geom_hline(yintercept = 0, linetype = "dashed") +
  scale_fill_brewer(palette = "Set2") +
  labs(title = "Regression Coefficients by LPA Profile",
       subtitle = "Predicting Turnover Intention from IVs within each profile",
       x = "Predictor", y = "Unstandardized Beta", fill = "LPA Profile") +
  coord_flip()

ggsave(file.path(figures_dir, "09_within_profile_coefs.png"),
       p_coef_compare, width = 10, height = 6, dpi = 150)

# Variable importance plot (based on standardized betas from full model)
p_importance <- std_coefs %>%
  filter(!str_detect(term, "pws_segment|lpa_profile")) %>%
  mutate(
    direction = ifelse(estimate > 0, "Positive", "Negative"),
    term = str_remove(term, "_T0|_Trend") %>% str_replace("Trend", " (Trend)")
  ) %>%
  ggplot(aes(x = reorder(term, abs(estimate)), y = abs(estimate), fill = direction)) +
  geom_col(alpha = 0.8) +
  coord_flip() +
  scale_fill_manual(values = c("Positive" = "#D73027", "Negative" = "#2166AC")) +
  labs(title = "Variable Importance (Standardized Betas)",
       subtitle = "Predicting Turnover Intention — Full Model",
       x = "", y = "|Standardized Beta|", fill = "Direction")

ggsave(file.path(figures_dir, "09_variable_importance.png"),
       p_importance, width = 8, height = 6, dpi = 150)

# ==============================================================================
# SAVE
# ==============================================================================
saveRDS(model6, file.path(data_proc, "09_full_regression_model.rds"))

cat("\n=== Regression analysis complete ===\n")
cat(sprintf("Full model R-squared: %.4f (adj: %.4f)\n",
            summary(model6)$r.squared, summary(model6)$adj.r.squared))
