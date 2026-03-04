# ==============================================================================
# 03_psychometrics.R — Cronbach's Alpha, CFA, Construct Validity
# ==============================================================================
source("R/00_setup.R")
library(lavaan)

df <- readRDS(file.path(data_proc, "02_cleaned_data.rds"))

# --- Helper: Get item columns for a construct at a time point -----------------
get_construct_items <- function(data, construct, time = "T0") {
  pattern <- paste0("^", construct, "_[0-9]+_", time, "$")
  # Handle IPC double underscore
  if (construct == "IPC") pattern <- paste0("^IPC__?[0-9]+_", time, "$")
  cols <- names(data)[str_detect(names(data), pattern)]
  cols
}

# ==============================================================================
# PART 1: CRONBACH'S ALPHA
# ==============================================================================
cat("=== Cronbach's Alpha Analysis ===\n\n")

constructs <- c("JS", "OC", "JE", "TI", "JP", "JAlt", "PS", "PL", "IPC", "EPC")
time_points <- c("T12", "T6", "T0")

alpha_results <- tibble()

for (ct in constructs) {
  for (tp in time_points) {
    items <- get_construct_items(df, ct, tp)
    if (length(items) < 2) {
      cat(sprintf("  Skipping %s at %s: only %d items\n", ct, tp, length(items)))
      next
    }
    item_data <- df[, items] %>% na.omit()
    if (nrow(item_data) < 10) next

    a <- tryCatch(
      psych::alpha(item_data, check.keys = TRUE),
      error = function(e) NULL
    )
    if (!is.null(a)) {
      alpha_results <- bind_rows(alpha_results, tibble(
        construct  = ct,
        time_point = tp,
        n_items    = length(items),
        n_obs      = nrow(item_data),
        raw_alpha  = round(a$total$raw_alpha, 3),
        std_alpha  = round(a$total$std.alpha, 3)
      ))
    }
  }
}

cat("Cronbach's Alpha Summary:\n")
print(alpha_results, n = 40)

# Wide format for easy comparison
alpha_wide <- alpha_results %>%
  select(construct, time_point, raw_alpha) %>%
  pivot_wider(names_from = time_point, values_from = raw_alpha,
              names_prefix = "alpha_")

cat("\nAlpha comparison across time points:\n")
print(alpha_wide)

write_csv(alpha_results, file.path(tables_dir, "03_cronbach_alpha.csv"))

# Flag low reliability
low_alpha <- alpha_results %>% filter(raw_alpha < 0.70)
if (nrow(low_alpha) > 0) {
  cat("\nWARNING: Low reliability (alpha < 0.70):\n")
  print(low_alpha)
}

# ==============================================================================
# PART 2: CONFIRMATORY FACTOR ANALYSIS (CFA) at T0
# ==============================================================================
cat("\n=== Confirmatory Factor Analysis (T0) ===\n\n")

# Build CFA model syntax for each construct
build_cfa_syntax <- function(construct, data) {
  items <- get_construct_items(data, construct, "T0")
  if (length(items) < 3) return(NULL)
  paste0(construct, " =~ ", paste(items, collapse = " + "))
}

# Individual construct CFAs
cfa_results <- tibble()

for (ct in constructs) {
  items <- get_construct_items(df, ct, "T0")
  if (length(items) < 3) {
    cat(sprintf("  Skipping CFA for %s: only %d items\n", ct, length(items)))
    next
  }

  model_syntax <- paste0(ct, " =~ ", paste(items, collapse = " + "))

  fit <- tryCatch(
    cfa(model_syntax, data = df, missing = "fiml", estimator = "MLR"),
    error = function(e) {
      cat(sprintf("  CFA failed for %s: %s\n", ct, e$message))
      NULL
    }
  )

  if (!is.null(fit)) {
    fm <- fitMeasures(fit, c("chisq", "df", "pvalue", "cfi", "tli",
                             "rmsea", "rmsea.ci.lower", "rmsea.ci.upper", "srmr"))
    cfa_results <- bind_rows(cfa_results, tibble(
      construct = ct,
      chisq     = round(fm["chisq"], 2),
      df        = fm["df"],
      p_value   = round(fm["pvalue"], 4),
      CFI       = round(fm["cfi"], 3),
      TLI       = round(fm["tli"], 3),
      RMSEA     = round(fm["rmsea"], 3),
      RMSEA_lo  = round(fm["rmsea.ci.lower"], 3),
      RMSEA_hi  = round(fm["rmsea.ci.upper"], 3),
      SRMR      = round(fm["srmr"], 3)
    ))

    # Extract factor loadings
    loadings <- parameterEstimates(fit) %>%
      filter(op == "=~") %>%
      select(lhs, rhs, est, se, pvalue) %>%
      mutate(across(c(est, se, pvalue), ~round(., 3)))

    cat(sprintf("\n--- %s CFA Loadings ---\n", ct))
    print(loadings)

    # Flag low loadings
    low_load <- loadings %>% filter(est < 0.40)
    if (nrow(low_load) > 0) {
      cat("  WARNING: Low factor loadings (<0.40):\n")
      print(low_load)
    }
  }
}

cat("\n=== CFA Fit Indices Summary ===\n")
print(cfa_results)
write_csv(cfa_results, file.path(tables_dir, "03_cfa_fit_indices.csv"))

# Fit quality assessment
cfa_results <- cfa_results %>%
  mutate(
    fit_quality = case_when(
      CFI >= 0.95 & RMSEA <= 0.06 ~ "Excellent",
      CFI >= 0.90 & RMSEA <= 0.08 ~ "Acceptable",
      TRUE ~ "Poor - Review"
    )
  )

cat("\nFit quality:\n")
print(cfa_results %>% select(construct, CFI, TLI, RMSEA, SRMR, fit_quality))

# ==============================================================================
# PART 3: FULL MEASUREMENT MODEL (all IVs)
# ==============================================================================
cat("\n=== Full Measurement Model ===\n")

# Build combined CFA with all constructs
model_parts <- list()
for (ct in constructs) {
  items <- get_construct_items(df, ct, "T0")
  if (length(items) >= 3) {
    model_parts[[ct]] <- paste0(ct, " =~ ", paste(items, collapse = " + "))
  }
}

full_model <- paste(unlist(model_parts), collapse = "\n")
cat("Model specification:\n", full_model, "\n\n")

full_fit <- tryCatch(
  cfa(full_model, data = df, missing = "fiml", estimator = "MLR"),
  error = function(e) {
    cat("Full CFA failed:", e$message, "\n")
    cat("Trying with ordered estimator...\n")
    tryCatch(
      cfa(full_model, data = df, missing = "fiml"),
      error = function(e2) {
        cat("Also failed:", e2$message, "\n")
        NULL
      }
    )
  }
)

if (!is.null(full_fit)) {
  full_fm <- fitMeasures(full_fit, c("chisq", "df", "cfi", "tli", "rmsea", "srmr"))
  cat("Full measurement model fit:\n")
  print(round(full_fm, 3))
}

# ==============================================================================
# PART 4: CONSTRUCT VALIDITY (AVE, Discriminant)
# ==============================================================================
cat("\n=== Construct Validity ===\n")

if (!is.null(full_fit)) {
  # Extract standardized loadings
  std_loadings <- standardizedSolution(full_fit) %>%
    filter(op == "=~") %>%
    select(construct = lhs, item = rhs, std_loading = est.std)

  # Compute AVE per construct
  ave_table <- std_loadings %>%
    group_by(construct) %>%
    summarise(
      AVE = round(mean(std_loading^2), 3),
      CR  = round(
        (sum(std_loading))^2 / ((sum(std_loading))^2 + sum(1 - std_loading^2)),
        3
      ),
      .groups = "drop"
    )

  cat("\nAverage Variance Extracted (AVE) & Composite Reliability (CR):\n")
  print(ave_table)
  write_csv(ave_table, file.path(tables_dir, "03_ave_cr.csv"))

  # Convergent validity: AVE > 0.50
  low_ave <- ave_table %>% filter(AVE < 0.50)
  if (nrow(low_ave) > 0) {
    cat("\nWARNING: AVE < 0.50 (convergent validity concern):\n")
    print(low_ave)
  }

  # Discriminant validity: Fornell-Larcker criterion
  # Get inter-construct correlations from CFA
  cor_ests <- standardizedSolution(full_fit) %>%
    filter(op == "~~" & lhs != rhs & lhs %in% constructs & rhs %in% constructs) %>%
    select(lhs, rhs, correlation = est.std)

  if (nrow(cor_ests) > 0) {
    cat("\nInter-construct correlations (check vs sqrt(AVE)):\n")
    disc_check <- cor_ests %>%
      left_join(ave_table %>% select(lhs = construct, AVE_lhs = AVE), by = "lhs") %>%
      left_join(ave_table %>% select(rhs = construct, AVE_rhs = AVE), by = "rhs") %>%
      mutate(
        sqrt_AVE_lhs = round(sqrt(AVE_lhs), 3),
        sqrt_AVE_rhs = round(sqrt(AVE_rhs), 3),
        discriminant_ok = abs(correlation) < sqrt_AVE_lhs & abs(correlation) < sqrt_AVE_rhs
      )
    disc_issues <- disc_check %>% filter(!discriminant_ok)
    if (nrow(disc_issues) > 0) {
      cat("Discriminant validity concerns:\n")
      print(as.data.frame(disc_issues))
    } else {
      cat("All construct pairs pass Fornell-Larcker criterion.\n")
    }
  }
}

cat("\n=== Psychometric analysis complete ===\n")
