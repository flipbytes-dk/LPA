# ==============================================================================
# 04_compute_scores.R — Construct-Level Scores & Analysis-Ready Dataset
# ==============================================================================
source("R/00_setup.R")

df <- readRDS(file.path(data_proc, "02_cleaned_data.rds"))

# --- Helper to get item columns -----------------------------------------------
get_items <- function(data, construct, time) {
  pattern <- paste0("^", construct, "_+[0-9]+_", time, "$")
  names(data)[str_detect(names(data), pattern)]
}

# --- Construct definitions ----------------------------------------------------
constructs <- tribble(
  ~construct, ~type,
  "JS",       "IV",
  "OC",       "IV",
  "JE",       "IV",
  "JP",       "IV",
  "JAlt",     "IV",
  "TI",       "DV",
  "PS",       "PWS",
  "PL",       "PWS",
  "IPC",      "Control",
  "EPC",      "Control"
)

# --- Step 1: Compute scale means per construct per time point -----------------
cat("=== Computing Construct Scores ===\n\n")

score_df <- df %>% select(respondent_id)

for (ct in constructs$construct) {
  for (tp in c("T12", "T6", "T0")) {
    items <- get_items(df, ct, tp)
    if (length(items) == 0) {
      cat(sprintf("  WARNING: No items found for %s at %s\n", ct, tp))
      next
    }
    col_name <- paste0(ct, "_", tp)
    score_df[[col_name]] <- rowMeans(df[, items], na.rm = TRUE)
    cat(sprintf("  %s: %d items -> %s\n", ct, length(items), col_name))
  }

  # Compute overall average (mean of T12, T6, T0 construct means)
  tp_cols <- paste0(ct, "_", c("T12", "T6", "T0"))
  tp_cols <- tp_cols[tp_cols %in% names(score_df)]
  score_df[[paste0(ct, "_Avg")]] <- rowMeans(score_df[, tp_cols], na.rm = TRUE)

  # Compute trend (T0 - T12)
  t0_col <- paste0(ct, "_T0")
  t12_col <- paste0(ct, "_T12")
  if (all(c(t0_col, t12_col) %in% names(score_df))) {
    score_df[[paste0(ct, "_Trend")]] <- score_df[[t0_col]] - score_df[[t12_col]]
  }
}

# --- Step 2: Verify against Excel computed columns ----------------------------
cat("\n=== Verification Against Excel Formulas ===\n")
# Read Excel Avg columns if they exist and are numeric
# (Excel formulas won't be evaluated by openxlsx without calc, so we just verify our own)
cat("  (Self-computed scores used; Excel formula columns skipped)\n")

# --- Step 3: Quick summary of computed scores ---------------------------------
cat("\n=== Construct Score Summary at T0 ===\n")

t0_score_cols <- paste0(constructs$construct, "_T0")
t0_score_cols <- t0_score_cols[t0_score_cols %in% names(score_df)]

score_summary <- score_df %>%
  select(all_of(t0_score_cols)) %>%
  pivot_longer(everything(), names_to = "construct", values_to = "score") %>%
  group_by(construct) %>%
  summarise(
    n     = sum(!is.na(score)),
    mean  = round(mean(score, na.rm = TRUE), 2),
    sd    = round(sd(score, na.rm = TRUE), 2),
    min   = round(min(score, na.rm = TRUE), 2),
    max   = round(max(score, na.rm = TRUE), 2),
    .groups = "drop"
  ) %>%
  arrange(construct)

print(score_summary)
write_csv(score_summary, file.path(tables_dir, "04_construct_scores_T0.csv"))

# Trend summary
trend_cols <- paste0(constructs$construct, "_Trend")
trend_cols <- trend_cols[trend_cols %in% names(score_df)]

trend_summary <- score_df %>%
  select(all_of(trend_cols)) %>%
  pivot_longer(everything(), names_to = "construct", values_to = "trend") %>%
  group_by(construct) %>%
  summarise(
    mean_trend = round(mean(trend, na.rm = TRUE), 3),
    sd_trend   = round(sd(trend, na.rm = TRUE), 3),
    .groups = "drop"
  )

cat("\nTrend scores (T0 - T12):\n")
print(trend_summary)

# --- Step 4: Distribution plot ------------------------------------------------
p_dist <- score_df %>%
  select(all_of(t0_score_cols)) %>%
  pivot_longer(everything(), names_to = "construct", values_to = "score") %>%
  mutate(construct = str_remove(construct, "_T0")) %>%
  ggplot(aes(x = score, fill = construct)) +
  geom_histogram(bins = 20, alpha = 0.7, color = "white") +
  facet_wrap(~construct, scales = "free_y", ncol = 3) +
  scale_fill_viridis_d() +
  labs(title = "Distribution of Construct Scores at T0",
       x = "Mean Score (1-5)", y = "Count") +
  theme(legend.position = "none")

ggsave(file.path(figures_dir, "04_score_distributions_T0.png"),
       p_dist, width = 10, height = 8, dpi = 150)

# --- Step 5: Merge construct type info and save --------------------------------
# Add construct type labels
score_df <- score_df %>%
  mutate(
    # Will be populated in PWS segmentation step
    pws_segment = NA_character_
  )

saveRDS(score_df, file.path(data_proc, "04_construct_scores.rds"))

cat("\n=== Construct score computation complete ===\n")
cat("Variables in score dataset:", ncol(score_df), "\n")
cat("Saved to:", file.path(data_proc, "04_construct_scores.rds"), "\n")
