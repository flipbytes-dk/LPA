# ==============================================================================
# 11_risk_scoring.R — Composite Flight Risk Score & Stratification
# ==============================================================================
source("R/00_setup.R")
library(broom)

df <- readRDS(file.path(data_proc, "08_hybrid_clusters.rds"))

# ==============================================================================
# PART 1: CREATE BINARY HIGH-TI OUTCOME
# ==============================================================================
cat("=== Flight Risk Scoring ===\n\n")

# Define "high turnover intention" as top quartile of TI_T0
ti_threshold <- quantile(df$TI_T0, 0.75, na.rm = TRUE)
cat(sprintf("TI_T0 75th percentile threshold: %.2f\n", ti_threshold))

df <- df %>%
  mutate(
    high_TI = as.integer(TI_T0 >= ti_threshold)
  )

cat(sprintf("High TI (>= %.2f): %d (%.1f%%)\n",
            ti_threshold, sum(df$high_TI, na.rm = TRUE),
            100 * mean(df$high_TI, na.rm = TRUE)))

# ==============================================================================
# PART 2: LOGISTIC REGRESSION FOR RISK SCORING
# ==============================================================================
cat("\n=== Logistic Regression Model ===\n")

# Prepare data
df_risk <- df %>%
  filter(!is.na(pws_segment) & !is.na(lpa_profile) & !is.na(high_TI)) %>%
  mutate(
    pws_segment = factor(pws_segment, levels = c("ES", "RS", "EL", "RL")),
    lpa_profile = factor(lpa_profile)
  ) %>%
  drop_na(JS_T0, OC_T0, JE_T0, JAlt_T0, JP_T0,
          JS_Trend, OC_Trend, JE_Trend)

cat(sprintf("Risk model sample: n = %d\n", nrow(df_risk)))

# Full logistic regression
risk_model <- glm(
  high_TI ~ JS_T0 + OC_T0 + JE_T0 + JAlt_T0 + JP_T0 +
    pws_segment + lpa_profile +
    JS_Trend + OC_Trend + JE_Trend,
  family = binomial(link = "logit"),
  data = df_risk
)

cat("\nLogistic Regression Summary:\n")
print(summary(risk_model))

# Odds ratios
or_table <- tidy(risk_model, exponentiate = TRUE, conf.int = TRUE) %>%
  mutate(across(c(estimate, conf.low, conf.high, statistic, p.value), ~round(.x, 3)))

cat("\nOdds Ratios:\n")
print(or_table)
write_csv(or_table, file.path(tables_dir, "11_odds_ratios.csv"))

# ==============================================================================
# PART 3: PREDICT FLIGHT RISK SCORES
# ==============================================================================
cat("\n=== Generating Risk Scores ===\n")

# Predicted probabilities -> 0-100 scale
df_risk <- df_risk %>%
  mutate(
    risk_prob = predict(risk_model, type = "response"),
    flight_risk_score = round(risk_prob * 100, 1)
  )

cat("Flight Risk Score distribution:\n")
print(summary(df_risk$flight_risk_score))

# ==============================================================================
# PART 4: RISK STRATIFICATION
# ==============================================================================
cat("\n=== Risk Stratification ===\n")

df_risk <- df_risk %>%
  mutate(
    risk_tier = case_when(
      flight_risk_score < 30  ~ "Low",
      flight_risk_score < 60  ~ "Moderate",
      flight_risk_score < 80  ~ "High",
      flight_risk_score >= 80 ~ "Critical",
      TRUE ~ NA_character_
    ),
    risk_tier = factor(risk_tier, levels = c("Low", "Moderate", "High", "Critical"))
  )

# Risk tier distribution
risk_dist <- df_risk %>%
  count(risk_tier) %>%
  mutate(pct = round(100 * n / sum(n), 1))

cat("Risk tier distribution:\n")
print(risk_dist)

# Cross-tabulation with PWS
cat("\nRisk tier by PWS segment:\n")
print(table(df_risk$risk_tier, df_risk$pws_segment))

cat("\nRisk tier by LPA profile:\n")
print(table(df_risk$risk_tier, df_risk$lpa_profile))

# ==============================================================================
# PART 5: MODEL PERFORMANCE
# ==============================================================================
cat("\n=== Model Performance ===\n")

# Classification accuracy at 0.5 threshold
df_risk <- df_risk %>%
  mutate(predicted_class = as.integer(risk_prob >= 0.5))

confusion <- table(Predicted = df_risk$predicted_class, Actual = df_risk$high_TI)
cat("Confusion matrix (threshold = 0.50):\n")
print(confusion)

accuracy <- sum(diag(confusion)) / sum(confusion)
precision <- confusion[2, 2] / sum(confusion[2, ])
recall <- confusion[2, 2] / sum(confusion[, 2])
f1 <- 2 * precision * recall / (precision + recall)

cat(sprintf("\nAccuracy:  %.3f\n", accuracy))
cat(sprintf("Precision: %.3f\n", precision))
cat(sprintf("Recall:    %.3f\n", recall))
cat(sprintf("F1 Score:  %.3f\n", f1))

# AUC-ROC
if (requireNamespace("pROC", quietly = TRUE)) {
  library(pROC)
  roc_obj <- roc(df_risk$high_TI, df_risk$risk_prob)
  cat(sprintf("AUC-ROC:   %.3f\n", auc(roc_obj)))

  # ROC curve plot
  p_roc <- ggroc(roc_obj) +
    geom_abline(slope = 1, intercept = 1, linetype = "dashed", color = "grey50") +
    labs(title = sprintf("ROC Curve (AUC = %.3f)", auc(roc_obj)),
         x = "Specificity", y = "Sensitivity") +
    annotate("text", x = 0.3, y = 0.3,
             label = sprintf("AUC = %.3f", auc(roc_obj)), size = 5, fontface = "bold")

  ggsave(file.path(figures_dir, "11_roc_curve.png"),
         p_roc, width = 7, height = 6, dpi = 150)
} else {
  cat("Install pROC package for AUC computation: install.packages('pROC')\n")
}

# ==============================================================================
# PART 6: VISUALIZATIONS
# ==============================================================================

# Risk score distribution
p_risk_dist <- df_risk %>%
  ggplot(aes(x = flight_risk_score, fill = risk_tier)) +
  geom_histogram(bins = 30, alpha = 0.8, color = "white") +
  scale_fill_manual(values = c(
    "Low" = "#2166AC", "Moderate" = "#FDAE61",
    "High" = "#F46D43", "Critical" = "#D73027"
  )) +
  geom_vline(xintercept = c(30, 60, 80), linetype = "dashed", color = "grey30") +
  labs(title = "Flight Risk Score Distribution",
       x = "Flight Risk Score (0-100)", y = "Count", fill = "Risk Tier")

ggsave(file.path(figures_dir, "11_risk_score_distribution.png"),
       p_risk_dist, width = 10, height = 6, dpi = 150)

# Risk by PWS segment
p_risk_pws <- df_risk %>%
  ggplot(aes(x = pws_segment, y = flight_risk_score, fill = pws_segment)) +
  geom_boxplot(alpha = 0.7) +
  scale_fill_manual(values = c(
    "ES" = "#2166AC", "RS" = "#FDAE61", "EL" = "#D73027", "RL" = "#7570B3"
  )) +
  labs(title = "Flight Risk Score by PWS Segment",
       x = "PWS Segment", y = "Flight Risk Score (0-100)") +
  theme(legend.position = "none")

ggsave(file.path(figures_dir, "11_risk_by_pws.png"),
       p_risk_pws, width = 7, height = 6, dpi = 150)

# Risk by LPA profile
p_risk_lpa <- df_risk %>%
  ggplot(aes(x = factor(lpa_profile), y = flight_risk_score,
             fill = factor(lpa_profile))) +
  geom_boxplot(alpha = 0.7) +
  scale_fill_brewer(palette = "Set2") +
  labs(title = "Flight Risk Score by LPA Profile",
       x = "LPA Profile", y = "Flight Risk Score (0-100)") +
  theme(legend.position = "none")

ggsave(file.path(figures_dir, "11_risk_by_lpa.png"),
       p_risk_lpa, width = 7, height = 6, dpi = 150)

# ==============================================================================
# PART 7: INDIVIDUAL RISK REPORTS
# ==============================================================================
cat("\n=== Top 20 Highest Risk Respondents ===\n")

top_risk <- df_risk %>%
  arrange(desc(flight_risk_score)) %>%
  select(respondent_id, pws_segment, lpa_profile, risk_tier, flight_risk_score,
         JS_T0, OC_T0, JE_T0, JAlt_T0, JP_T0, TI_T0) %>%
  head(20)

print(top_risk)
write_csv(top_risk, file.path(tables_dir, "11_top_risk_respondents.csv"))

# ==============================================================================
# SAVE
# ==============================================================================

# Merge risk scores back to full df
df <- df %>%
  left_join(
    df_risk %>% select(respondent_id, flight_risk_score, risk_tier, risk_prob),
    by = "respondent_id"
  )

saveRDS(df, file.path(data_proc, "11_risk_scored.rds"))
saveRDS(risk_model, file.path(data_proc, "11_risk_model.rds"))

cat("\n=== Risk scoring complete ===\n")
