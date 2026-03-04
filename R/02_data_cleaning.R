# ==============================================================================
# 02_data_cleaning.R — Missing Data, Quality Checks, Validation
# ==============================================================================
source("R/00_setup.R")

df <- readRDS(file.path(data_proc, "01_imported_data.rds"))
col_info <- readRDS(file.path(data_proc, "01_column_info.rds"))

# --- Step 1: Missing Data Analysis --------------------------------------------
cat("=== Missing Data Analysis ===\n\n")

# Get only item-level columns (T12, T6, T0)
item_cols <- names(df)[str_detect(names(df), "_(T12|T6|T0)$")]

# Overall missingness
n_total <- nrow(df) * length(item_cols)
n_missing <- sum(is.na(df[, item_cols]))
cat(sprintf("Overall missingness: %d / %d (%.2f%%)\n",
            n_missing, n_total, 100 * n_missing / n_total))

# Missingness by construct
construct_miss <- tibble(col = item_cols) %>%
  mutate(
    construct = str_extract(col, "^[A-Za-z]+"),
    time = str_extract(col, "(T12|T6|T0)$")
  ) %>%
  group_by(construct, time) %>%
  summarise(
    n_items = n(),
    n_missing = sum(sapply(cur_data()$col, function(c) sum(is.na(df[[c]])))),
    pct_missing = round(100 * n_missing / (nrow(df) * n_items), 2),
    .groups = "drop"
  ) %>%
  arrange(construct, time)

cat("\nMissingness by construct and time point:\n")
print(construct_miss, n = 50)

# Missingness visualization
p_miss <- naniar::vis_miss(df[, item_cols[1:min(50, length(item_cols))]],
                           sort_miss = TRUE) +
  labs(title = "Missing Data Pattern (first 50 item columns)")
ggsave(file.path(figures_dir, "02_missing_data_pattern.png"),
       p_miss, width = 12, height = 8, dpi = 150)
cat("\nMissing data plot saved.\n")

# Missingness per respondent
respondent_miss <- df %>%
  select(respondent_id, all_of(item_cols)) %>%
  pivot_longer(-respondent_id, names_to = "item", values_to = "value") %>%
  group_by(respondent_id) %>%
  summarise(
    n_missing = sum(is.na(value)),
    pct_missing = round(100 * n_missing / n(), 2),
    .groups = "drop"
  )

cat("\nRespondent-level missingness summary:\n")
print(summary(respondent_miss$pct_missing))

# Flag respondents with >20% missing
high_miss <- respondent_miss %>% filter(pct_missing > 20)
cat(sprintf("\nRespondents with >20%% missing: %d\n", nrow(high_miss)))

# --- Step 2: Little's MCAR Test -----------------------------------------------
cat("\n=== Little's MCAR Test ===\n")
# Run on a subset if too many columns (MCAR test can be slow)
mcar_cols <- item_cols[str_detect(item_cols, "_T0$")]  # T0 items only
if (n_missing > 0) {
  mcar_result <- tryCatch(
    naniar::mcar_test(df[, mcar_cols]),
    error = function(e) {
      cat("MCAR test error:", e$message, "\n")
      NULL
    }
  )
  if (!is.null(mcar_result)) {
    cat(sprintf("Chi-square = %.2f, df = %d, p = %.4f\n",
                mcar_result$statistic, mcar_result$df, mcar_result$p.value))
    cat(if (mcar_result$p.value > 0.05) "-> Data is MCAR (p > 0.05)\n"
        else "-> Data is NOT MCAR (p <= 0.05). Consider MICE imputation.\n")
  }
} else {
  cat("No missing data — MCAR test not needed.\n")
}

# --- Step 3: Range Validation (1-5 Likert) ------------------------------------
cat("\n=== Range Validation ===\n")

out_of_range <- df %>%
  select(respondent_id, all_of(item_cols)) %>%
  pivot_longer(-respondent_id, names_to = "item", values_to = "value") %>%
  filter(!is.na(value) & (value < 1 | value > 5))

cat(sprintf("Values outside 1-5 range: %d\n", nrow(out_of_range)))
if (nrow(out_of_range) > 0) {
  cat("Out-of-range details:\n")
  print(head(out_of_range, 20))
}

# --- Step 4: Straight-lining Detection ----------------------------------------
cat("\n=== Straight-lining Detection ===\n")

# Check if respondent gave same answer to ALL items at T0
t0_cols <- item_cols[str_detect(item_cols, "_T0$")]

straightline <- df %>%
  select(respondent_id, all_of(t0_cols)) %>%
  pivot_longer(-respondent_id, names_to = "item", values_to = "value") %>%
  group_by(respondent_id) %>%
  summarise(
    sd_responses = sd(value, na.rm = TRUE),
    n_unique = n_distinct(value, na.rm = TRUE),
    .groups = "drop"
  )

# Flag: SD = 0 or only 1 unique value across ALL items
straightliners <- straightline %>% filter(sd_responses == 0 | n_unique == 1)
cat(sprintf("Complete straight-liners (all T0 items same): %d\n", nrow(straightliners)))

# Check per-construct straight-lining (more common)
construct_straightline <- list()
for (ct in c("JS", "OC", "JE", "TI", "JP", "JAlt")) {
  ct_cols <- t0_cols[str_detect(t0_cols, paste0("^", ct, "_"))]
  if (length(ct_cols) > 2) {
    sl <- df %>%
      select(respondent_id, all_of(ct_cols)) %>%
      pivot_longer(-respondent_id) %>%
      group_by(respondent_id) %>%
      summarise(sd_val = sd(value, na.rm = TRUE), .groups = "drop") %>%
      filter(sd_val == 0)
    construct_straightline[[ct]] <- nrow(sl)
  }
}
cat("\nPer-construct straight-liners at T0:\n")
print(tibble(construct = names(construct_straightline),
             n_straightline = unlist(construct_straightline)))

# --- Step 5: Decision on data exclusions and imputation -----------------------
cat("\n=== Data Cleaning Decisions ===\n")

# Remove respondents with >50% missing
exclude_ids <- respondent_miss %>% filter(pct_missing > 50) %>% pull(respondent_id)
cat(sprintf("Excluding %d respondents with >50%% missing data\n", length(exclude_ids)))

df_clean <- df %>% filter(!respondent_id %in% exclude_ids)
cat(sprintf("Clean dataset: %d respondents\n", nrow(df_clean)))

# If remaining missing < 5%, use listwise deletion for analyses
remaining_miss <- sum(is.na(df_clean[, item_cols])) / (nrow(df_clean) * length(item_cols))
cat(sprintf("Remaining missingness: %.2f%%\n", 100 * remaining_miss))

if (remaining_miss > 0.05) {
  cat("-> Missingness > 5%: MICE imputation recommended\n")
  cat("   (Implement in separate script if needed)\n")
} else {
  cat("-> Missingness <= 5%: Listwise deletion acceptable\n")
}

# --- Step 6: Descriptive stats on cleaned data --------------------------------
cat("\n=== Quick Descriptive Check (T0 items) ===\n")
desc_t0 <- psych::describe(df_clean[, t0_cols])
cat("Summary of T0 item descriptives:\n")
cat(sprintf("  Mean range: %.2f - %.2f\n", min(desc_t0$mean), max(desc_t0$mean)))
cat(sprintf("  SD range: %.2f - %.2f\n", min(desc_t0$sd), max(desc_t0$sd)))
cat(sprintf("  Skewness range: %.2f - %.2f\n", min(desc_t0$skew), max(desc_t0$skew)))

# --- Step 7: Save cleaned data ------------------------------------------------
saveRDS(df_clean, file.path(data_proc, "02_cleaned_data.rds"))
write_csv(construct_miss, file.path(tables_dir, "02_missingness_by_construct.csv"))

cat("\n=== Data cleaning complete ===\n")
cat("Saved to:", file.path(data_proc, "02_cleaned_data.rds"), "\n")
