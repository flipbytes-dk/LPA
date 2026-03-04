# ==============================================================================
# 10_longitudinal.R — Latent Growth Curves & Profile Transitions
# ==============================================================================
source("R/00_setup.R")
library(lavaan)
library(ggalluvial)

df <- readRDS(file.path(data_proc, "08_hybrid_clusters.rds"))

# ==============================================================================
# PART 1: LATENT GROWTH CURVE MODEL FOR TI
# ==============================================================================
cat("=== Latent Growth Curve Model — Turnover Intention ===\n\n")

# Unconditional growth model (no predictors)
growth_uncond <- '
  # Intercept and slope
  i =~ 1*TI_T12 + 1*TI_T6 + 1*TI_T0
  s =~ 0*TI_T12 + 1*TI_T6 + 2*TI_T0

  # Variances
  i ~~ i
  s ~~ s
  i ~~ s
'

fit_uncond <- tryCatch(
  growth(growth_uncond, data = df, missing = "fiml"),
  error = function(e) {
    cat("Growth model error:", e$message, "\n")
    NULL
  }
)

if (!is.null(fit_uncond)) {
  cat("Unconditional Growth Model:\n")
  print(summary(fit_uncond, fit.measures = TRUE, standardized = TRUE))

  # Extract key parameters
  params <- parameterEstimates(fit_uncond)
  intercept_mean <- params %>% filter(lhs == "i", op == "~1") %>% pull(est)
  slope_mean <- params %>% filter(lhs == "s", op == "~1") %>% pull(est)
  cat(sprintf("\nMean intercept (TI level): %.3f\n", intercept_mean))
  cat(sprintf("Mean slope (TI change): %.3f\n", slope_mean))
  cat(sprintf("Slope p-value: %.4f\n",
              params %>% filter(lhs == "s", op == "~1") %>% pull(pvalue)))
}

# ==============================================================================
# PART 2: CONDITIONAL GROWTH MODEL (predictors of TI trajectory)
# ==============================================================================
cat("\n=== Conditional Growth Model ===\n")

growth_cond <- '
  # Intercept and slope
  i =~ 1*TI_T12 + 1*TI_T6 + 1*TI_T0
  s =~ 0*TI_T12 + 1*TI_T6 + 2*TI_T0

  # Predict intercept from baseline IVs
  i ~ JS_T12 + OC_T12 + JE_T12 + JAlt_T12 + JP_T12

  # Predict slope from trend scores
  s ~ JS_Trend + OC_Trend + JE_Trend + JAlt_Trend + JP_Trend

  # Variances
  i ~~ i
  s ~~ s
  i ~~ s
'

fit_cond <- tryCatch(
  growth(growth_cond, data = df, missing = "fiml"),
  error = function(e) {
    cat("Conditional growth model error:", e$message, "\n")
    cat("Trying simplified model...\n")
    # Simplified: fewer predictors
    growth_simple <- '
      i =~ 1*TI_T12 + 1*TI_T6 + 1*TI_T0
      s =~ 0*TI_T12 + 1*TI_T6 + 2*TI_T0
      i ~ JS_T12 + OC_T12 + JE_T12
      s ~ JS_Trend + OC_Trend + JE_Trend
      i ~~ i
      s ~~ s
      i ~~ s
    '
    tryCatch(growth(growth_simple, data = df, missing = "fiml"),
             error = function(e2) {
               cat("Simplified model also failed:", e2$message, "\n")
               NULL
             })
  }
)

if (!is.null(fit_cond)) {
  cat("Conditional Growth Model:\n")
  print(summary(fit_cond, fit.measures = TRUE, standardized = TRUE))

  # Extract fit measures
  fm <- fitMeasures(fit_cond, c("cfi", "tli", "rmsea", "srmr"))
  cat("\nFit indices:\n")
  print(round(fm, 3))

  # Which predictors significantly predict TI trajectory?
  cond_params <- parameterEstimates(fit_cond) %>%
    filter(op == "~") %>%
    select(outcome = lhs, predictor = rhs, est, se, pvalue) %>%
    mutate(
      across(c(est, se, pvalue), ~round(.x, 4)),
      sig = case_when(pvalue < 0.001 ~ "***", pvalue < 0.01 ~ "**",
                      pvalue < 0.05 ~ "*", TRUE ~ "ns")
    )

  cat("\nPredictors of TI intercept and slope:\n")
  print(cond_params)
  write_csv(cond_params, file.path(tables_dir, "10_growth_model_params.csv"))
}

# ==============================================================================
# PART 3: GROWTH MODEL WITH PWS SEGMENT (Multi-Group or Covariate)
# ==============================================================================
cat("\n=== Growth Model with PWS Segment ===\n")

# Add PWS as dummy-coded predictors of slope
df_growth <- df %>%
  filter(!is.na(pws_segment)) %>%
  mutate(
    pws_RS = as.numeric(pws_segment == "RS"),
    pws_EL = as.numeric(pws_segment == "EL"),
    pws_RL = as.numeric(pws_segment == "RL")
  )

growth_pws <- '
  i =~ 1*TI_T12 + 1*TI_T6 + 1*TI_T0
  s =~ 0*TI_T12 + 1*TI_T6 + 2*TI_T0
  i ~ pws_RS + pws_EL + pws_RL
  s ~ pws_RS + pws_EL + pws_RL
  i ~~ i
  s ~~ s
  i ~~ s
'

fit_pws <- tryCatch(
  growth(growth_pws, data = df_growth, missing = "fiml"),
  error = function(e) {
    cat("PWS growth model error:", e$message, "\n")
    NULL
  }
)

if (!is.null(fit_pws)) {
  cat("Growth model with PWS segments (reference = ES):\n")
  pws_params <- parameterEstimates(fit_pws) %>%
    filter(op == "~") %>%
    select(outcome = lhs, predictor = rhs, est, se, pvalue) %>%
    mutate(across(c(est, se, pvalue), ~round(.x, 4)))
  print(pws_params)
}

# ==============================================================================
# PART 4: TI TRAJECTORY VISUALIZATION BY SEGMENT
# ==============================================================================
cat("\n=== TI Trajectory Plots ===\n")

trajectory_data <- df %>%
  filter(!is.na(pws_segment)) %>%
  select(respondent_id, pws_segment, TI_T12, TI_T6, TI_T0) %>%
  pivot_longer(cols = starts_with("TI_"),
               names_to = "time", values_to = "TI") %>%
  mutate(
    time = factor(time, levels = c("TI_T12", "TI_T6", "TI_T0"),
                  labels = c("T-12", "T-6", "T0"))
  )

# Mean trajectories by PWS segment
p_traj_pws <- trajectory_data %>%
  group_by(pws_segment, time) %>%
  summarise(
    mean_TI = mean(TI, na.rm = TRUE),
    se = sd(TI, na.rm = TRUE) / sqrt(n()),
    .groups = "drop"
  ) %>%
  ggplot(aes(x = time, y = mean_TI, color = pws_segment, group = pws_segment)) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 3) +
  geom_ribbon(aes(ymin = mean_TI - 1.96 * se, ymax = mean_TI + 1.96 * se,
                  fill = pws_segment), alpha = 0.1, color = NA) +
  scale_color_manual(values = c(
    "ES" = "#2166AC", "RS" = "#FDAE61", "EL" = "#D73027", "RL" = "#7570B3"
  )) +
  scale_fill_manual(values = c(
    "ES" = "#2166AC", "RS" = "#FDAE61", "EL" = "#D73027", "RL" = "#7570B3"
  )) +
  labs(title = "Turnover Intention Trajectories by PWS Segment",
       subtitle = "Mean TI with 95% CI",
       x = "Time Point", y = "Mean Turnover Intention (1-5)",
       color = "PWS Segment", fill = "PWS Segment")

ggsave(file.path(figures_dir, "10_ti_trajectory_by_pws.png"),
       p_traj_pws, width = 8, height = 6, dpi = 150)

# By LPA profile
if ("lpa_profile" %in% names(df)) {
  traj_lpa <- df %>%
    filter(!is.na(lpa_profile)) %>%
    select(respondent_id, lpa_profile, TI_T12, TI_T6, TI_T0) %>%
    pivot_longer(cols = starts_with("TI_"),
                 names_to = "time", values_to = "TI") %>%
    mutate(time = factor(time, levels = c("TI_T12", "TI_T6", "TI_T0"),
                         labels = c("T-12", "T-6", "T0")))

  p_traj_lpa <- traj_lpa %>%
    group_by(lpa_profile, time) %>%
    summarise(mean_TI = mean(TI, na.rm = TRUE),
              se = sd(TI, na.rm = TRUE) / sqrt(n()), .groups = "drop") %>%
    ggplot(aes(x = time, y = mean_TI, color = factor(lpa_profile),
               group = lpa_profile)) +
    geom_line(linewidth = 1.2) +
    geom_point(size = 3) +
    scale_color_brewer(palette = "Set1") +
    labs(title = "Turnover Intention Trajectories by LPA Profile",
         x = "Time Point", y = "Mean TI (1-5)", color = "LPA Profile")

  ggsave(file.path(figures_dir, "10_ti_trajectory_by_lpa.png"),
         p_traj_lpa, width = 8, height = 6, dpi = 150)
}

# ==============================================================================
# PART 5: PROFILE TRANSITIONS ACROSS TIME (Optional LPA at each time point)
# ==============================================================================
cat("\n=== Profile Transition Analysis ===\n")
cat("Note: Running LPA at each time point to examine profile transitions.\n")

library(tidyLPA)

lpa_vars <- c("JS", "OC", "JE", "JP", "JAlt")
profiles_by_time <- list()

for (tp in c("T12", "T6", "T0")) {
  tp_cols <- paste0(lpa_vars, "_", tp)
  tp_cols <- tp_cols[tp_cols %in% names(df)]

  tp_data <- df %>%
    select(respondent_id, all_of(tp_cols)) %>%
    drop_na()

  if (nrow(tp_data) < 50) next

  # Use 3 profiles (or best_n from 07 script)
  lpa_tp <- tryCatch({
    tp_data %>%
      select(all_of(tp_cols)) %>%
      single_imputation() %>%
      estimate_profiles(3)  # Use same number as best model from 07
  }, error = function(e) NULL)

  if (!is.null(lpa_tp)) {
    assigned <- get_data(lpa_tp) %>%
      mutate(respondent_id = tp_data$respondent_id)

    profiles_by_time[[tp]] <- assigned %>%
      select(respondent_id, !!paste0("profile_", tp) := Class)
  }
}

# Merge profiles across time
if (length(profiles_by_time) == 3) {
  transition_df <- reduce(profiles_by_time, full_join, by = "respondent_id") %>%
    drop_na()

  cat(sprintf("Respondents with profiles at all 3 time points: %d\n", nrow(transition_df)))

  # Transition matrix: T-12 -> T-6
  if (all(c("profile_T12", "profile_T6", "profile_T0") %in% names(transition_df))) {
    cat("\nTransition T-12 -> T-6:\n")
    print(table(transition_df$profile_T12, transition_df$profile_T6))

    cat("\nTransition T-6 -> T0:\n")
    print(table(transition_df$profile_T6, transition_df$profile_T0))

    # Alluvial/Sankey diagram
    alluvial_data <- transition_df %>%
      count(profile_T12, profile_T6, profile_T0) %>%
      mutate(across(starts_with("profile"), factor))

    p_alluvial <- ggplot(alluvial_data,
      aes(axis1 = profile_T12, axis2 = profile_T6, axis3 = profile_T0, y = n)) +
      geom_alluvium(aes(fill = profile_T12), alpha = 0.6) +
      geom_stratum(fill = "grey90", color = "grey40") +
      geom_text(stat = "stratum", aes(label = after_stat(stratum))) +
      scale_x_discrete(limits = c("T-12", "T-6", "T0"), expand = c(0.1, 0.1)) +
      scale_fill_brewer(palette = "Set1") +
      labs(title = "Profile Transitions Across Time",
           subtitle = "LPA profile membership at T-12, T-6, and T0",
           y = "Count", fill = "Profile at T-12") +
      theme(legend.position = "right")

    ggsave(file.path(figures_dir, "10_profile_transitions_alluvial.png"),
           p_alluvial, width = 10, height = 8, dpi = 150)

    # Do transitioners have higher TI?
    transition_df <- transition_df %>%
      mutate(
        changed_profile = profile_T12 != profile_T0,
        n_changes = (profile_T12 != profile_T6) + (profile_T6 != profile_T0)
      ) %>%
      left_join(df %>% select(respondent_id, TI_T0), by = "respondent_id")

    cat("\nTI by profile stability:\n")
    transition_df %>%
      group_by(changed_profile) %>%
      summarise(
        n = n(),
        mean_TI = round(mean(TI_T0, na.rm = TRUE), 2),
        sd_TI = round(sd(TI_T0, na.rm = TRUE), 2),
        .groups = "drop"
      ) %>%
      print()

    tt <- t.test(TI_T0 ~ changed_profile, data = transition_df)
    cat(sprintf("t-test: t=%.2f, p=%.4f\n", tt$statistic, tt$p.value))
  }
} else {
  cat("Could not estimate profiles at all 3 time points.\n")
}

cat("\n=== Longitudinal analysis complete ===\n")
