# ==============================================================================
# 00_setup.R — Package Loading & Custom Functions
# Flight Risk Prediction: LPA + PWS Analysis
# ==============================================================================

# --- Package Installation (run once) -----------------------------------------
required_packages <- c(

  # Data import & wrangling
  "readxl", "openxlsx", "tidyverse", "janitor",
  # Psychometrics & SEM
  "psych", "lavaan", "semPlot",
  # LPA & Clustering
  "tidyLPA", "mclust", "dbscan", "umap", "factoextra",
  # Missing data
  "mice", "naniar",
  # Regression & diagnostics
  "car", "lmerTest", "parameters", "performance", "broom",
  # Visualization
  "corrplot", "ggalluvial", "patchwork", "scales", "ggrepel",
  "RColorBrewer", "viridis",
  # Export
  "writexl"
)

new_packages <- required_packages[!(required_packages %in% installed.packages()[, "Package"])]
if (length(new_packages)) install.packages(new_packages, dependencies = TRUE, repos = "https://cloud.r-project.org")

# --- Load Core Packages -------------------------------------------------------
library(tidyverse)
library(readxl)
library(openxlsx)
library(psych)
library(janitor)
library(naniar)
library(corrplot)
library(patchwork)
library(scales)
library(viridis)

# --- Project Paths ------------------------------------------------------------
proj_dir    <- "/Users/dk2/Documents/lpa"
data_file   <- file.path(proj_dir, "Complete_Data_All_Categories_03Mar.xlsx")
output_dir  <- file.path(proj_dir, "output")
tables_dir  <- file.path(output_dir, "tables")
figures_dir <- file.path(output_dir, "figures")
data_proc   <- file.path(proj_dir, "data", "processed")

# --- ggplot2 Theme ------------------------------------------------------------
theme_flight <- theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(face = "bold", size = 14),
    plot.subtitle = element_text(color = "grey40"),
    legend.position = "bottom",
    panel.grid.minor = element_blank(),
    strip.text = element_text(face = "bold")
  )
theme_set(theme_flight)

# --- Custom Functions ---------------------------------------------------------

#' Reverse score Likert items (1-5 scale)
reverse_score <- function(x, max_val = 5) {
  (max_val + 1) - x
}

#' Compute Cronbach's alpha for a set of columns
compute_alpha <- function(data, items) {
  alpha_result <- psych::alpha(data[, items], check.keys = TRUE)
  tibble(
    raw_alpha = alpha_result$total$raw_alpha,
    std_alpha = alpha_result$total$std.alpha,
    n_items   = length(items),
    n_obs     = nrow(na.omit(data[, items]))
  )
}

#' Summarize a construct: mean, SD, skew, kurtosis
construct_summary <- function(data, var_name) {
  data %>%
    summarise(
      variable = var_name,
      n        = sum(!is.na(.data[[var_name]])),
      mean     = mean(.data[[var_name]], na.rm = TRUE),
      sd       = sd(.data[[var_name]], na.rm = TRUE),
      median   = median(.data[[var_name]], na.rm = TRUE),
      skew     = psych::skew(.data[[var_name]], na.rm = TRUE),
      kurtosis = psych::kurtosi(.data[[var_name]], na.rm = TRUE),
      min      = min(.data[[var_name]], na.rm = TRUE),
      max      = max(.data[[var_name]], na.rm = TRUE)
    )
}

#' Create a nice correlation plot
plot_corr <- function(cor_mat, title = "Correlation Matrix") {
  corrplot(cor_mat,
    method = "color", type = "upper",
    tl.col = "black", tl.srt = 45, tl.cex = 0.8,
    addCoef.col = "black", number.cex = 0.6,
    col = colorRampPalette(c("#2166AC", "white", "#B2182B"))(200),
    title = title, mar = c(0, 0, 2, 0)
  )
}

cat("Setup complete. Project directory:", proj_dir, "\n")
