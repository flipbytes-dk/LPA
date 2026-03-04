# Flight Risk Prediction: PWS + LPA Analysis

**Predicting Employee Flight Risk Using Proximal Withdrawal States and Latent Profile Analysis**

A comprehensive R-based analytical pipeline that integrates Proximal Withdrawal States (PWS) theory with Latent Profile Analysis (LPA), DBSCAN hybrid clustering, hierarchical regression, latent growth curve modeling, and logistic risk scoring to predict employee turnover intention and generate individualized flight risk scores.

---

## Table of Contents

- [Overview](#overview)
- [Theoretical Framework](#theoretical-framework)
- [Dataset](#dataset)
- [Project Structure](#project-structure)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [Analysis Pipeline](#analysis-pipeline)
  - [00 Setup](#00-setup)
  - [01 Data Import](#01-data-import)
  - [02 Data Cleaning](#02-data-cleaning)
  - [03 Psychometrics](#03-psychometrics)
  - [04 Compute Scores](#04-compute-scores)
  - [05 Descriptives](#05-descriptives)
  - [06 PWS Segmentation](#06-pws-segmentation)
  - [07 LPA Analysis](#07-lpa-analysis)
  - [08 DBSCAN Hybrid](#08-dbscan-hybrid)
  - [09 Regression](#09-regression)
  - [10 Longitudinal](#10-longitudinal)
  - [11 Risk Scoring](#11-risk-scoring)
  - [12 Visualization](#12-visualization)
- [Key Findings](#key-findings)
- [Output Reference](#output-reference)
- [Troubleshooting](#troubleshooting)
- [References](#references)
- [Author](#author)

---

## Overview

Traditional employee retention strategies treat the workforce as a homogeneous population, applying uniform interventions regardless of individual withdrawal trajectories or psychological states. This project implements a **dual-lens framework** that combines:

1. **PWS Forced Segmentation** --- classifying employees into four theoretically grounded withdrawal states (Enthusiastic Stayers, Reluctant Stayers, Enthusiastic Leavers, Reluctant Leavers)
2. **LPA Natural Clustering** --- discovering empirically emergent workforce profiles based on multivariate patterns of engagement, satisfaction, and behavioral signals
3. **DBSCAN Anomaly Detection** --- identifying atypical employees who may represent emerging or unusual withdrawal patterns
4. **Composite Risk Scoring** --- generating individualized 0--100 flight risk scores with tier-based stratification

The result is a **12-cell taxonomy** (4 PWS segments x 3 LPA profiles) that enables organizations to move from population-level retention policy to individualized, segment-specific intervention.

## Theoretical Framework

### Proximal Withdrawal States (PWS)

Based on Hom, Mitchell, Lee, & Griffeth (2012), PWS theory categorizes employees along two dimensions --- preference to stay and preference to leave --- creating four quadrants:

| Quadrant | Stay Preference | Leave Preference | Description |
|:---|:---:|:---:|:---|
| **Enthusiastic Stayer (ES)** | High | Low | Actively engaged; low search behavior |
| **Reluctant Stayer (RS)** | Low | Low | Feels trapped by constraints |
| **Enthusiastic Leaver (EL)** | Low | High | Psychologically detached; actively searching |
| **Reluctant Leaver (RL)** | High | High | External pull despite wanting to stay |

### Three Motivational Forces

PWS theory identifies three forces shaping withdrawal:

- **Affective Forces:** Job satisfaction, organizational commitment
- **Calculative Forces:** Job alternatives, performance, switching costs
- **Contextual Forces:** Job embeddedness, social ties, community bonds

### Latent Profile Analysis (LPA)

LPA is a person-centered finite mixture model that identifies subpopulations sharing similar patterns across multiple variables. Unlike variable-centered approaches (regression, factor analysis), LPA discovers **naturally occurring subgroups** without requiring predefined categories.

## Dataset

| Property | Value |
|:---|:---|
| **Source file** | `Complete_Data_All_Categories_03Mar.xlsx` |
| **Respondents** | 626 |
| **Time points** | 3 (T-12, T-6, T0 --- retrospective) |
| **Response scale** | 1--5 Likert (Strongly Disagree to Strongly Agree) |
| **Total items per time point** | 70 |
| **Total item columns** | 210 |
| **Missing data** | 0.00% (complete dataset) |

### Constructs

| Construct | Abbreviation | Items | Role | PWS Force |
|:---|:---:|:---:|:---|:---|
| Job Satisfaction | JS | 5 | Independent Variable | Affective |
| Organisational Commitment | OC | 18 | Independent Variable | Affective |
| Job Embeddedness | JE | 12 | Independent Variable | Contextual |
| Job Performance | JP | 10 | Independent Variable | Calculative |
| Job Alternatives | JAlt | 6 | Independent Variable | Calculative |
| Turnover Intention | TI | 6 | Dependent Variable | Outcome |
| Preference to Stay | PS | 3 | Segmentation Variable | PWS Indicator |
| Preference to Leave | PL | 3 | Segmentation Variable | PWS Indicator |
| Internal Perceived Control | IPC | 3 | Moderator | Volitional |
| External Perceived Control | EPC | 4 | Moderator | Volitional |

### Data Structure

The Excel file has a specific layout:

- **Row 1:** Question text
- **Row 2:** Variable codes (sparse --- only appears at the first column of each item group, e.g., `JS-1` appears at T-12, then T-6 and T0 columns for that item have no code)
- **Row 3:** Time labels (`T-12`, `T-6`, `T0`, plus `_Avg` and `Trend` columns)
- **Rows 4+:** Respondent data
- **Legend sheet:** PWS quadrant labels (ES, RS, RL, EL)

The import script (`01_data_import.R`) handles the forward-filling of sparse variable codes and constructs systematic column names in the format `{Construct}_{ItemNum}_{TimePoint}` (e.g., `JS_1_T12`, `OC_4_T0`).

## Project Structure

```
lpa/
├── README.md                                    # This file
├── lpa.Rproj                                    # RStudio project file
├── Flight_Risk_Prediction_Concept_Paper.md      # Theoretical concept paper
├── Complete_Data_All_Categories_03Mar.xlsx       # Source data (626 respondents)
│
├── R/                                           # Analysis scripts (run sequentially)
│   ├── 00_setup.R                               # Package loading, paths, custom functions
│   ├── 01_data_import.R                         # Excel import, column naming, reverse scoring
│   ├── 02_data_cleaning.R                       # Missing data, outliers, straight-lining
│   ├── 03_psychometrics.R                       # Cronbach's alpha, CFA, AVE, discriminant validity
│   ├── 04_compute_scores.R                      # Construct means, trend scores
│   ├── 05_descriptives.R                        # Descriptive stats, correlations, temporal tests
│   ├── 06_pws_segmentation.R                    # PWS quadrant assignment, ANOVA
│   ├── 07_lpa_analysis.R                        # Latent Profile Analysis (tidyLPA/mclust)
│   ├── 08_dbscan_hybrid.R                       # DBSCAN + UMAP + hybrid comparison
│   ├── 09_regression.R                          # Hierarchical regression, moderation, within-profile
│   ├── 10_longitudinal.R                        # Latent growth curves, profile transitions
│   ├── 11_risk_scoring.R                        # Logistic regression, risk tiers, ROC/AUC
│   └── 12_visualization.R                       # Dashboard, final exports
│
├── data/
│   └── processed/                               # Intermediate RDS files (auto-generated)
│       ├── 01_imported_data.rds                  # Raw import with systematic column names
│       ├── 01_column_info.rds                    # Column metadata (codes, questions, types)
│       ├── 02_cleaned_data.rds                   # Cleaned item-level data
│       ├── 04_construct_scores.rds               # Construct means and trends
│       ├── 06_pws_segmented.rds                  # Data with PWS segment assignments
│       ├── 07_lpa_assigned.rds                   # Data with LPA profile assignments
│       ├── 07_lpa_model1.rds                     # Fitted LPA Model 1 object
│       ├── 07_lpa_model3.rds                     # Fitted LPA Model 3 object
│       ├── 08_hybrid_clusters.rds                # Data with DBSCAN + UMAP results
│       ├── 09_full_regression_model.rds          # Fitted hierarchical regression model
│       ├── 11_risk_model.rds                     # Fitted logistic regression model
│       └── 11_risk_scored.rds                    # Final dataset with risk scores
│
├── output/
│   ├── Flight_Risk_Analysis_Report.md            # Comprehensive analysis report
│   ├── tables/                                   # CSV/XLSX output tables (23 files)
│   │   ├── 02_missingness_by_construct.csv
│   │   ├── 03_cronbach_alpha.csv
│   │   ├── 03_cfa_fit_indices.csv
│   │   ├── 03_ave_cr.csv
│   │   ├── 04_construct_scores_T0.csv
│   │   ├── 05_descriptive_stats.csv
│   │   ├── 05_temporal_change_tests.csv
│   │   ├── 05_correlation_matrix_T0.csv
│   │   ├── 05_cross_lagged_effects.csv
│   │   ├── 06_pws_segment_profiles.csv
│   │   ├── 06_anova_by_pws_segment.csv
│   │   ├── 07_lpa_fit_indices.csv
│   │   ├── 07_lpa_profile_means.csv
│   │   ├── 09_hierarchical_regression.csv
│   │   ├── 09_standardized_betas.csv
│   │   ├── 09_moderation_results.csv
│   │   ├── 09_within_profile_regression.csv
│   │   ├── 10_growth_model_params.csv
│   │   ├── 11_odds_ratios.csv
│   │   ├── 11_top_risk_respondents.csv
│   │   ├── 12_intervention_recommendations.csv
│   │   ├── 12_final_respondent_output.csv        # Full respondent-level output
│   │   └── 12_final_respondent_output.xlsx       # Excel version of above
│   │
│   └── figures/                                  # PNG visualizations (37 files)
│       ├── 02_missing_data_pattern.png
│       ├── 04_score_distributions_T0.png
│       ├── 05_correlation_heatmap_T0.png
│       ├── 05_temporal_trajectories.png
│       ├── 05_trajectories_faceted.png
│       ├── 05_trend_correlations.png
│       ├── 06_boxplots_by_pws.png
│       ├── 06_pws_quadrant_scatter.png
│       ├── 06_pws_radar_chart.png
│       ├── 07_lpa_bic_comparison.png
│       ├── 07_lpa_entropy.png
│       ├── 07_lpa_profile_plot.png
│       ├── 07_pws_lpa_crosstab.png
│       ├── 08_knn_distance_plot.png
│       ├── 08_umap_lpa.png
│       ├── 08_umap_dbscan.png
│       ├── 08_umap_pws.png
│       ├── 08_umap_three_lenses.png
│       ├── 09_interaction_OC_T0.png
│       ├── 09_interaction_JE_T0.png
│       ├── 09_interaction_JAlt_T0.png
│       ├── 09_interaction_JP_T0.png
│       ├── 09_residual_plot.png
│       ├── 09_variable_importance.png
│       ├── 09_within_profile_coefs.png
│       ├── 10_ti_trajectory_by_pws.png
│       ├── 10_ti_trajectory_by_lpa.png
│       ├── 10_profile_transitions_alluvial.png
│       ├── 11_risk_score_distribution.png
│       ├── 11_risk_by_pws.png
│       ├── 11_risk_by_lpa.png
│       ├── 11_roc_curve.png
│       ├── 12_full_correlation_heatmap.png
│       ├── 12_pws_lpa_risk_combined.png
│       ├── 12_temporal_trajectories_enhanced.png
│       ├── 12_ti_spaghetti_by_pws.png
│       ├── 12_umap_risk_tier.png
│       └── 12_summary_dashboard.png
│
└── docs/
    └── plans/                                    # Analysis planning documents
```

## Requirements

### R Version

- R >= 4.0.0

### R Packages

All packages are automatically installed by `00_setup.R` if not already present.

| Category | Packages |
|:---|:---|
| **Data import & wrangling** | `readxl`, `openxlsx`, `tidyverse`, `janitor` |
| **Psychometrics & SEM** | `psych`, `lavaan`, `semPlot` |
| **LPA & Clustering** | `tidyLPA`, `mclust`, `dbscan`, `umap`, `factoextra` |
| **Missing data** | `mice`, `naniar` |
| **Regression & diagnostics** | `car`, `lmerTest`, `parameters`, `performance`, `broom` |
| **Visualization** | `corrplot`, `ggalluvial`, `patchwork`, `scales`, `ggrepel`, `RColorBrewer`, `viridis` |
| **Export** | `writexl` |
| **Model evaluation** | `pROC` (for AUC-ROC; loaded conditionally in script 11) |

### System

- Tested on macOS (Darwin 25.3.0) with R 4.x
- RStudio recommended (project file `lpa.Rproj` included)
- Approximately 2--5 minutes total runtime for the full pipeline

## Installation

1. **Clone or download** this repository:

   ```bash
   git clone <repository-url>
   cd lpa
   ```

2. **Open in RStudio** by double-clicking `lpa.Rproj`, or set the working directory:

   ```r
   setwd("/path/to/lpa")
   ```

3. **Update the project path** in `R/00_setup.R` (line 42):

   ```r
   proj_dir <- "/path/to/lpa"  # Change this to your local path
   ```

4. **Run setup** to install all dependencies:

   ```r
   source("R/00_setup.R")
   ```

   This will check for missing packages and install them from CRAN automatically.

5. **Ensure the data file** `Complete_Data_All_Categories_03Mar.xlsx` is in the project root directory.

## Usage

### Run the Full Pipeline

Scripts are designed to be run **sequentially** from 00 to 12. Each script reads the output of the previous script from `data/processed/`.

**In RStudio (recommended):**

```r
# Run each script in order:
source("R/00_setup.R")
source("R/01_data_import.R")
source("R/02_data_cleaning.R")
source("R/03_psychometrics.R")
source("R/04_compute_scores.R")
source("R/05_descriptives.R")
source("R/06_pws_segmentation.R")
source("R/07_lpa_analysis.R")
source("R/08_dbscan_hybrid.R")
source("R/09_regression.R")
source("R/10_longitudinal.R")
source("R/11_risk_scoring.R")
source("R/12_visualization.R")
```

**From the command line:**

```bash
for script in R/0{0,1,2,3,4,5,6,7,8,9}_*.R R/1{0,1,2}_*.R; do
  echo "Running $script..."
  Rscript "$script"
done
```

### Run Individual Scripts

You can re-run any script independently as long as its prerequisite `.rds` file exists in `data/processed/`. For example, to re-run only the LPA analysis:

```r
source("R/07_lpa_analysis.R")
# Requires: data/processed/06_pws_segmented.rds
# Produces: data/processed/07_lpa_assigned.rds
```

### Access Results

After running the full pipeline:

- **Full report:** `output/Flight_Risk_Analysis_Report.md`
- **Respondent-level output:** `output/tables/12_final_respondent_output.xlsx`
- **All figures:** `output/figures/`
- **All tables:** `output/tables/`

The respondent-level output Excel file contains one row per respondent with columns for all T0 construct scores, trend scores, PWS segment, LPA profile, DBSCAN cluster, flight risk score, risk tier, and anomaly flags.

## Analysis Pipeline

### 00 Setup

**`R/00_setup.R`**

Loads all required packages, defines project paths, sets the ggplot2 theme (`theme_flight`), and provides utility functions:

| Function | Purpose |
|:---|:---|
| `reverse_score(x, max_val)` | Reverse-scores Likert items (default 1--5 scale) |
| `compute_alpha(data, items)` | Computes Cronbach's alpha for a set of item columns |
| `construct_summary(data, var_name)` | Returns mean, SD, skewness, kurtosis for a construct |
| `plot_corr(cor_mat, title)` | Creates a formatted correlation plot |

### 01 Data Import

**`R/01_data_import.R`** | Reads: `Complete_Data_All_Categories_03Mar.xlsx` | Writes: `01_imported_data.rds`, `01_column_info.rds`

- Reads the entire Excel sheet without headers to handle the 3-row header structure
- Forward-fills sparse variable codes from Row 2 across T-6 and T0 columns
- Builds systematic column names: `{Construct}_{ItemNum}_{TimePoint}`
- Converts all item columns to numeric
- Detects 9 reverse-scored items via `(R)` markers in question text and applies reverse scoring
- Adds `respondent_id` column
- Verifies item counts per construct match expected values

### 02 Data Cleaning

**`R/02_data_cleaning.R`** | Reads: `01_imported_data.rds` | Writes: `02_cleaned_data.rds`

- Computes and visualizes missingness patterns by construct and time point
- Checks for out-of-range values (outside 1--5)
- Detects straight-line responding (zero variance across all items in a construct)
- Produces `02_missingness_by_construct.csv` and `02_missing_data_pattern.png`

### 03 Psychometrics

**`R/03_psychometrics.R`** | Reads: `02_cleaned_data.rds` | Writes: tables only

- **Cronbach's alpha** for all 10 constructs at all 3 time points (30 estimates)
- **Confirmatory Factor Analysis (CFA)** for each construct individually at T0 using MLR estimator with FIML for missing data
- **Full measurement model** (all constructs simultaneously)
- **Average Variance Extracted (AVE)** and **Composite Reliability (CR)**
- **Fornell-Larcker discriminant validity** check

Key outputs: `03_cronbach_alpha.csv`, `03_cfa_fit_indices.csv`, `03_ave_cr.csv`

### 04 Compute Scores

**`R/04_compute_scores.R`** | Reads: `02_cleaned_data.rds` | Writes: `04_construct_scores.rds`

- Computes construct-level mean scores at each time point (e.g., `JS_T0` = mean of `JS_1_T0` through `JS_5_T0`)
- Computes trend scores: `{Construct}_Trend = {Construct}_T0 - {Construct}_T12`
- Positive trend = increasing; negative trend = decreasing over the 12-month period

### 05 Descriptives

**`R/05_descriptives.R`** | Reads: `04_construct_scores.rds` | Writes: multiple tables and figures

- Descriptive statistics (mean, SD, skewness, kurtosis) for all constructs at all time points
- **Paired-samples t-tests** for temporal change (T-12 to T0) with Cohen's d effect sizes
- Correlation matrix at T0
- **Cross-lagged regression**: T-12 IVs predicting TI at T0, controlling for TI at T-12
- Temporal trajectory visualizations with confidence intervals

### 06 PWS Segmentation

**`R/06_pws_segmentation.R`** | Reads: `04_construct_scores.rds` | Writes: `06_pws_segmented.rds`

- **Median-split segmentation** on PS_T0 and PL_T0 to create four PWS quadrants
- Segment profile tables (mean scores on all constructs per segment)
- **One-way ANOVA** with eta-squared effect sizes for each construct by segment
- Radar chart, box plots, and quadrant scatter visualizations

### 07 LPA Analysis

**`R/07_lpa_analysis.R`** | Reads: `06_pws_segmented.rds` | Writes: `07_lpa_assigned.rds`, `07_lpa_model1.rds`, `07_lpa_model3.rds`

- Estimates LPA models with **2--7 profiles** under two variance structures:
  - Model 1: Equal variances, zero covariances (EEI)
  - Model 3: Varying variances, zero covariances (VVI) --- limited to 2--3 profiles due to convergence
- **Indicator variables**: JS_T0, OC_T0, JE_T0, JP_T0, JAlt_T0
- Model selection via BIC, entropy (>= 0.70 threshold), minimum class size (>= 5%), and BLRT
- Profile characterization with mean scores and labeled interpretations
- Classification certainty analysis (posterior probabilities)
- Validation via ANOVA of TI by profile
- **PWS x LPA cross-tabulation** with chi-square test

### 08 DBSCAN Hybrid

**`R/08_dbscan_hybrid.R`** | Reads: `07_lpa_assigned.rds` | Writes: `08_hybrid_clusters.rds`

- **UMAP** dimensionality reduction (5D -> 2D) for visualization
- **k-NN distance plot** for eps parameter selection
- **DBSCAN** with multiple eps values; selects optimal based on cluster count and noise percentage
- Cross-tabulation of DBSCAN clusters vs. LPA profiles
- Noise point analysis (atypical respondents flagged for HR review)
- Transitional state identification (respondents in mixed DBSCAN-LPA clusters)
- **Silhouette analysis** comparing LPA and DBSCAN solutions
- Triple UMAP visualization (colored by LPA, DBSCAN, and PWS)

### 09 Regression

**`R/09_regression.R`** | Reads: `08_hybrid_clusters.rds` | Writes: `09_full_regression_model.rds`

- **6-block hierarchical multiple regression** predicting TI at T0:
  1. Affective forces (JS, OC)
  2. + Contextual (JE)
  3. + Calculative (JAlt, JP)
  4. + PWS segment dummies
  5. + LPA profile dummies
  6. + Trend scores (JS, OC, JE, JP, JAlt)
- F-tests for each block addition
- Standardized coefficients (beta weights)
- VIF multicollinearity diagnostics
- Residual plots
- **Moderation analysis**: each IV x PWS segment interaction on TI, with interaction plots for significant effects
- **Within-profile regression**: separate TI ~ IVs models within each LPA profile to identify profile-specific risk drivers
- Variable importance visualization

### 10 Longitudinal

**`R/10_longitudinal.R`** | Reads: `08_hybrid_clusters.rds` | Writes: `10_growth_model_params.csv`

- **Unconditional latent growth curve model** for TI (intercept and slope across T-12, T-6, T0)
- **Conditional growth model** with T-12 IVs predicting intercept and trend scores predicting slope
- **PWS segment as growth predictor** (which segments show accelerating TI?)
- TI trajectory visualizations by PWS segment and LPA profile (mean trajectories + individual spaghetti plots)
- **Profile transition analysis**: LPA re-estimated at each time point; alluvial diagram of membership changes
- Stability analysis: do profile changers have higher TI than stable respondents?

### 11 Risk Scoring

**`R/11_risk_scoring.R`** | Reads: `08_hybrid_clusters.rds` | Writes: `11_risk_scored.rds`, `11_risk_model.rds`

- Defines **high TI** as top quartile (>= 75th percentile of TI_T0)
- **Logistic regression** predicting high TI from IVs, PWS segment, LPA profile, and trend scores
- Odds ratios with 95% confidence intervals
- Predicted probabilities scaled to **0--100 flight risk scores**
- **Risk tier stratification**: Low (0--29), Moderate (30--59), High (60--79), Critical (80--100)
- Confusion matrix, accuracy, precision, recall, F1 at 0.50 threshold
- **AUC-ROC** curve and metric
- Cross-tabulation of risk tiers by PWS segment and LPA profile
- Top 20 highest-risk respondents table

### 12 Visualization

**`R/12_visualization.R`** | Reads: `11_risk_scored.rds` | Writes: final figures and exports

- Full correlation heatmap (T0 scores + trends)
- **PWS x LPA x Risk combined visualization** (stacked bars by segment and profile)
- Enhanced temporal trajectory facets with 95% CI ribbons
- Individual TI spaghetti plots by PWS segment (sampled for readability)
- UMAP embedding colored by risk tier
- **Summary dashboard** (4-panel: risk distribution, PWS segments, mean TI by segment, LPA profiles)
- Intervention recommendation table export
- **Final respondent-level output** (CSV + XLSX) with all scores, segments, profiles, and risk tiers

## Key Findings

### Psychometric Quality

- Internal consistency excellent at T0 for most constructs (alphas: JS = .914, OC = .964, JE = .921, TI = .916, JAlt = .882)
- JP shows weak factor structure (CFA CFI = .533, AVE = .258) --- interpret JP results with caution
- OC-JE discriminant validity concern (latent *r* = .88)

### Temporal Dynamics

- Significant declines in OC (*d* = -0.47), JE (*d* = -0.31), JAlt (*d* = -0.38), PS (*d* = -0.37), IPC (*d* = -0.64), EPC (*d* = -0.98)
- Sharp increase in PL (*d* = +0.74) --- respondents increasingly prefer to leave
- TI and JS remain stable at population level, but significant individual variation exists

### PWS Segmentation

- ES: 280 (44.7%) | EL: 279 (44.6%) | RL: 52 (8.3%) | RS: 15 (2.4%)
- IPC shows largest segment differentiation (eta-squared = .494)
- TI differs significantly by segment but with small effect size (eta-squared = .036)

### LPA Profiles

- **3-profile solution** (Model 1, entropy = .876):
  - Profile 1 --- Disengaged-Anchored (28.3%): Low OC/JE, lowest JAlt
  - Profile 2 --- Committed-Embedded (29.6%): Highest OC (3.83) and JE (4.00)
  - Profile 3 --- Opportunity-Seeking (42.2%): Highest JAlt (3.22)
- Profiles differ strongly on TI (*F* = 68.32, *p* < 2e-16)
- Classification certainty: mean max posterior = 0.950

### Prediction

- Full hierarchical regression R-squared = .299 (every block significant)
- **JE Trend** is the most powerful predictor across all models
- Significant OC x PWS and JE x PWS moderation effects
- Logistic risk model AUC = **0.784**
- All High/Critical risk respondents are in LPA Profile 3

### Growth Curves

- Average TI slope is flat, but significant individual variation in trajectories
- RL segment shows significantly steeper TI growth (*p* = .036)
- Profile changers have significantly higher TI than stable respondents (*t* = -7.22, *p* < .0001)

## Output Reference

### Tables (23 files)

| File | Description |
|:---|:---|
| `02_missingness_by_construct.csv` | Missing data rates by construct and time point |
| `03_cronbach_alpha.csv` | Cronbach's alpha for all constructs at all time points |
| `03_cfa_fit_indices.csv` | CFA fit indices (chi-sq, CFI, TLI, RMSEA, SRMR) per construct |
| `03_ave_cr.csv` | Average Variance Extracted and Composite Reliability |
| `04_construct_scores_T0.csv` | Mean construct scores at T0 |
| `05_descriptive_stats.csv` | Full descriptive statistics (mean, SD, skew, kurtosis) |
| `05_temporal_change_tests.csv` | Paired t-tests for T-12 to T0 change with effect sizes |
| `05_correlation_matrix_T0.csv` | Inter-construct correlation matrix at T0 |
| `05_cross_lagged_effects.csv` | Cross-lagged regression coefficients |
| `06_pws_segment_profiles.csv` | Mean scores per PWS segment |
| `06_anova_by_pws_segment.csv` | ANOVA F-values and eta-squared by segment |
| `07_lpa_fit_indices.csv` | LPA model fit (BIC, AIC, entropy, BLRT) |
| `07_lpa_profile_means.csv` | Profile mean scores on indicator variables |
| `09_hierarchical_regression.csv` | R-squared and R-squared change by regression block |
| `09_standardized_betas.csv` | Standardized coefficients from full model |
| `09_moderation_results.csv` | IV x PWS interaction tests |
| `09_within_profile_regression.csv` | Regression coefficients within each LPA profile |
| `10_growth_model_params.csv` | Latent growth curve parameter estimates |
| `11_odds_ratios.csv` | Logistic regression odds ratios with 95% CI |
| `11_top_risk_respondents.csv` | Top 20 highest-risk respondents |
| `12_intervention_recommendations.csv` | Segment-specific retention recommendations |
| `12_final_respondent_output.csv` | Complete respondent-level output (CSV) |
| `12_final_respondent_output.xlsx` | Complete respondent-level output (Excel) |

### Figures (37 files)

| Stage | Key Figures |
|:---|:---|
| **Data Quality** | Missing data pattern |
| **Descriptives** | Score distributions, correlation heatmap, temporal trajectories, trend correlations |
| **PWS** | Quadrant scatter, boxplots by segment, radar chart |
| **LPA** | BIC comparison, entropy plot, profile plot, PWS x LPA crosstab |
| **DBSCAN** | k-NN distance plot, UMAP (3 lenses: LPA, DBSCAN, PWS) |
| **Regression** | Residual plot, variable importance, interaction plots (OC, JE, JAlt, JP), within-profile coefficients |
| **Longitudinal** | TI trajectories by PWS/LPA, profile transitions alluvial |
| **Risk** | Risk score distribution, risk by PWS/LPA, ROC curve |
| **Dashboard** | Summary dashboard, UMAP risk overlay, combined PWS x LPA x Risk, spaghetti plots |

### Processed Data (12 files)

Each `.rds` file in `data/processed/` represents a pipeline checkpoint. The key final outputs:

| File | Contents |
|:---|:---|
| `04_construct_scores.rds` | Construct means + trends (52 variables) |
| `07_lpa_assigned.rds` | Data + LPA profile assignments |
| `08_hybrid_clusters.rds` | Data + DBSCAN clusters + UMAP coordinates |
| `11_risk_scored.rds` | **Final dataset** with all scores, segments, profiles, risk tiers |

## Troubleshooting

### Common Issues

**"CRAN mirror not set" error during package installation**

The setup script specifies a CRAN mirror (`https://cloud.r-project.org`). If you still get this error, run in RStudio where the mirror chooser is available, or set it manually:

```r
options(repos = c(CRAN = "https://cloud.r-project.org"))
```

**LPA Model 3 convergence failure**

Model 3 (varying variances) commonly fails to converge with 4+ profiles. This is expected behavior --- the script wraps Model 3 estimation in `tryCatch` and falls back to Model 1 results. This does not affect the analysis.

**"object 'count' not found" or `dplyr::count` masking**

The `mclust` and `dbscan` packages mask `dplyr::count`. The scripts use `dplyr::count()` explicitly where needed. If you encounter issues, load packages in the order specified in `00_setup.R`.

**`slice_sample(n = min(50, n()))` error in script 12**

The `n()` function cannot be used inside `slice_sample`. The script uses `nrow(.)` instead. If you have an older version of the script, update line 131 of `12_visualization.R`.

**Large file sizes for LPA model objects**

`07_lpa_model1.rds` is ~680 KB because it stores the full mclust model objects for 2--7 profile solutions. This is normal and expected.

### Modifying the Analysis

**To change the number of LPA profiles:**

Edit the `estimate_profiles()` call in `07_lpa_analysis.R` (line 33):

```r
estimate_profiles(2:7, ...)  # Change range as needed
```

**To change the PWS segmentation method:**

Edit the median-split logic in `06_pws_segmentation.R`. Alternative approaches include tertile splits, k-means on PS/PL, or theoretically derived cutpoints.

**To change the risk tier boundaries:**

Edit the `case_when` in `11_risk_scoring.R` (lines 86--92):

```r
risk_tier = case_when(
  flight_risk_score < 30  ~ "Low",
  flight_risk_score < 60  ~ "Moderate",
  flight_risk_score < 80  ~ "High",
  flight_risk_score >= 80 ~ "Critical"
)
```

**To add new predictor variables:**

1. Add items to the construct definitions in `01_data_import.R`
2. Add score computation in `04_compute_scores.R`
3. Add the variable to the regression models in `09_regression.R` and `11_risk_scoring.R`

## References

- Hom, P. W., Mitchell, T. R., Lee, T. W., & Griffeth, R. W. (2012). Reviewing employee turnover: Focusing on proximal withdrawal states and an expanded criterion. *Psychological Bulletin, 138*(5), 831--858.
- Lee, T. W., & Mitchell, T. R. (1994). An alternative approach: The unfolding model of voluntary employee turnover. *Academy of Management Review, 19*(1), 51--89.
- Mitchell, T. R., Holtom, B. C., Lee, T. W., Sablynski, C. J., & Erez, M. (2001). Why people stay: Using job embeddedness to predict voluntary turnover. *Academy of Management Journal, 44*(6), 1102--1121.
- Morin, A. J. S., & Marsh, H. W. (2015). Disentangling shape from level effects in person-centered analyses. *Structural Equation Modeling, 22*(2), 288--304.
- Nylund, K. L., Asparouhov, T., & Muthen, B. O. (2007). Deciding on the number of classes in latent class analysis and growth mixture modeling. *Structural Equation Modeling, 14*(4), 535--569.
- Rubenstein, A. L., Eberly, M. B., Lee, T. W., & Mitchell, T. R. (2018). Surveying the forest: A meta-analysis, moderator investigation, and future-oriented discussion of the antecedents of voluntary employee turnover. *Personnel Psychology, 71*(1), 23--65.
- Tett, R. P., & Meyer, J. P. (1993). Job satisfaction, organizational commitment, turnover intention and turnover: Path analyses based on meta-analytic findings. *Personnel Psychology, 46*(2), 259--293.

## Author

**Amogh Warhadpande** | Independent Researcher

---

*Analysis pipeline developed March 2026. For the full empirical report, see `output/Flight_Risk_Analysis_Report.md`.*
