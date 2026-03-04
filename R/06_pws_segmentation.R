# ==============================================================================
# 06_pws_segmentation.R — PWS Quadrant Classification & Profiling
# ==============================================================================
source("R/00_setup.R")
library(car)

df <- readRDS(file.path(data_proc, "04_construct_scores.rds"))

# ==============================================================================
# PART 1: PWS QUADRANT CLASSIFICATION
# ==============================================================================
cat("=== PWS Segmentation ===\n\n")

# The four quadrants from Hom et al. (2012):
# Enthusiastic Stayer (ES): High PS, Low PL
# Reluctant Stayer (RS):    Low PS, Low PL (stays due to constraints despite low preference)
# Enthusiastic Leaver (EL): Low PS, High PL
# Reluctant Leaver (RL):    High PS, High PL (wants to stay but external pull to leave)

# Method 1: Median split on PS and PL at T0
ps_median <- median(df$PS_T0, na.rm = TRUE)
pl_median <- median(df$PL_T0, na.rm = TRUE)

cat(sprintf("PS_T0 median: %.2f\n", ps_median))
cat(sprintf("PL_T0 median: %.2f\n", pl_median))

df <- df %>%
  mutate(
    # Method 1: Median split
    pws_median = case_when(
      PS_T0 >= ps_median & PL_T0 <  pl_median ~ "ES",
      PS_T0 <  ps_median & PL_T0 <  pl_median ~ "RS",
      PS_T0 <  ps_median & PL_T0 >= pl_median ~ "EL",
      PS_T0 >= ps_median & PL_T0 >= pl_median ~ "RL",
      TRUE ~ NA_character_
    ),

    # Method 2: Theoretical cutpoints (neutral midpoint = 3)
    pws_theory = case_when(
      PS_T0 >= 3.0 & PL_T0 <  3.0 ~ "ES",
      PS_T0 <  3.0 & PL_T0 <  3.0 ~ "RS",
      PS_T0 <  3.0 & PL_T0 >= 3.0 ~ "EL",
      PS_T0 >= 3.0 & PL_T0 >= 3.0 ~ "RL",
      TRUE ~ NA_character_
    )
  )

# Segment counts
cat("\n--- PWS Segment Counts ---\n")
cat("\nMedian split method:\n")
print(table(df$pws_median, useNA = "ifany"))

cat("\nTheoretical cutpoint method (3.0):\n")
print(table(df$pws_theory, useNA = "ifany"))

# Cross-tabulate both methods
cat("\nAgreement between methods:\n")
print(table(Median = df$pws_median, Theory = df$pws_theory, useNA = "ifany"))

# Use median split as primary (better distributes respondents)
df <- df %>%
  mutate(pws_segment = factor(pws_median, levels = c("ES", "RS", "EL", "RL")))

# ==============================================================================
# PART 2: PWS QUADRANT SCATTER PLOT
# ==============================================================================

p_pws_scatter <- df %>%
  filter(!is.na(pws_segment)) %>%
  ggplot(aes(x = PS_T0, y = PL_T0, color = pws_segment)) +
  geom_jitter(alpha = 0.5, size = 2, width = 0.1, height = 0.1) +
  geom_vline(xintercept = ps_median, linetype = "dashed", color = "grey50") +
  geom_hline(yintercept = pl_median, linetype = "dashed", color = "grey50") +
  scale_color_manual(values = c(
    "ES" = "#2166AC",   # Blue - safe
    "RS" = "#FDAE61",   # Orange - latent risk
    "EL" = "#D73027",   # Red - high risk
    "RL" = "#7570B3"    # Purple - addressable
  )) +
  annotate("text", x = 4.5, y = 1.5, label = "Enthusiastic\nStayers",
           fontface = "bold", color = "#2166AC", size = 3.5) +
  annotate("text", x = 1.5, y = 1.5, label = "Reluctant\nStayers",
           fontface = "bold", color = "#FDAE61", size = 3.5) +
  annotate("text", x = 1.5, y = 4.5, label = "Enthusiastic\nLeavers",
           fontface = "bold", color = "#D73027", size = 3.5) +
  annotate("text", x = 4.5, y = 4.5, label = "Reluctant\nLeavers",
           fontface = "bold", color = "#7570B3", size = 3.5) +
  labs(title = "PWS Quadrant Classification",
       subtitle = "Based on Preference to Stay (PS) and Preference to Leave (PL) at T0",
       x = "Preference to Stay (PS_T0)", y = "Preference to Leave (PL_T0)",
       color = "PWS Segment") +
  coord_cartesian(xlim = c(1, 5), ylim = c(1, 5))

ggsave(file.path(figures_dir, "06_pws_quadrant_scatter.png"),
       p_pws_scatter, width = 8, height = 7, dpi = 150)

# ==============================================================================
# PART 3: SEGMENT PROFILING
# ==============================================================================
cat("\n=== Segment Profiles ===\n")

iv_cols <- c("JS_T0", "OC_T0", "JE_T0", "JP_T0", "JAlt_T0", "TI_T0", "IPC_T0", "EPC_T0")

segment_profiles <- df %>%
  filter(!is.na(pws_segment)) %>%
  group_by(pws_segment) %>%
  summarise(
    n = n(),
    across(all_of(iv_cols), ~round(mean(.x, na.rm = TRUE), 2), .names = "mean_{.col}"),
    across(all_of(iv_cols), ~round(sd(.x, na.rm = TRUE), 2), .names = "sd_{.col}"),
    .groups = "drop"
  )

cat("Segment means:\n")
segment_profiles %>%
  select(pws_segment, n, starts_with("mean_")) %>%
  print()

write_csv(segment_profiles, file.path(tables_dir, "06_pws_segment_profiles.csv"))

# ==============================================================================
# PART 4: ANOVA — DO SEGMENTS DIFFER ON TI?
# ==============================================================================
cat("\n=== ANOVA: TI by PWS Segment ===\n")

df_anova <- df %>% filter(!is.na(pws_segment))

# One-way ANOVA for TI
ti_anova <- aov(TI_T0 ~ pws_segment, data = df_anova)
cat("ANOVA for TI_T0:\n")
print(summary(ti_anova))

# Effect size (eta-squared)
ss <- summary(ti_anova)[[1]]
eta_sq <- ss$`Sum Sq`[1] / sum(ss$`Sum Sq`)
cat(sprintf("Eta-squared: %.3f\n", eta_sq))

# Post-hoc Tukey HSD
cat("\nTukey HSD:\n")
print(TukeyHSD(ti_anova))

# ANOVAs for all IVs
cat("\n--- ANOVAs for all constructs ---\n")
anova_results <- tibble()
for (col in iv_cols) {
  a <- aov(as.formula(paste(col, "~ pws_segment")), data = df_anova)
  s <- summary(a)[[1]]
  f_val <- s$`F value`[1]
  p_val <- s$`Pr(>F)`[1]
  eta <- s$`Sum Sq`[1] / sum(s$`Sum Sq`)

  anova_results <- bind_rows(anova_results, tibble(
    variable = col,
    F_value  = round(f_val, 2),
    p_value  = round(p_val, 4),
    eta_sq   = round(eta, 3),
    sig = case_when(p_val < 0.001 ~ "***", p_val < 0.01 ~ "**",
                    p_val < 0.05 ~ "*", TRUE ~ "ns")
  ))
}

print(anova_results)
write_csv(anova_results, file.path(tables_dir, "06_anova_by_pws_segment.csv"))

# ==============================================================================
# PART 5: VISUALIZATION — BOX PLOTS & RADAR CHART
# ==============================================================================

# Box plots of key constructs by PWS segment
p_box <- df_anova %>%
  select(pws_segment, all_of(iv_cols)) %>%
  pivot_longer(-pws_segment, names_to = "construct", values_to = "score") %>%
  mutate(construct = str_remove(construct, "_T0")) %>%
  ggplot(aes(x = pws_segment, y = score, fill = pws_segment)) +
  geom_boxplot(alpha = 0.7, outlier.size = 1) +
  facet_wrap(~construct, scales = "free_y", ncol = 4) +
  scale_fill_manual(values = c(
    "ES" = "#2166AC", "RS" = "#FDAE61", "EL" = "#D73027", "RL" = "#7570B3"
  )) +
  labs(title = "Construct Scores by PWS Segment",
       x = "PWS Segment", y = "Score (1-5)", fill = "Segment") +
  theme(legend.position = "none")

ggsave(file.path(figures_dir, "06_boxplots_by_pws.png"),
       p_box, width = 12, height = 8, dpi = 150)

# Radar/spider chart (using ggplot polar coordinates)
radar_data <- df_anova %>%
  group_by(pws_segment) %>%
  summarise(across(all_of(iv_cols), ~mean(.x, na.rm = TRUE)), .groups = "drop") %>%
  pivot_longer(-pws_segment, names_to = "construct", values_to = "mean_score") %>%
  mutate(construct = str_remove(construct, "_T0"))

p_radar <- radar_data %>%
  ggplot(aes(x = construct, y = mean_score, group = pws_segment, color = pws_segment)) +
  geom_polygon(fill = NA, linewidth = 1) +
  geom_point(size = 2) +
  coord_polar() +
  scale_color_manual(values = c(
    "ES" = "#2166AC", "RS" = "#FDAE61", "EL" = "#D73027", "RL" = "#7570B3"
  )) +
  labs(title = "PWS Segment Profiles (Radar Chart)",
       y = "Mean Score", color = "PWS Segment") +
  theme(axis.text.x = element_text(size = 10, face = "bold"))

ggsave(file.path(figures_dir, "06_pws_radar_chart.png"),
       p_radar, width = 8, height = 8, dpi = 150)

# ==============================================================================
# PART 6: SAVE SEGMENTED DATA
# ==============================================================================
saveRDS(df, file.path(data_proc, "06_pws_segmented.rds"))

cat("\n=== PWS Segmentation complete ===\n")
cat("Segment distribution:\n")
print(table(df$pws_segment))
