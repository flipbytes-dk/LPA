---
title: "Flight Risk Prediction: LPA + PWS Analysis in R"
type: feat
status: active
date: 2026-03-04
---

# Flight Risk Prediction: LPA + PWS Analysis in R

## Overview

Implement the full analytical pipeline described in the concept paper using R. The data consists of ~628 respondents who provided retrospective Likert-scale (1-5) responses at three time points (T-12, T-6, T0) across multiple constructs. The analysis combines Proximal Withdrawal States (PWS) forced segmentation with Latent Profile Analysis (LPA) to produce individualized flight risk profiles.

## Data Structure Summary

**Source:** `Complete_Data_All_Categories_03Mar.xlsx` (Sheet1: data, legend: PWS quadrant labels)

**230 columns** organized as:

| Construct | Code | Items | Columns per item | Computed cols |
|-----------|------|-------|-------------------|---------------|
| Job Satisfaction | JS_1 to JS_5 | 5 | 3 (T-12, T-6, T0) | JS_Avg, JS_Trend_Avg |
| Org Commitment | OC_1 to OC_18 | 18 | 3 | OC_Avg, OC_Trend_Avg |
| Job Embeddedness | JE_1 to JE_12 | 12 | 3 | JE_Avg, JE_Trend_Avg |
| Turnover Intention (DV) | TI_1 to TI_6 | 6 | 3 | TI_Avg, TI_Trend_Avg |
| Job Performance | JP_1 to JP_10 | 10 | 3 | JP_Avg, JP_Trend_Avg |
| Job Alternatives | JAlt_1 to JAlt_6 | 6 | 3 | JAlt_Avg, JAlt_Trend_Avg |
| Preference to Stay | PS_1 to PS_3 | 3 | 3 | PS_Avg, PS_Trend_Avg |
| Preference to Leave | PL_1 to PL_3 | 3 | 3 | PL_Avg, PL_Trend_Avg |
| Internal Perceived Control | IPC_1 to IPC_3 | 3 | 3 | IPC_Avg, IPC_Trend_Avg |
| External Perceived Control | EPC_1 to EPC_4 | 4 | 3 | EPC_Avg, EPC_Trend_Avg |

**Legend sheet:** ES (Enthusiastic Stayer), RS (Reluctant Stayer), RL (Reluctant Leaver), EL (Enthusiastic Leaver)

**Key notes:**
- Row 1 = full question text, Row 2 = variable codes, Row 3 = time labels (T-12/T-6/T0), Row 4+ = data
- Avg and Trend columns contain Excel formulas (need to be read with `data_only=TRUE` equivalent or recalculated in R)
- Some items are reverse-scored (marked with R in question text, e.g., JS_3, JS_4)

---

## Phase 1: Environment Setup & Data Import

### 1.1 R Package Installation

```r
# Core packages
install.packages(c(
  "readxl",        # Excel import
  "tidyverse",     # Data wrangling + ggplot2
  "janitor",       # Clean column names
  "psych",         # Psychometrics (alpha, describe, fa)
  "lavaan",        # CFA / SEM
  "semPlot",       # SEM visualization
  "tidyLPA",       # Latent Profile Analysis
  "mclust",        # Gaussian mixture models (LPA engine)
  "dbscan",        # DBSCAN clustering
  "umap",          # UMAP dimensionality reduction
  "corrplot",      # Correlation visualization
  "mice",          # Missing data imputation
  "naniar",        # Missing data visualization
  "parameters",    # Model parameters extraction
  "performance",   # Model fit indices
  "car",           # VIF, Levene's test
  "lmerTest",      # Mixed effects (if needed for longitudinal)
  "ggalluvial",    # Alluvial/Sankey for profile transitions
  "factoextra",    # Cluster visualization
  "writexl",       # Export results
  "openxlsx"       # Read Excel with formula evaluation
))
```

### 1.2 Data Import Strategy

```r
# Read with openxlsx to evaluate formulas (computed Avg/Trend columns)
library(openxlsx)
raw <- read.xlsx("Complete_Data_All_Categories_03Mar.xlsx",
                 sheet = "Sheet1", startRow = 3, colNames = TRUE)

# Also read legend
legend <- read.xlsx("Complete_Data_All_Categories_03Mar.xlsx", sheet = "legend")
```

**Tasks:**
- [ ] Import data starting from row 3 (time-point headers as column names)
- [ ] Programmatically reconstruct proper column names from Row 2 codes + Row 3 time labels (e.g., `JS_1_T12`, `JS_1_T6`, `JS_1_T0`)
- [ ] Verify computed columns (Avg, Trend) or recalculate in R
- [ ] Add respondent ID column
- [ ] Identify and handle reverse-scored items (JS_3, JS_4, and any OC/other items marked R)

### 1.3 Column Naming Convention

Create a systematic naming scheme:
```
{Construct}_{ItemNum}_{TimePoint}  → e.g., JS_1_T12, JS_1_T6, JS_1_T0
{Construct}_Avg                    → e.g., JS_Avg (mean across all items and time points)
{Construct}_Trend                  → e.g., JS_Trend (average T0 - T12 change)
```

---

## Phase 2: Data Cleaning & Validation

### 2.1 Missing Data Analysis

- [ ] Run `naniar::vis_miss()` for overall missingness pattern
- [ ] Check missingness by construct and time point
- [ ] Test MCAR using Little's MCAR test (`naniar::mcar_test()`)
- [ ] Decision: listwise deletion if <5% missing, MICE imputation if more
- [ ] Document missing data handling decision

### 2.2 Data Quality Checks

- [ ] Verify all values are in 1-5 range (Likert scale)
- [ ] Check for straight-lining (same response for all items) — flag respondents
- [ ] Check for impossible patterns (e.g., T0 data but no T-12 data)
- [ ] Descriptive statistics per construct per time point (`psych::describe()`)
- [ ] Distribution plots for each construct at T0

### 2.3 Reverse Scoring

- [ ] Identify all reverse-scored items from question text (R markers)
- [ ] Apply reverse scoring: `6 - x` for 1-5 Likert scale
- [ ] Verify scoring direction is consistent within each construct

---

## Phase 3: Psychometric Validation (Scale Reliability & Validity)

### 3.1 Internal Consistency (Cronbach's Alpha)

For each construct at each time point:
- [ ] Calculate Cronbach's alpha using `psych::alpha()`
- [ ] Report alpha, item-total correlations, alpha-if-item-deleted
- [ ] Threshold: alpha >= 0.70 acceptable, >= 0.80 good
- [ ] Create summary table of all alphas

### 3.2 Confirmatory Factor Analysis (CFA)

Using `lavaan`:
- [ ] Specify measurement model for each construct
- [ ] Run CFA at T0 (primary time point)
- [ ] Report fit indices: CFI (>0.90), TLI (>0.90), RMSEA (<0.08), SRMR (<0.08)
- [ ] Check factor loadings (>0.40 threshold)
- [ ] If poor fit: consider item removal or model respecification
- [ ] Test measurement invariance across time points if needed

### 3.3 Construct Validity

- [ ] Convergent validity: AVE > 0.50 for each construct
- [ ] Discriminant validity: Fornell-Larcker criterion (sqrt(AVE) > inter-construct correlations)
- [ ] Generate correlation matrix of construct-level scores
- [ ] VIF check for multicollinearity among IVs (`car::vif()`)

---

## Phase 4: Construct Score Computation

### 4.1 Compute Scale Scores

For each respondent, at each time point:
- [ ] Compute mean score per construct per time point (e.g., `JS_T0 = mean(JS_1_T0:JS_5_T0)`)
- [ ] Compute overall construct average across time (JS_Avg)
- [ ] Compute trend score: `(T0 - T12)` averaged across items within construct
- [ ] Validate against pre-computed Avg and Trend columns from Excel

### 4.2 Create Analysis-Ready Dataset

Final wide-format dataset with columns:
```
ID, JS_T12, JS_T6, JS_T0, JS_Avg, JS_Trend,
    OC_T12, OC_T6, OC_T0, OC_Avg, OC_Trend,
    JE_T12, JE_T6, JE_T0, JE_Avg, JE_Trend,
    TI_T12, TI_T6, TI_T0, TI_Avg, TI_Trend,  # DV
    JP_T12, JP_T6, JP_T0, JP_Avg, JP_Trend,
    JAlt_T12, JAlt_T6, JAlt_T0, JAlt_Avg, JAlt_Trend,
    PS_T12, PS_T6, PS_T0, PS_Avg, PS_Trend,
    PL_T12, PL_T6, PL_T0, PL_Avg, PL_Trend,
    IPC_T12, IPC_T6, IPC_T0, IPC_Avg, IPC_Trend,
    EPC_T12, EPC_T6, EPC_T0, EPC_Avg, EPC_Trend
```

---

## Phase 5: Descriptive & Correlational Analysis

### 5.1 Descriptive Statistics

- [ ] Mean, SD, skewness, kurtosis for all construct scores at each time point
- [ ] Paired comparisons across time (T-12 vs T-6 vs T0) — repeated measures ANOVA or Friedman test
- [ ] Effect sizes for temporal changes (Cohen's d)

### 5.2 Correlation Analysis

- [ ] Bivariate correlation matrix at T0 (Pearson for scale scores)
- [ ] Visualize with `corrplot::corrplot()`
- [ ] Correlation of IVs with DV (TI) at each time point
- [ ] Correlation of trend scores with T0 TI

### 5.3 Temporal Dynamics

- [ ] Plot mean construct trajectories from T-12 to T0 (line plots with CI)
- [ ] Identify constructs with significant temporal change
- [ ] Cross-lagged correlations: does JS_T12 predict TI_T0 controlling for TI_T12?

---

## Phase 6: PWS Forced Segmentation

### 6.1 Operationalizing PWS Quadrants

The four quadrants are defined by two dimensions:
- **Preference to Stay (PS)** vs **Preference to Leave (PL)** at T0
- Combined with behavioral indicators (IPC, EPC) and TI

Classification logic (using T0 scores):
```r
# Using median splits or theoretical cutpoints on PS and PL at T0
pws_segment <- case_when(
  PS_T0 >= 3.5 & PL_T0 < 3.0  ~ "Enthusiastic Stayer (ES)",
  PS_T0 < 3.0  & PL_T0 < 3.0  ~ "Reluctant Stayer (RS)",    # Low PS, low PL but stays
  PS_T0 < 3.0  & PL_T0 >= 3.0 ~ "Enthusiastic Leaver (EL)",  # Wants to leave
  PS_T0 >= 3.0 & PL_T0 >= 3.0 ~ "Reluctant Leaver (RL)",     # Wants to stay but pulled away
  TRUE ~ "Ambiguous"
)
```

**Refinement:** Also consider IPC (internal control facilitating staying) and EPC (external control undermining staying) to disambiguate:
- High IPC + classification above → stronger confidence
- High EPC may shift someone from ES toward RL

- [ ] Implement classification rules
- [ ] Cross-tabulate with legend data if legend provides pre-classified labels
- [ ] Report segment sizes and proportions
- [ ] Validate: Do segments differ significantly on TI? (ANOVA + post-hoc)
- [ ] Profile each segment: mean scores on all IVs

### 6.2 PWS Segment Profiling

- [ ] MANOVA or series of ANOVAs comparing segments on JS, OC, JE, JP, JAlt
- [ ] Effect sizes (eta-squared)
- [ ] Radar/spider plots showing each segment's IV profile
- [ ] Box plots of TI by PWS segment

---

## Phase 7: Latent Profile Analysis (LPA)

### 7.1 Variable Selection for LPA

Use T0 construct-level scores as LPA indicators:
```r
lpa_vars <- c("JS_T0", "OC_T0", "JE_T0", "JP_T0", "JAlt_T0")
# Note: TI excluded as it's the DV; PS/PL excluded as they're used for PWS
```

Alternative: include trend scores as additional indicators for a richer profile:
```r
lpa_vars_extended <- c("JS_T0", "OC_T0", "JE_T0", "JP_T0", "JAlt_T0",
                        "JS_Trend", "OC_Trend", "JE_Trend", "JP_Trend", "JAlt_Trend")
```

### 7.2 LPA Model Estimation

Using `tidyLPA`:
```r
library(tidyLPA)

# Estimate models with 2-8 profiles, multiple variance structures
lpa_results <- df %>%
  select(all_of(lpa_vars)) %>%
  scale() %>%                    # Standardize
  as.data.frame() %>%
  estimate_profiles(2:8,
    variances = c("equal", "varying"),
    covariances = c("zero", "varying"))
```

### 7.3 Model Selection Criteria

- [ ] Compare models on: BIC, AIC, entropy, BLRT (Bootstrap Likelihood Ratio Test)
- [ ] `compare_solutions()` from tidyLPA
- [ ] Select optimal number of profiles based on:
  - Lowest BIC
  - Entropy > 0.80
  - Significant BLRT
  - Each profile has >= 5% of sample (~30 respondents minimum)
  - Theoretical interpretability
- [ ] Create elbow plot / fit indices comparison table

### 7.4 Profile Characterization

- [ ] Extract profile means on each indicator variable
- [ ] Plot profile means (line plot or radar chart) — each line = one profile
- [ ] Name profiles based on their patterns (e.g., "Disengaged-Embedded", "High-Performer-at-Risk")
- [ ] Extract posterior probabilities for each respondent
- [ ] Classification certainty: report mean/min posterior probability of modal assignment

### 7.5 Profile Validation

- [ ] Compare profiles on TI (the DV not used in LPA) — ANOVA
- [ ] Compare profiles on PS, PL, IPC, EPC (external variables)
- [ ] Cross-tabulate LPA profiles with PWS segments — chi-square test
- [ ] Mosaic plot or alluvial diagram of PWS x LPA mapping
- [ ] Test profile stability across time points (if running LPA at each time point)

---

## Phase 8: DBSCAN Hybrid Clustering

### 8.1 Dimensionality Reduction

```r
library(umap)
library(dbscan)

# Standardize the same LPA indicator variables
scaled_data <- scale(df[, lpa_vars])

# UMAP for 2D embedding
umap_result <- umap(scaled_data, n_neighbors = 15, min_dist = 0.1)
```

### 8.2 DBSCAN Execution

- [ ] Use `dbscan::kNNdistplot()` to determine optimal `eps` parameter
- [ ] Run DBSCAN with selected eps and minPts
- [ ] Identify noise points (potential anomalies/emerging risk)
- [ ] Report number of clusters and noise points

### 8.3 Hybrid Comparison

- [ ] Plot UMAP embedding colored by: (a) LPA profile, (b) DBSCAN cluster, (c) PWS segment
- [ ] Cross-tabulate DBSCAN clusters with LPA profiles
- [ ] Flag respondents where LPA and DBSCAN disagree → "transitional state" indicator
- [ ] Analyze noise points: What are their IV/DV characteristics?
- [ ] Silhouette analysis for both LPA and DBSCAN solutions

---

## Phase 9: Regression & Predictive Modeling

### 9.1 Hierarchical Multiple Regression

Predict TI_T0 from IVs in blocks:

```r
# Block 1: Affective forces (JS, OC)
# Block 2: Add contextual forces (JE)
# Block 3: Add calculative forces (JAlt, JP)
# Block 4: Add PWS segment (dummy coded)
# Block 5: Add LPA profile membership probabilities
# Block 6: Add trend scores
```

- [ ] Report R-squared change at each block
- [ ] Check assumptions: normality, homoscedasticity, multicollinearity (VIF)
- [ ] Report standardized betas for final model

### 9.2 Moderation Analysis

Test if PWS segment moderates the IV→TI relationships:
```r
# Example: Does JS → TI relationship differ by PWS segment?
mod_model <- lm(TI_T0 ~ JS_T0 * PWS_Segment + OC_T0 + JE_T0 + JAlt_T0 + JP_T0, data = df)
```

- [ ] Test key interaction effects
- [ ] Simple slopes analysis for significant interactions
- [ ] Interaction plots

### 9.3 Within-Profile Regression

- [ ] Run separate regression models within each LPA profile
- [ ] Compare which IVs matter most for TI within each profile
- [ ] This reveals: "For Profile X, compensation (JAlt) drives TI; for Profile Y, embeddedness (JE) drives TI"

### 9.4 Structural Equation Modeling (Optional but Recommended)

```r
library(lavaan)
# Full SEM with measurement model + structural paths
# IV constructs → TI, moderated by PWS segment (multi-group SEM)
```

- [ ] Specify full measurement + structural model
- [ ] Multi-group SEM across PWS segments
- [ ] Report path coefficients, R-squared of TI, model fit

---

## Phase 10: Longitudinal Analysis

### 10.1 Latent Growth Curve Models (or Repeated Measures)

Since data is at 3 time points:
```r
# Growth model for TI trajectory
growth_model <- '
  intercept =~ 1*TI_T12 + 1*TI_T6 + 1*TI_T0
  slope =~ 0*TI_T12 + 1*TI_T6 + 2*TI_T0

  intercept ~ JS_T12 + OC_T12 + JE_T12
  slope ~ JS_Trend + OC_Trend + JE_Trend
'
fit <- growth(growth_model, data = df)
```

- [ ] Estimate growth curves for TI
- [ ] Predict TI intercept and slope from baseline IVs and trends
- [ ] Test whether PWS segment predicts TI trajectory

### 10.2 Profile Transition Analysis

If LPA is run at each time point:
- [ ] Cross-tabulate profile membership at T-12, T-6, T0
- [ ] Compute transition probabilities (who moves between profiles?)
- [ ] Alluvial/Sankey diagram of profile transitions
- [ ] Test: Do transitioning individuals have higher TI?

---

## Phase 11: Flight Risk Scoring

### 11.1 Composite Risk Score

Combine model outputs into a 0-100 flight risk score:
```r
# Logistic regression or ensemble approach
risk_model <- glm(high_TI ~ JS_T0 + OC_T0 + JE_T0 + JAlt_T0 + JP_T0 +
                    PWS_Segment + LPA_Profile + JS_Trend + OC_Trend,
                  family = binomial, data = df)

# Predicted probabilities → scale to 0-100
df$flight_risk_score <- predict(risk_model, type = "response") * 100
```

### 11.2 Risk Stratification

- [ ] Define risk tiers: Low (0-30), Moderate (30-60), High (60-80), Critical (80-100)
- [ ] Cross-tabulate risk tiers with PWS segments and LPA profiles
- [ ] Generate individual risk report combining: risk score + PWS segment + LPA profile + key drivers

---

## Phase 12: Visualization & Reporting

### 12.1 Key Visualizations to Produce

- [ ] **Correlation heatmap** of all constructs at T0
- [ ] **Temporal trajectory plots** (mean construct scores across T-12, T-6, T0)
- [ ] **PWS quadrant scatter plot** (PS vs PL at T0, colored by segment)
- [ ] **LPA profile plot** (standardized means across indicators per profile)
- [ ] **UMAP scatter** colored by LPA profile, PWS segment, and risk tier
- [ ] **Alluvial diagram** showing PWS x LPA x Risk tier flows
- [ ] **Radar/spider charts** per PWS segment showing IV means
- [ ] **SHAP-like variable importance** from regression (standardized betas)
- [ ] **Risk distribution histogram** with tier cutoffs

### 12.2 Reporting Outputs

- [ ] Summary table: Construct means, SDs, alphas by time point
- [ ] CFA fit indices table
- [ ] LPA model comparison table (BIC, AIC, entropy, BLRT)
- [ ] Regression results table (hierarchical blocks)
- [ ] PWS segment profile table
- [ ] LPA profile characterization table
- [ ] Cross-tabulation: PWS x LPA with chi-square

---

## R Script File Structure

```
/Users/dk2/Documents/lpa/
├── Complete_Data_All_Categories_03Mar.xlsx
├── Flight_Risk_Prediction_Concept_Paper.md
├── R/
│   ├── 00_setup.R              # Package loading, custom functions
│   ├── 01_data_import.R        # Excel import, column naming, reverse scoring
│   ├── 02_data_cleaning.R      # Missing data, quality checks, validation
│   ├── 03_psychometrics.R      # Alpha, CFA, construct validity
│   ├── 04_compute_scores.R     # Scale scores, trends, analysis dataset
│   ├── 05_descriptives.R       # Descriptive stats, correlations, temporal
│   ├── 06_pws_segmentation.R   # PWS quadrant classification & profiling
│   ├── 07_lpa_analysis.R       # LPA estimation, model selection, profiling
│   ├── 08_dbscan_hybrid.R      # DBSCAN, UMAP, hybrid comparison
│   ├── 09_regression.R         # Hierarchical regression, moderation, SEM
│   ├── 10_longitudinal.R       # Growth curves, profile transitions
│   ├── 11_risk_scoring.R       # Composite risk score, stratification
│   └── 12_visualization.R      # All plots and reporting tables
├── output/
│   ├── tables/                 # CSV/Excel output tables
│   ├── figures/                # PNG/PDF plots
│   └── reports/                # Summary reports
└── data/
    └── processed/              # Cleaned intermediate datasets (RDS)
```

---

## Execution Order & Dependencies

```
Phase 1 (Setup) → Phase 2 (Clean) → Phase 3 (Psychometrics) → Phase 4 (Scores)
                                                                      ↓
                                          ┌───────────────────────────┤
                                          ↓                           ↓
                                    Phase 5 (Descriptives)      Phase 6 (PWS)
                                          ↓                           ↓
                                    Phase 7 (LPA) ←───────────────────┤
                                          ↓
                                    Phase 8 (DBSCAN) ←── Phase 7 output
                                          ↓
                                    Phase 9 (Regression) ←── Phase 6 + 7 + 8
                                          ↓
                                    Phase 10 (Longitudinal)
                                          ↓
                                    Phase 11 (Risk Scoring) ←── All previous
                                          ↓
                                    Phase 12 (Visualization)
```

---

## Key R Packages by Phase

| Phase | Primary Packages |
|-------|-----------------|
| Import | `openxlsx`, `readxl`, `tidyverse` |
| Cleaning | `naniar`, `mice`, `janitor` |
| Psychometrics | `psych`, `lavaan`, `semPlot` |
| Descriptives | `psych`, `corrplot`, `ggplot2` |
| PWS | `dplyr`, `car`, `ggplot2` |
| LPA | `tidyLPA`, `mclust` |
| DBSCAN | `dbscan`, `umap`, `factoextra` |
| Regression | `car`, `lmerTest`, `lavaan` |
| Longitudinal | `lavaan` (growth models) |
| Visualization | `ggplot2`, `ggalluvial`, `corrplot`, `factoextra` |

## References

- Hom et al. (2012) — PWS theory
- tidyLPA documentation: `vignette("Introduction_to_tidyLPA")`
- mclust package for BIC-based model selection
- lavaan tutorials for CFA/SEM specification
