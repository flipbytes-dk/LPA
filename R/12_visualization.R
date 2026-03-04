# ==============================================================================
# 12_visualization.R — Comprehensive Visualization & Reporting
# ==============================================================================
source("R/00_setup.R")
library(corrplot)
library(patchwork)
library(scales)
library(viridis)

df <- readRDS(file.path(data_proc, "11_risk_scored.rds"))

constructs <- c("JS", "OC", "JE", "JP", "JAlt")

cat("=== Generating Final Visualizations ===\n\n")

# ==============================================================================
# 1. COMPREHENSIVE CORRELATION HEATMAP
# ==============================================================================
cat("1. Correlation heatmap...\n")

all_score_cols <- c(
  paste0(c("JS", "OC", "JE", "JP", "JAlt", "TI", "PS", "PL", "IPC", "EPC"), "_T0"),
  paste0(c("JS", "OC", "JE", "JP", "JAlt", "TI"), "_Trend")
)
all_score_cols <- all_score_cols[all_score_cols %in% names(df)]

cor_data <- df %>% select(all_of(all_score_cols)) %>% na.omit()
cor_mat <- cor(cor_data)
colnames(cor_mat) <- rownames(cor_mat) <- str_remove_all(colnames(cor_mat), "_T0")

png(file.path(figures_dir, "12_full_correlation_heatmap.png"),
    width = 1200, height = 1000, res = 150)
corrplot(cor_mat, method = "color", type = "lower",
         tl.col = "black", tl.srt = 45, tl.cex = 0.7,
         addCoef.col = "black", number.cex = 0.5,
         col = colorRampPalette(c("#2166AC", "white", "#D73027"))(200),
         title = "Full Correlation Matrix: Constructs & Trends",
         mar = c(0, 0, 2, 0))
dev.off()

# ==============================================================================
# 2. PWS x LPA x RISK COMBINED VISUALIZATION
# ==============================================================================
cat("2. PWS x LPA x Risk combined plot...\n")

if (all(c("pws_segment", "lpa_profile", "risk_tier") %in% names(df))) {
  combined_data <- df %>%
    filter(!is.na(pws_segment) & !is.na(lpa_profile) & !is.na(risk_tier))

  # Stacked bar: Risk tier distribution within each PWS x LPA combination
  p_combined <- combined_data %>%
    count(pws_segment, lpa_profile, risk_tier) %>%
    ggplot(aes(x = factor(lpa_profile), y = n, fill = risk_tier)) +
    geom_col(position = "fill", alpha = 0.85) +
    facet_wrap(~pws_segment, ncol = 4) +
    scale_fill_manual(values = c(
      "Low" = "#2166AC", "Moderate" = "#FDAE61",
      "High" = "#F46D43", "Critical" = "#D73027"
    )) +
    scale_y_continuous(labels = percent) +
    labs(title = "Risk Tier Distribution by PWS Segment and LPA Profile",
         x = "LPA Profile", y = "Proportion", fill = "Risk Tier")

  ggsave(file.path(figures_dir, "12_pws_lpa_risk_combined.png"),
         p_combined, width = 14, height = 5, dpi = 150)
}

# ==============================================================================
# 3. TEMPORAL TRAJECTORIES BY CONSTRUCT (Enhanced)
# ==============================================================================
cat("3. Enhanced temporal trajectories...\n")

traj_all <- df %>%
  select(respondent_id,
         matches("^(JS|OC|JE|TI|JP|JAlt)_(T12|T6|T0)$")) %>%
  pivot_longer(-respondent_id,
               names_to = c("construct", "time"),
               names_pattern = "^(.+)_(T12|T6|T0)$",
               values_to = "score") %>%
  mutate(
    time = factor(time, levels = c("T12", "T6", "T0"),
                  labels = c("T-12", "T-6", "T0")),
    construct_type = case_when(
      construct == "TI" ~ "DV: Turnover Intention",
      TRUE ~ paste0("IV: ", construct)
    )
  )

p_traj_enhanced <- traj_all %>%
  group_by(construct, construct_type, time) %>%
  summarise(
    mean = mean(score, na.rm = TRUE),
    ci_lo = mean - 1.96 * sd(score, na.rm = TRUE) / sqrt(n()),
    ci_hi = mean + 1.96 * sd(score, na.rm = TRUE) / sqrt(n()),
    .groups = "drop"
  ) %>%
  ggplot(aes(x = time, y = mean, color = construct, group = construct)) +
  geom_ribbon(aes(ymin = ci_lo, ymax = ci_hi, fill = construct),
              alpha = 0.1, color = NA) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 3) +
  facet_wrap(~construct, ncol = 3, scales = "free_y") +
  scale_color_viridis_d() +
  scale_fill_viridis_d() +
  labs(title = "Construct Trajectories: T-12 to T0",
       subtitle = "Shaded area = 95% CI",
       x = "Time Point", y = "Mean Score (1-5)") +
  theme(legend.position = "none")

ggsave(file.path(figures_dir, "12_temporal_trajectories_enhanced.png"),
       p_traj_enhanced, width = 12, height = 10, dpi = 150)

# ==============================================================================
# 4. INDIVIDUAL SPAGHETTI PLOTS FOR TI
# ==============================================================================
cat("4. TI spaghetti plots by PWS segment...\n")

if ("pws_segment" %in% names(df)) {
  spaghetti_data <- df %>%
    filter(!is.na(pws_segment)) %>%
    select(respondent_id, pws_segment, TI_T12, TI_T6, TI_T0) %>%
    pivot_longer(starts_with("TI_"), names_to = "time", values_to = "TI") %>%
    mutate(time = factor(time, levels = c("TI_T12", "TI_T6", "TI_T0"),
                         labels = c("T-12", "T-6", "T0")))

  # Sample 50 respondents per segment for readability
  set.seed(42)
  sampled_ids <- spaghetti_data %>%
    distinct(respondent_id, pws_segment) %>%
    group_by(pws_segment) %>%
    slice_sample(n = min(50, nrow(.))) %>%
    pull(respondent_id)

  p_spaghetti <- spaghetti_data %>%
    filter(respondent_id %in% sampled_ids) %>%
    ggplot(aes(x = time, y = TI, group = respondent_id)) +
    geom_line(alpha = 0.15, color = "grey50") +
    stat_summary(aes(group = 1), fun = mean, geom = "line",
                 color = "red", linewidth = 1.5) +
    stat_summary(aes(group = 1), fun = mean, geom = "point",
                 color = "red", size = 3) +
    facet_wrap(~pws_segment, ncol = 4) +
    labs(title = "Individual TI Trajectories by PWS Segment",
         subtitle = "Grey = individual, Red = segment mean",
         x = "Time Point", y = "Turnover Intention")

  ggsave(file.path(figures_dir, "12_ti_spaghetti_by_pws.png"),
         p_spaghetti, width = 14, height = 5, dpi = 150)
}

# ==============================================================================
# 5. UMAP WITH RISK TIER OVERLAY
# ==============================================================================
cat("5. UMAP with risk tier...\n")

if (all(c("umap_1", "umap_2", "risk_tier") %in% names(df))) {
  p_umap_risk <- df %>%
    filter(!is.na(umap_1) & !is.na(risk_tier)) %>%
    ggplot(aes(x = umap_1, y = umap_2, color = risk_tier)) +
    geom_point(alpha = 0.6, size = 1.5) +
    scale_color_manual(values = c(
      "Low" = "#2166AC", "Moderate" = "#FDAE61",
      "High" = "#F46D43", "Critical" = "#D73027"
    )) +
    labs(title = "UMAP Embedding Colored by Flight Risk Tier",
         x = "UMAP 1", y = "UMAP 2", color = "Risk Tier")

  ggsave(file.path(figures_dir, "12_umap_risk_tier.png"),
         p_umap_risk, width = 8, height = 6, dpi = 150)
}

# ==============================================================================
# 6. SEGMENT-SPECIFIC INTERVENTION RECOMMENDATION TABLE
# ==============================================================================
cat("6. Intervention recommendation table...\n")

intervention_table <- tribble(
  ~PWS_Segment, ~Risk_Level, ~Primary_Driver, ~Recommended_Intervention,
  "ES", "Low", "Complacency / lack of growth", "Career pathing; stretch assignments; recognition",
  "RS", "High (Latent)", "Entrapment; dissatisfaction beneath constraints", "Root cause analysis; role redesign; manager coaching; internal mobility",
  "EL", "Critical", "Psychological detachment; active job search", "Rapid stay interview; competitive counter-offer; managed transition",
  "RL", "Moderate", "External pull despite internal satisfaction", "Flexibility (remote/schedule); spousal/family support; accelerated career"
)

write_csv(intervention_table, file.path(tables_dir, "12_intervention_recommendations.csv"))

# ==============================================================================
# 7. SUMMARY DASHBOARD FIGURE
# ==============================================================================
cat("7. Summary dashboard...\n")

# Panel A: Risk distribution
pA <- df %>%
  filter(!is.na(risk_tier)) %>%
  count(risk_tier) %>%
  mutate(pct = n / sum(n)) %>%
  ggplot(aes(x = risk_tier, y = pct, fill = risk_tier)) +
  geom_col(alpha = 0.85) +
  scale_fill_manual(values = c(
    "Low" = "#2166AC", "Moderate" = "#FDAE61",
    "High" = "#F46D43", "Critical" = "#D73027"
  )) +
  scale_y_continuous(labels = percent) +
  labs(title = "A: Risk Tier Distribution", x = "", y = "Proportion") +
  theme(legend.position = "none")

# Panel B: PWS segment sizes
pB <- df %>%
  filter(!is.na(pws_segment)) %>%
  count(pws_segment) %>%
  mutate(pct = n / sum(n)) %>%
  ggplot(aes(x = pws_segment, y = pct, fill = pws_segment)) +
  geom_col(alpha = 0.85) +
  scale_fill_manual(values = c(
    "ES" = "#2166AC", "RS" = "#FDAE61", "EL" = "#D73027", "RL" = "#7570B3"
  )) +
  scale_y_continuous(labels = percent) +
  labs(title = "B: PWS Segment Distribution", x = "", y = "Proportion") +
  theme(legend.position = "none")

# Panel C: Mean TI by segment
pC <- df %>%
  filter(!is.na(pws_segment)) %>%
  group_by(pws_segment) %>%
  summarise(mean_TI = mean(TI_T0, na.rm = TRUE),
            se = sd(TI_T0, na.rm = TRUE) / sqrt(n()), .groups = "drop") %>%
  ggplot(aes(x = pws_segment, y = mean_TI, fill = pws_segment)) +
  geom_col(alpha = 0.85) +
  geom_errorbar(aes(ymin = mean_TI - se, ymax = mean_TI + se), width = 0.2) +
  scale_fill_manual(values = c(
    "ES" = "#2166AC", "RS" = "#FDAE61", "EL" = "#D73027", "RL" = "#7570B3"
  )) +
  labs(title = "C: Mean TI by PWS Segment", x = "", y = "Mean TI") +
  theme(legend.position = "none")

# Panel D: LPA profile distribution
pD <- df %>%
  filter(!is.na(lpa_profile)) %>%
  count(lpa_profile) %>%
  mutate(pct = n / sum(n)) %>%
  ggplot(aes(x = factor(lpa_profile), y = pct, fill = factor(lpa_profile))) +
  geom_col(alpha = 0.85) +
  scale_fill_brewer(palette = "Set2") +
  scale_y_continuous(labels = percent) +
  labs(title = "D: LPA Profile Distribution", x = "Profile", y = "Proportion") +
  theme(legend.position = "none")

# Combine
p_dashboard <- (pA | pB) / (pC | pD) +
  plot_annotation(
    title = "Flight Risk Analysis Dashboard",
    subtitle = sprintf("N = %d respondents | %d constructs | 3 time points",
                       nrow(df), length(constructs)),
    theme = theme(
      plot.title = element_text(size = 18, face = "bold"),
      plot.subtitle = element_text(size = 12, color = "grey40")
    )
  )

ggsave(file.path(figures_dir, "12_summary_dashboard.png"),
       p_dashboard, width = 14, height = 10, dpi = 150)

# ==============================================================================
# 8. EXPORT SUMMARY TABLES
# ==============================================================================
cat("\n8. Exporting summary tables...\n")

# Final respondent-level output
final_output <- df %>%
  select(
    respondent_id,
    # T0 construct scores
    JS_T0, OC_T0, JE_T0, JP_T0, JAlt_T0, TI_T0,
    PS_T0, PL_T0, IPC_T0, EPC_T0,
    # Trends
    JS_Trend, OC_Trend, JE_Trend, JP_Trend, JAlt_Trend, TI_Trend,
    # Segments & profiles
    pws_segment, lpa_profile, dbscan_cluster,
    # Risk
    flight_risk_score, risk_tier,
    # Flags
    is_noise, is_transitional
  )

write_csv(final_output, file.path(tables_dir, "12_final_respondent_output.csv"))
writexl::write_xlsx(final_output, file.path(tables_dir, "12_final_respondent_output.xlsx"))

cat("\n=== All visualizations and reports complete ===\n")
cat("Figures saved to:", figures_dir, "\n")
cat("Tables saved to:", tables_dir, "\n")

# List all generated files
cat("\nGenerated figures:\n")
list.files(figures_dir, pattern = "\\.png$") %>% cat(sep = "\n")
cat("\nGenerated tables:\n")
list.files(tables_dir) %>% cat(sep = "\n")
