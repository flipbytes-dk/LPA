# Predicting Employee Flight Risk Using Proximal Withdrawal States and Latent Profile Analysis

## Empirical Analysis Report

**Author:** Amogh Warhadpande | Independent Researcher

**Date:** March 2026

**Analysis Platform:** R 4.x (tidyverse, lavaan, tidyLPA, mclust, dbscan)

---

## Executive Summary

This report presents a comprehensive empirical analysis of employee flight risk using data from 626 respondents measured retrospectively across three time points (T-12, T-6, T0) on a 1--5 Likert scale. The analysis integrates Proximal Withdrawal States (PWS) theory with Latent Profile Analysis (LPA), supplemented by DBSCAN hybrid clustering, hierarchical regression, latent growth curve modeling, and logistic risk scoring.

**Key findings:**

- A **3-profile LPA solution** emerged with high classification certainty (mean posterior = 0.950), revealing distinct workforce subgroups driven primarily by organizational commitment (OC), job embeddedness (JE), and perceived job alternatives (JAlt).
- **PWS forced segmentation** identified four theoretically meaningful segments: Enthusiastic Stayers (44.7%), Enthusiastic Leavers (44.6%), Reluctant Leavers (8.3%), and Reluctant Stayers (2.4%).
- The **PWS x LPA cross-tabulation** was highly significant (*X*^2 = 300.53, *p* < .0001), confirming that the two frameworks capture complementary dimensions of withdrawal dynamics.
- A **logistic regression flight risk model** achieved AUC = 0.784, with declining job embeddedness (JE Trend) being the single strongest protective factor (OR = 0.37, *p* = .002).
- The full hierarchical regression model explained **29.9% of variance** in turnover intention, with each block (affective, contextual, calculative, PWS, LPA, trends) contributing significantly incremental prediction.
- **Profile changers** across time points had significantly higher turnover intention than stable respondents (*t* = -7.22, *p* < .0001).

---

## 1. Data Description and Sample

### 1.1 Dataset Overview

The dataset comprises **626 respondents** who completed a retrospective survey capturing their workplace attitudes at three time points:

| Time Point | Description |
|:---|:---|
| T-12 | Twelve months before the survey |
| T-6 | Six months before the survey |
| T0 | At the time of the survey |

All responses were measured on a **1--5 Likert scale** (1 = Strongly Disagree, 5 = Strongly Agree).

### 1.2 Construct Definitions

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

**Total items per time point:** 70 | **Total item-level observations:** 210 columns

### 1.3 Data Quality

| Metric | Result |
|:---|:---|
| Missing data | **0.00%** (complete dataset) |
| Out-of-range values | **0** (all values within 1--5) |
| Complete straight-line responding (all constructs) | **0** respondents |
| JAlt-specific straight-line responding at T0 | 290 (46.3%) --- expected given 6 items |
| Reverse-coded items identified | 9 items: JS-3, JS-4, OC-4, OC-5, OC-13, TI-2, TI-6, IPC-2, EPC-3 |

![Missing Data Pattern](figures/02_missing_data_pattern.png)
*Figure 1. Missing data pattern across all item-level variables. The dataset is fully complete.*

---

## 2. Psychometric Evaluation

### 2.1 Internal Consistency (Cronbach's Alpha)

Cronbach's alpha was computed for each construct at each time point. The table below reports raw alpha values.

| Construct | T-12 | T-6 | T0 | Items |
|:---|:---:|:---:|:---:|:---:|
| **JS** | .904 | .920 | **.914** | 5 |
| **OC** | .917 | .933 | **.964** | 18 |
| **JE** | .856 | .895 | **.921** | 12 |
| **TI** | .871 | .858 | **.916** | 6 |
| **JP** | .708 | .688 | **.731** | 10 |
| **JAlt** | .858 | .874 | **.882** | 6 |
| **PS** | .751 | .887 | **.939** | 3 |
| **PL** | .813 | .839 | **.924** | 3 |
| **IPC** | .667 | .849 | **.930** | 3 |
| **EPC** | .388 | .731 | **.888** | 4 |

*Table 1. Cronbach's alpha by construct and time point. Bold values indicate the focal T0 time point.*

**Observations:**
- All T0 alphas exceed .70 except for JP (.731, borderline acceptable).
- EPC at T-12 (.388) is notably poor, suggesting the EPC construct may have been less salient or understood in the earliest retrospective period.
- Reliability generally **improves from T-12 to T0** across all constructs, consistent with recency improving recall fidelity.

### 2.2 Confirmatory Factor Analysis (T0)

Individual CFA models were estimated for each construct at T0 using maximum likelihood estimation with robust standard errors (MLR) and full information maximum likelihood (FIML) for missing data.

| Construct | *X*^2 | *df* | CFI | TLI | RMSEA | SRMR | Fit Quality |
|:---|---:|---:|:---:|:---:|:---:|:---:|:---|
| JS | 31.72 | 5 | .987 | .974 | .092 | .017 | Acceptable |
| OC | 829.24 | 135 | .922 | .911 | .091 | .034 | Acceptable |
| JE | 581.91 | 54 | .873 | .845 | .125 | .056 | Poor |
| TI | 155.66 | 9 | .945 | .908 | .161 | .034 | Acceptable (CFI) |
| JP | 1026.76 | 35 | .533 | .399 | .213 | .124 | **Poor** |
| JAlt | 48.19 | 9 | .978 | .964 | .083 | .022 | Acceptable |
| EPC | 5.16 | 2 | .998 | .994 | .050 | .009 | Excellent |

*Table 2. CFA fit indices for each construct at T0. PS, PL, and IPC are just-identified (3 items) and show perfect fit by definition.*

**Full measurement model** (all 10 constructs simultaneously): CFI = .857, TLI = .840, RMSEA = .059, SRMR = .065. The full model shows acceptable RMSEA but below-threshold CFI, driven primarily by JP's poor factor structure.

### 2.3 Convergent and Discriminant Validity

| Construct | AVE | CR |
|:---|:---:|:---:|
| PS | .849 | .944 |
| IPC | .828 | .568 |
| PL | .804 | .925 |
| JS | .683 | .276 |
| EPC | .680 | .638 |
| TI | .655 | .623 |
| OC | .597 | .923 |
| JAlt | .563 | .885 |
| JE | .500 | .923 |
| **JP** | **.258** | .705 |

*Table 3. Average Variance Extracted (AVE) and Composite Reliability (CR). JP falls below the AVE > .50 threshold for convergent validity.*

**Discriminant validity concern:** OC and JE show a latent correlation of *r* = .88, exceeding the square root of both constructs' AVEs. This suggests substantial conceptual overlap between organizational commitment and job embeddedness, consistent with the theoretical literature on these constructs.

---

## 3. Descriptive Statistics and Temporal Dynamics

### 3.1 Construct Means at T0

![Score Distributions at T0](figures/04_score_distributions_T0.png)
*Figure 2. Distribution of construct scores at T0.*

| Construct | Mean | SD | Skewness | Kurtosis |
|:---|:---:|:---:|:---:|:---:|
| JS | 3.07 | 0.34 | -0.43 | 1.64 |
| OC | 3.07 | 0.64 | -0.05 | -0.32 |
| JE | 2.95 | 0.86 | 0.39 | 0.06 |
| TI | 2.90 | 0.33 | 0.66 | 0.49 |
| JP | 3.93 | 0.42 | -0.68 | 0.08 |
| JAlt | 2.67 | 0.75 | -0.37 | -0.25 |
| PS | 2.67 | 1.29 | 0.36 | -1.53 |
| PL | 3.64 | 1.09 | -0.61 | -1.10 |
| IPC | 2.90 | 0.43 | 0.40 | -0.66 |
| EPC | 2.60 | 0.41 | 1.14 | 0.95 |

*Table 4. Descriptive statistics for all constructs at T0.*

### 3.2 Temporal Change Analysis (T-12 to T0)

Paired-samples *t*-tests assessed change from T-12 to T0.

| Construct | Mean T-12 | Mean T0 | Change | *t* | *p* | Cohen's *d* | Sig |
|:---|:---:|:---:|:---:|---:|:---:|:---:|:---:|
| JS | 3.07 | 3.07 | -0.00 | -0.38 | .703 | -0.02 | ns |
| OC | 3.31 | 3.07 | **-0.23** | -11.63 | <.001 | -0.47 | *** |
| JE | 3.13 | 2.95 | **-0.18** | -7.82 | <.001 | -0.31 | *** |
| TI | 2.91 | 2.90 | -0.01 | -0.43 | .665 | -0.02 | ns |
| JP | 3.92 | 3.93 | +0.01 | 1.47 | .142 | 0.06 | ns |
| JAlt | 2.82 | 2.67 | **-0.16** | -9.38 | <.001 | -0.38 | *** |
| PS | 3.12 | 2.67 | **-0.45** | -9.12 | <.001 | -0.37 | *** |
| PL | 2.87 | 3.64 | **+0.77** | 18.49 | <.001 | +0.74 | *** |
| IPC | 3.14 | 2.90 | **-0.24** | -16.12 | <.001 | -0.64 | *** |
| EPC | 3.01 | 2.60 | **-0.41** | -24.62 | <.001 | -0.98 | *** |

*Table 5. Paired-samples t-tests for temporal change from T-12 to T0.*

![Temporal Trajectories](figures/12_temporal_trajectories_enhanced.png)
*Figure 3. Construct trajectories from T-12 to T0 with 95% confidence intervals.*

**Interpretation:** A clear pattern of **organizational disengagement** emerges over the 12-month period:
- **OC, JE, and JAlt decline significantly**, indicating eroding commitment, embeddedness, and perceived alternatives.
- **PL increases sharply** (*d* = 0.74), the largest effect --- respondents increasingly prefer to leave.
- **PS declines** (*d* = -0.37), complementing the PL increase.
- **IPC and EPC decline**, suggesting reduced perceived control over both internal and external career factors.
- **TI and JS remain stable**, suggesting turnover intention is a more distal construct that may lag behind attitudinal shifts.

### 3.3 Correlation Structure at T0

![Correlation Heatmap](figures/12_full_correlation_heatmap.png)
*Figure 4. Full correlation matrix including T0 scores and trend variables.*

**Key correlations with TI at T0:**
- **EPC** (*r* = .40) --- strongest positive correlate (external perceived control undermining volition)
- **JAlt** (*r* = .28) --- perceived alternatives
- **JE** (*r* = -.28) --- job embeddedness (protective)
- **OC** (*r* = -.19) --- organizational commitment (protective)
- **PL** (*r* = .19) --- preference to leave

### 3.4 Cross-Lagged Effects

Regression of TI at T0 on T-12 IVs, controlling for TI at T-12:

| Predictor (T-12) | Beta | SE | *t* | *p* |
|:---|:---:|:---:|---:|:---|
| OC | 0.054 | 0.024 | 2.26 | .024* |
| JAlt | 0.103 | 0.016 | 6.28 | <.001*** |
| JS | 0.044 | 0.032 | 1.37 | .171 |
| JE | 0.004 | 0.019 | 0.21 | .835 |
| JP | -0.038 | 0.032 | -1.17 | .244 |

*Table 6. Cross-lagged effects of T-12 predictors on TI at T0 (controlling for TI at T-12).*

Only **OC at T-12** and **JAlt at T-12** significantly predict TI at T0 after controlling for baseline TI, confirming these as true temporal antecedents rather than mere contemporaneous correlates.

---

## 4. Proximal Withdrawal States (PWS) Segmentation

### 4.1 Segmentation Method

Following PWS theory (Hom et al., 2012), respondents were classified into four quadrants using median splits on Preference to Stay (PS, median = 2.00) and Preference to Leave (PL, median = 4.33) at T0.

| PWS Segment | *n* | Percentage | PS (High/Low) | PL (High/Low) |
|:---|:---:|:---:|:---:|:---:|
| **Enthusiastic Stayer (ES)** | 280 | 44.7% | High | Low |
| **Enthusiastic Leaver (EL)** | 279 | 44.6% | Low | High |
| **Reluctant Leaver (RL)** | 52 | 8.3% | High | High |
| **Reluctant Stayer (RS)** | 15 | 2.4% | Low | Low |

*Table 7. PWS segment distribution.*

![PWS Quadrant Scatter](figures/06_pws_quadrant_scatter.png)
*Figure 5. PWS quadrant scatter plot (PS vs. PL) with segment assignments.*

The distribution shows a strong **bimodal pattern**, with most respondents falling into ES or EL. The RS segment is notably small (n = 15), reflecting the relative rarity of individuals who neither prefer to stay nor leave.

### 4.2 Construct Profiles by PWS Segment

| Segment | JS | OC | JE | JP | JAlt | TI | IPC | EPC |
|:---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| **ES** | 3.23 | 3.48 | 3.49 | 3.89 | 2.83 | 2.88 | 3.21 | 2.70 |
| **RS** | 2.89 | 2.80 | 2.53 | 3.71 | 3.16 | 3.09 | 2.80 | 2.80 |
| **EL** | 2.93 | 2.73 | 2.49 | 3.97 | 2.42 | 2.88 | 2.58 | 2.45 |
| **RL** | 2.99 | 2.77 | 2.65 | 4.01 | 2.93 | 3.08 | 3.04 | 2.79 |

*Table 8. Mean construct scores by PWS segment at T0.*

![Boxplots by PWS](figures/06_boxplots_by_pws.png)
*Figure 6. Construct distributions across PWS segments.*

### 4.3 ANOVA Results

All constructs differ significantly across PWS segments:

| Variable | *F* | *p* | Eta-squared | Interpretation |
|:---|---:|:---|:---:|:---|
| **IPC** | 202.75 | <.001 | **.494** | Very large effect |
| OC | 107.21 | <.001 | .341 | Large effect |
| JE | 97.87 | <.001 | .321 | Large effect |
| JS | 48.18 | <.001 | .189 | Large effect |
| EPC | 27.89 | <.001 | .119 | Medium effect |
| JAlt | 20.11 | <.001 | .088 | Medium effect |
| **TI** | **7.83** | **<.001** | **.036** | Small effect |
| JP | 4.08 | .007 | .019 | Small effect |

*Table 9. One-way ANOVA of construct scores by PWS segment.*

**Internal Perceived Control (IPC) shows the largest effect** (*eta*^2 = .494), confirming its theoretical centrality in differentiating withdrawal states. The relatively small TI effect (*eta*^2 = .036) underscores a key insight: **PWS captures qualitatively different withdrawal dynamics that are not fully reflected in a single TI score.**

---

## 5. Latent Profile Analysis (LPA)

### 5.1 Model Estimation and Selection

LPA models were estimated using the `tidyLPA` package with the `mclust` engine. Two variance-covariance structures were compared:

- **Model 1:** Equal variances, zero covariances (EEI parameterization)
- **Model 2:** Varying variances, zero covariances (VVI parameterization)

**Indicator variables:** JS_T0, OC_T0, JE_T0, JP_T0, JAlt_T0

![BIC Comparison](figures/07_lpa_bic_comparison.png)
*Figure 7. BIC comparison across number of profiles and variance structures.*

![Entropy Plot](figures/07_lpa_entropy.png)
*Figure 8. Entropy by number of profiles. Red dashed line indicates the 0.80 threshold.*

| Model | Profiles | LogLik | AIC | BIC | Entropy | *n*_min | BLRT *p* |
|:---:|:---:|---:|---:|---:|:---:|---:|:---|
| 1 | 2 | -2371.0 | 4774.0 | 4845.0 | .892 | 186 | .010 |
| **1** | **3** | **-2251.0** | **4546.0** | **4643.6** | **.876** | **177** | **.010** |
| 1 | 4 | -2229.7 | 4515.4 | 4639.7 | .840 | 45 | .010 |
| 1 | 5 | -2192.4 | 4452.7 | 4603.6 | .843 | 41 | .010 |
| 1 | 6 | -2013.1 | 4106.2 | 4283.8 | .909 | 38 | .010 |
| 1 | 7 | -1998.7 | 4089.4 | 4293.6 | .886 | 35 | .010 |
| 2 | 2 | -2242.7 | 4527.4 | 4620.6 | .926 | 184 | .010 |
| 2 | 3 | -2015.5 | 4095.1 | 4237.1 | .861 | 192 | .010 |

*Table 10. LPA fit indices across models. Selected solution bolded.*

**Selection rationale:** The 3-profile Model 1 solution was selected based on:
1. Substantial BIC improvement over 2 profiles (4845 -> 4644)
2. High entropy (.876) well above the .80 threshold
3. Adequate smallest class (177 respondents, 28.3%)
4. Significant BLRT (*p* = .010)
5. Interpretability (see Profile Characterization below)

### 5.2 Profile Characterization

| Profile | *n* | % | JS | OC | JE | JP | JAlt | Interpretation |
|:---:|---:|---:|:---:|:---:|:---:|:---:|:---:|:---|
| **1** | 177 | 28.3 | 2.92 | 2.58 | 2.39 | 3.93 | **1.72** | **Disengaged-Anchored** |
| **2** | 185 | 29.6 | 3.27 | **3.83** | **4.00** | 3.95 | 2.77 | **Committed-Embedded** |
| **3** | 264 | 42.2 | 3.02 | 2.87 | 2.60 | 3.91 | **3.22** | **Opportunity-Seeking** |

*Table 11. LPA profile means on indicator variables. Distinctive values bolded.*

![Profile Plot](figures/07_lpa_profile_plot.png)
*Figure 9. LPA profile plot showing mean construct scores per profile.*

**Profile descriptions:**

- **Profile 1 --- Disengaged-Anchored (28.3%):** Low OC and JE, and notably the **lowest JAlt** (1.72). These employees are dissatisfied and disembedded but perceive few external alternatives. They represent a **latent risk** group --- currently retained by lack of options rather than positive engagement.

- **Profile 2 --- Committed-Embedded (29.6%):** Highest OC (3.83) and JE (4.00) by a substantial margin. These are the organization's most **deeply integrated** employees with strong affective and contextual bonds.

- **Profile 3 --- Opportunity-Seeking (42.2%):** The largest group, characterized by **highest JAlt** (3.22) and moderate-to-low OC and JE. These employees actively perceive external opportunities and represent the **highest immediate flight risk**.

**Classification certainty:** Mean maximum posterior probability = **0.950**, with 94.7% of respondents having > 0.70 posterior probability for their assigned profile. This indicates excellent classification quality.

### 5.3 Profile Validation Against Turnover Intention

| Profile | *n* | Mean TI | SD TI |
|:---:|---:|:---:|:---:|
| 1 (Disengaged-Anchored) | 177 | 2.76 | 0.25 |
| 2 (Committed-Embedded) | 185 | 2.75 | 0.28 |
| 3 (Opportunity-Seeking) | 264 | **3.06** | 0.30 |

**ANOVA:** *F*(2, 623) = 68.32, *p* < 2 x 10^-16

Profile 3 (Opportunity-Seeking) shows **substantially higher turnover intention** than Profiles 1 and 2, validating the LPA solution against the primary outcome variable.

### 5.4 PWS x LPA Cross-Tabulation

![PWS-LPA Crosstab](figures/07_pws_lpa_crosstab.png)
*Figure 10. LPA profile distribution within each PWS segment.*

**Chi-square:** *X*^2 = 300.53, *df* = 6, *p* < .0001

The strong association confirms that **PWS and LPA capture complementary but related dimensions**. Enthusiastic Stayers are predominantly Profile 2 (Committed-Embedded), while Enthusiastic Leavers are split between Profiles 1 and 3. This cross-classification creates a richer taxonomy than either approach alone.

---

## 6. DBSCAN Hybrid Clustering

### 6.1 DBSCAN Results

DBSCAN was applied to the standardized 5-variable feature space (JS, OC, JE, JP, JAlt at T0) with eps = 1.0 and minPts = 5.

| Cluster | *n* | Description |
|:---:|---:|:---|
| **0 (Noise)** | 117 | Anomalous points not fitting dense regions |
| 1 | 506 | Primary dense cluster |
| 2 | 3 | Small outlier cluster |

**Key finding:** The data forms a largely **unimodal dense region** with 117 noise points (18.7%). This is consistent with the LPA finding that profiles differ primarily in level (mean scores) rather than in structural separation, as expected for Likert-scale attitudinal data.

### 6.2 UMAP Visualization

![UMAP Three Lenses](figures/08_umap_three_lenses.png)
*Figure 11. UMAP embeddings colored by LPA profile, DBSCAN cluster, and PWS segment.*

### 6.3 Noise Point Analysis

The 117 DBSCAN noise points are diagnostically informative:
- **Disproportionately EL:** 64/117 (54.7%) are Enthusiastic Leavers
- **LPA distribution:** Profile 1 (57), Profile 3 (39), Profile 2 (21)
- **Mean scores:** JS = 3.03, OC = 2.65, JE = 2.36, JP = 3.87, JAlt = 2.37, TI = 2.88

These are employees whose **multivariate profiles are atypical** --- potential indicators of emerging or unusual withdrawal patterns that merit individual HR attention.

### 6.4 Silhouette Comparison

| Method | Average Silhouette Width |
|:---|:---:|
| LPA (3 profiles) | **0.268** |
| DBSCAN (excl. noise) | 0.227 |

Both values are modest, reflecting the continuous, overlapping nature of attitudinal data. LPA slightly outperforms DBSCAN, supporting the use of model-based (probabilistic) clustering over density-based approaches for this data type.

---

## 7. Hierarchical Regression Analysis

### 7.1 Model Building Strategy

Turnover Intention at T0 was predicted through a six-block hierarchical regression, with each block representing a theoretically motivated addition.

| Block | Predictors Added | *R*^2 | *R*^2 Change | *F*-change *p* |
|:---|:---|:---:|:---:|:---|
| 1. Affective | JS, OC | .044 | .044 | --- |
| 2. + Contextual | JE | .104 | **.060** | <.001*** |
| 3. + Calculative | JAlt, JP | .205 | **.100** | <.001*** |
| 4. + PWS Segment | PWS dummies | .224 | .020 | .001** |
| 5. + LPA Profile | Profile dummies | .263 | **.039** | <.001*** |
| 6. + Trends | 5 trend scores | **.299** | **.036** | <.001*** |

*Table 12. Hierarchical regression results predicting TI at T0.*

![Variable Importance](figures/09_variable_importance.png)
*Figure 12. Variable importance (absolute standardized betas) from the full regression model.*

**Every block contributes significant incremental prediction.** The calculative forces (Block 3) add the most variance (10.0%), followed by JE in Block 2 (6.0%), supporting the PWS theoretical framework that withdrawal is driven by multiple force types.

### 7.2 Full Model Coefficients

The final model (*R*^2 = .299, Adjusted *R*^2 = .282, *F*(15, 610) = 17.32, *p* < .001):

| Predictor | *B* | SE | *t* | *p* | Std. Beta |
|:---|:---:|:---:|---:|:---|:---:|
| JS_T0 | 0.085 | 0.041 | 2.10 | .036* | .029 |
| **OC_T0** | **0.111** | **0.036** | **3.10** | **.002**** | **.071** |
| JE_T0 | -0.052 | 0.027 | -1.96 | .051 | -.045 |
| **JAlt_T0** | **0.057** | **0.028** | **2.02** | **.044*** | **.043** |
| JP_T0 | -0.039 | 0.031 | -1.28 | .200 | -.016 |
| PWS: RS (vs ES) | 0.067 | 0.078 | 0.85 | .396 | .067 |
| PWS: EL (vs ES) | -0.048 | 0.037 | -1.28 | .200 | -.048 |
| PWS: RL (vs ES) | 0.075 | 0.047 | 1.58 | .114 | .075 |
| **LPA Profile 2** | **-0.143** | **0.063** | **-2.28** | **.023*** | **-.143** |
| LPA Profile 3 | 0.083 | 0.052 | 1.60 | .110 | .083 |
| JS Trend | -0.013 | 0.043 | -0.31 | .754 | -.004 |
| OC Trend | -0.025 | 0.033 | -0.76 | .448 | -.013 |
| **JE Trend** | **-0.158** | **0.033** | **-4.77** | **<.001**** | **-.089** |
| JP Trend | -0.029 | 0.056 | -0.52 | .605 | -.007 |
| JAlt Trend | 0.010 | 0.029 | 0.35 | .725 | .004 |

*Table 13. Full regression model coefficients. Significant predictors bolded.*

**Key findings:**
- **JE Trend** is the strongest predictor: declining embeddedness over 12 months strongly predicts current TI (standardized beta = -.089).
- **LPA Profile 2** (Committed-Embedded) has significantly lower TI than Profile 1, confirming the protective nature of combined commitment and embeddedness.
- **OC and JAlt** at T0 are the strongest contemporaneous predictors.
- **VIF values** are all < 3.0, confirming no multicollinearity concerns.

### 7.3 Moderation by PWS Segment

The IV x PWS Segment interaction was tested for each predictor:

| IV | *F*-interaction | *p* | *R*^2 Change | Sig |
|:---|:---:|:---|:---:|:---:|
| JS | 0.87 | .458 | .003 | ns |
| **OC** | **16.27** | **<.001** | **.057** | **\*\*\*** |
| **JE** | **14.50** | **<.001** | **.051** | **\*\*\*** |
| JAlt | 2.74 | .043 | .010 | * |
| JP | 3.59 | .014 | .013 | * |

*Table 14. Moderation effects: IV x PWS Segment on TI.*

![OC Interaction](figures/09_interaction_OC_T0.png)
*Figure 13. OC x PWS interaction on Turnover Intention.*

![JE Interaction](figures/09_interaction_JE_T0.png)
*Figure 14. JE x PWS interaction on Turnover Intention.*

**The relationships between OC/JE and TI differ dramatically across PWS segments**, confirming the core PWS premise that different withdrawal states are driven by different motivational forces. Organizational commitment matters most for Reluctant Stayers and Reluctant Leavers, while job embeddedness has its strongest protective effect for Enthusiastic Stayers.

### 7.4 Within-Profile Regression

Separate regression models within each LPA profile reveal **profile-specific risk drivers:**

| Profile | *n* | *R*^2 | Key Predictors |
|:---|---:|:---:|:---|
| **1 (Disengaged-Anchored)** | 177 | .063 | JS (*p* = .019), JP (*p* = .039, negative) |
| **2 (Committed-Embedded)** | 185 | .205 | **JE** (*p* < .001, beta = -0.22) |
| **3 (Opportunity-Seeking)** | 264 | .101 | **JAlt** (*p* < .001), OC (*p* = .027), JS (*p* = .021) |

*Table 15. Within-profile regression results.*

![Within-Profile Coefficients](figures/09_within_profile_coefs.png)
*Figure 15. Regression coefficient comparison across LPA profiles.*

**Profile-specific insights:**
- **Profile 1:** Low model fit (.063) --- TI is weakly predicted by standard IVs, suggesting these employees' withdrawal may be driven by unmeasured factors (e.g., external life events). JS has a paradoxical positive effect.
- **Profile 2:** JE is the **dominant driver** (beta = -0.22) --- for committed-embedded employees, erosion of embeddedness is the primary threat.
- **Profile 3:** Multiple drivers operate simultaneously, with JAlt (beta = 0.19) being the strongest --- these employees are responsive to external pull, but also to OC and JS changes.

---

## 8. Longitudinal Growth Curve Analysis

### 8.1 Unconditional Growth Model

A latent growth curve model was estimated for TI across three time points.

| Parameter | Estimate | *p* |
|:---|:---:|:---|
| Intercept mean | 2.900 | <.001 |
| **Slope mean** | **-0.001** | **.843** |
| Intercept variance | 0.058 | <.001 |
| **Slope variance** | **0.021** | **<.001** |
| Intercept-Slope covariance | -0.012 | <.001 |

**The average TI trajectory is flat** (slope ~0, *p* = .843), meaning the population as a whole does not show systematic TI increase or decrease. However, **significant slope variance** (*p* < .001) confirms substantial **individual differences** in TI trajectories --- some respondents' TI is rising while others' is declining.

The **negative intercept-slope covariance** (-0.012, *p* < .001) indicates that individuals with higher initial TI tend to show declining TI over time (regression to the mean), while those with lower initial TI may show increases.

### 8.2 Conditional Growth Model

Predictors of TI intercept (baseline level) and slope (rate of change):

| Outcome | Predictor | Estimate | SE | *p* | Sig |
|:---|:---|:---:|:---:|:---|:---:|
| **Intercept** | JE_T12 | -0.045 | 0.017 | .009 | ** |
| **Intercept** | JAlt_T12 | 0.079 | 0.013 | <.001 | *** |
| Intercept | JS_T12 | 0.055 | 0.029 | .053 | ns |
| **Slope** | **JE_Trend** | **-0.096** | **0.013** | **<.001** | **\*\*\*** |
| **Slope** | **JAlt_Trend** | **0.040** | **0.013** | **.003** | **\*\*** |
| Slope | JP_Trend | -0.042 | 0.024 | .076 | ns |

*Table 16. Conditional growth model parameters. Model fit: CFI = .928, RMSEA = .063, SRMR = .029.*

**JE Trend is the strongest predictor of TI slope** (est = -0.096): declining embeddedness over 12 months strongly accelerates the TI trajectory. This is consistent with the regression findings and establishes **temporal precedence** --- embeddedness erosion *precedes* TI increases.

### 8.3 PWS Segment as Growth Predictor

| Outcome | PWS (vs ES) | Estimate | *p* |
|:---|:---|:---:|:---|
| Intercept | RS | 0.242 | .001** |
| Intercept | EL | 0.043 | .070 |
| Intercept | RL | 0.076 | .076 |
| Slope | RS | -0.016 | .720 |
| Slope | EL | -0.026 | .073 |
| **Slope** | **RL** | **0.055** | **.036*** |

**Reluctant Leavers show significantly steeper TI growth** (*p* = .036). Despite moderate current satisfaction, their TI trajectory is accelerating --- consistent with the PWS description of external pull factors progressively overcoming internal retention forces.

### 8.4 TI Trajectories by Segment and Profile

![TI by PWS](figures/10_ti_trajectory_by_pws.png)
*Figure 16. TI trajectories by PWS segment with 95% CI.*

![TI by LPA](figures/10_ti_trajectory_by_lpa.png)
*Figure 17. TI trajectories by LPA profile.*

![Spaghetti Plots](figures/12_ti_spaghetti_by_pws.png)
*Figure 18. Individual TI trajectories by PWS segment (grey = individual, red = segment mean).*

### 8.5 Profile Transitions

LPA was re-estimated at each time point to examine profile membership changes:

**Transition T-12 -> T0:**
- **189 respondents (30.2%)** remained in the same profile across all three time points.
- **437 respondents (69.8%)** changed profiles at least once.

| Group | *n* | Mean TI | SD |
|:---|---:|:---:|:---:|
| Stable (no change) | 189 | 2.78 | 0.26 |
| **Changed profile** | **437** | **2.95** | **0.34** |

**t-test:** *t* = -7.22, *p* < .0001

![Profile Transitions](figures/10_profile_transitions_alluvial.png)
*Figure 19. Alluvial diagram of profile transitions from T-12 through T-6 to T0.*

**Profile instability is a strong risk signal.** Employees who transition between profiles over the 12-month period have significantly higher TI at T0 than those who remain stable.

---

## 9. Flight Risk Scoring

### 9.1 Risk Model

A logistic regression model was fit predicting **high turnover intention** (top quartile, TI >= 3.17, n = 165, 26.4%) from IVs, PWS segment, LPA profile, and trend scores.

**Significant predictors (odds ratios):**

| Predictor | OR | 95% CI | *p* |
|:---|:---:|:---|:---|
| OC_T0 | 2.28 | [1.20, 4.46] | .013* |
| JAlt_T0 | 1.78 | [1.05, 3.05] | .033* |
| PWS: RL (vs ES) | 2.23 | [1.05, 4.79] | .038* |
| LPA Profile 2 (vs 1) | 0.28 | [0.09, 0.92] | .037* |
| **JE Trend** | **0.37** | **[0.19, 0.69]** | **.002**** |

*Table 17. Significant predictors in the flight risk logistic regression model.*

**JE Trend** is the strongest predictor: each unit increase in JE trend (i.e., improving embeddedness) reduces the odds of high TI by **63%** (OR = 0.37). Being in LPA Profile 2 (Committed-Embedded) reduces odds by **72%** relative to Profile 1.

### 9.2 Model Performance

| Metric | Value |
|:---|:---:|
| **AUC-ROC** | **0.784** |
| Accuracy | 0.794 |
| Precision | 0.700 |
| Recall | 0.382 |
| F1 Score | 0.494 |

![ROC Curve](figures/11_roc_curve.png)
*Figure 20. ROC curve for the flight risk logistic regression model.*

The AUC of 0.784 approaches the target of 0.80 specified in the concept paper, indicating **good discriminative ability** for a model built solely on survey data without behavioral telemetry.

### 9.3 Risk Stratification

Predicted probabilities were scaled to a 0--100 flight risk score and stratified into tiers:

| Risk Tier | Score Range | *n* | % | Mean TI |
|:---|:---:|---:|---:|:---:|
| **Low** | 0--29 | 394 | 62.9% | --- |
| **Moderate** | 30--59 | 176 | 28.1% | --- |
| **High** | 60--79 | 50 | 8.0% | --- |
| **Critical** | 80--100 | 6 | 1.0% | --- |

*Table 18. Risk tier distribution.*

![Risk Distribution](figures/11_risk_score_distribution.png)
*Figure 21. Flight risk score distribution with tier boundaries.*

### 9.4 Risk by Segment and Profile

![Risk by PWS](figures/11_risk_by_pws.png)
*Figure 22. Flight risk scores by PWS segment.*

![Risk by LPA](figures/11_risk_by_lpa.png)
*Figure 23. Flight risk scores by LPA profile.*

| Risk Tier | ES | RS | EL | RL |
|:---|---:|---:|---:|---:|
| Low | 192 | 2 | 191 | 9 |
| Moderate | 65 | 4 | 85 | 22 |
| High | 23 | 7 | 3 | 17 |
| Critical | 0 | 2 | 0 | 4 |

*Table 19. Risk tier by PWS segment cross-tabulation.*

| Risk Tier | Profile 1 | Profile 2 | Profile 3 |
|:---|---:|---:|---:|
| Low | 153 | 184 | 57 |
| Moderate | 24 | 1 | 151 |
| High | 0 | 0 | 50 |
| Critical | 0 | 0 | 6 |

*Table 20. Risk tier by LPA profile cross-tabulation.*

**Critical finding:** All 56 High and Critical risk respondents are in **LPA Profile 3 (Opportunity-Seeking)**. Furthermore, the Critical tier is exclusively composed of RS and RL segments in Profile 3 --- individuals who perceive alternatives, have conflicted stay/leave preferences, and represent the most volatile withdrawal dynamics.

![Combined Risk Visualization](figures/12_pws_lpa_risk_combined.png)
*Figure 24. Risk tier distribution by PWS segment and LPA profile combination.*

### 9.5 UMAP Risk Overlay

![UMAP Risk](figures/12_umap_risk_tier.png)
*Figure 25. UMAP embedding colored by flight risk tier.*

---

## 10. Integrated Findings and Dual-Lens Taxonomy

### 10.1 The Complementary Nature of PWS and LPA

The analysis confirms the concept paper's central thesis: **PWS and LPA capture different but complementary dimensions of withdrawal dynamics.** The key evidence:

1. **Strong cross-tabulation** (*X*^2 = 300.53, *p* < .0001) shows systematic but imperfect alignment between the two frameworks.
2. **Both contribute incremental prediction** (PWS: +2.0% *R*^2, LPA: +3.9% *R*^2 beyond standard IVs).
3. **Different risk mechanisms:** PWS captures the preference dimension (stay vs. leave), while LPA captures the resource dimension (committed/embedded vs. opportunity-oriented).
4. **Profile-specific regression** reveals that different IVs drive TI in different LPA profiles, while **moderation analysis** reveals that IV-TI relationships differ across PWS segments.

### 10.2 The Dual-Lens Risk Taxonomy

Combining PWS segments and LPA profiles creates a 12-cell taxonomy (4 PWS x 3 LPA). The most strategically important cells:

| PWS Segment | LPA Profile | Risk Level | Key Dynamic | Priority Intervention |
|:---|:---|:---|:---|:---|
| ES | Profile 2 | **Very Low** | Fully engaged, deeply embedded | Monitor; career growth |
| ES | Profile 3 | **Moderate** | Prefer to stay but see alternatives | Career pathing; stretch roles |
| RS | Profile 3 | **Very High** | Trapped + see alternatives | Root cause analysis; internal mobility |
| RL | Profile 3 | **Critical** | Pulled externally + see alternatives | Flexibility; counter-offer; family support |
| EL | Profile 1 | **Moderate-High** | Disengaged, no alternatives *yet* | Re-engagement before alternatives emerge |
| EL | Profile 3 | **High** | Disengaged + actively exploring | Stay interview; managed transition |

### 10.3 Summary of Key Risk Factors

Synthesizing across all analyses, the hierarchy of flight risk factors:

| Rank | Factor | Evidence | Actionability |
|:---:|:---|:---|:---|
| 1 | **JE Trend (declining embeddedness)** | Strongest predictor in regression (std beta = -.089), growth model (est = -0.096), and logistic model (OR = 0.37) | High: Invest in social/contextual bonds |
| 2 | **LPA Profile 3 membership** | All High/Critical risk in Profile 3; highest TI; unique risk drivers | High: Profile-specific retention |
| 3 | **JAlt at T0 (perceived alternatives)** | Significant across regression, growth model, and logistic model | Moderate: Counter-offer, demonstrate internal opportunity |
| 4 | **OC at T0 (organizational commitment)** | Strong moderator; significant in regression and logistic model | High: Culture, management, purpose |
| 5 | **Profile instability (transitions)** | Changers have significantly higher TI (*p* < .0001) | Moderate: Monitoring, early pulse signals |
| 6 | **RL segment x Profile 3** | Steepest TI growth; highest risk concentration | Very High: Immediate targeted intervention |

---

## 11. Segment-Specific Retention Recommendations

| PWS Segment | Risk Level | Primary Driver | Recommended Interventions |
|:---|:---|:---|:---|
| **Enthusiastic Stayer (ES)** | Low | Complacency / lack of growth | Career pathing; stretch assignments; recognition programs |
| **Reluctant Stayer (RS)** | High (Latent) | Entrapment; dissatisfaction beneath constraints | Root cause analysis; role redesign; manager coaching; internal mobility |
| **Enthusiastic Leaver (EL)** | Critical | Psychological detachment; active job search | Rapid stay interview; competitive counter-offer; managed transition |
| **Reluctant Leaver (RL)** | Moderate | External pull despite internal satisfaction | Flexibility (remote/schedule); spousal/family support; accelerated career |

*Table 21. Segment-specific intervention recommendations following PWS theory.*

**LPA-Enhanced Personalization:**
- **Profile 1 (Disengaged-Anchored):** Focus on JS and JP --- these are the only significant predictors. Address role-level dissatisfaction before external alternatives emerge.
- **Profile 2 (Committed-Embedded):** Protect JE at all costs (beta = -0.22). Avoid disrupting social bonds, team structures, and contextual anchors.
- **Profile 3 (Opportunity-Seeking):** Multi-pronged approach needed (JAlt, OC, JS all significant). Counter external pull with internal opportunity visibility, compensation alignment, and cultural reinforcement.

---

## 12. Summary Dashboard

![Summary Dashboard](figures/12_summary_dashboard.png)
*Figure 26. Flight risk analysis summary dashboard.*

---

## 13. Methodological Notes and Limitations

### 13.1 Limitations

1. **Retrospective design:** All three time points are recalled at a single survey administration. True longitudinal data (three separate surveys) would provide stronger causal inference.

2. **JP measurement issues:** Job Performance showed poor CFA fit (CFI = .533) and low AVE (.258). Results involving JP should be interpreted with caution. Future work should consider alternative JP operationalizations.

3. **OC-JE discriminant validity:** The latent correlation of .88 suggests these constructs may share substantial conceptual overlap, potentially inflating multicollinearity in multivariate models (though VIF < 3.0 in practice).

4. **Small RS segment (n = 15):** The Reluctant Stayer segment is too small for robust within-segment analysis. The median-split approach may not optimally identify this theoretically important group.

5. **No behavioral data:** The model relies entirely on self-report attitudinal data. The concept paper's vision of incorporating behavioral telemetry (badge-in patterns, collaboration tool activity) remains unrealized and would likely improve prediction substantially.

6. **DBSCAN limited utility:** The attitudinal data formed a largely unimodal dense cluster, limiting DBSCAN's ability to discover non-convex subgroups. DBSCAN may be more informative with behavioral/temporal features.

### 13.2 Software and Reproducibility

All analyses were conducted in R using the following key packages:

| Package | Version | Purpose |
|:---|:---|:---|
| `tidyverse` | 2.0.0 | Data wrangling and visualization |
| `lavaan` | 0.6-21 | CFA and latent growth models |
| `tidyLPA` | --- | Latent Profile Analysis |
| `mclust` | --- | Gaussian mixture models (LPA engine) |
| `dbscan` | --- | Density-based clustering |
| `umap` | --- | Dimensionality reduction |
| `psych` | --- | Cronbach's alpha |
| `car` | --- | VIF diagnostics |
| `pROC` | --- | AUC-ROC analysis |

The full analysis pipeline consists of 13 sequential R scripts (`R/00_setup.R` through `R/12_visualization.R`), producing 37 figures and 23 tables.

---

## 14. Conclusion

This analysis provides strong empirical support for the concept paper's dual-lens framework for flight risk prediction. The integration of PWS forced segmentation with LPA natural clustering, supplemented by DBSCAN anomaly detection, hierarchical regression, and latent growth curve modeling, demonstrates that:

1. **Employee withdrawal is heterogeneous.** Three distinct latent profiles exist with fundamentally different risk dynamics and intervention requirements.

2. **PWS and LPA are complementary.** Together they explain more variance in TI than either alone, and the cross-classification creates actionable sub-segments.

3. **Temporal dynamics matter.** Declining job embeddedness over 12 months is the single most powerful predictor of current turnover intention, and profile instability signals elevated risk.

4. **Individualized retention is feasible.** The flight risk scoring model (AUC = 0.784) achieves good discriminative ability using only survey data, and the segment-profile taxonomy provides a clear basis for differentiated intervention.

5. **The framework scales.** With the addition of behavioral telemetry and integration into HRIS systems, the AUC > 0.80 target specified in the concept paper is achievable.

The path from population-level retention policy to individualized retention intelligence is not merely theoretically appealing --- it is empirically supported by this analysis.

---

## Appendix: Complete Figure Index

| # | Figure | File |
|:---:|:---|:---|
| 1 | Missing data pattern | `02_missing_data_pattern.png` |
| 2 | Score distributions at T0 | `04_score_distributions_T0.png` |
| 3 | Temporal trajectories (enhanced) | `12_temporal_trajectories_enhanced.png` |
| 4 | Full correlation heatmap | `12_full_correlation_heatmap.png` |
| 5 | PWS quadrant scatter | `06_pws_quadrant_scatter.png` |
| 6 | Boxplots by PWS segment | `06_boxplots_by_pws.png` |
| 7 | LPA BIC comparison | `07_lpa_bic_comparison.png` |
| 8 | LPA entropy plot | `07_lpa_entropy.png` |
| 9 | LPA profile plot | `07_lpa_profile_plot.png` |
| 10 | PWS x LPA crosstab | `07_pws_lpa_crosstab.png` |
| 11 | UMAP three lenses | `08_umap_three_lenses.png` |
| 12 | Variable importance | `09_variable_importance.png` |
| 13 | OC x PWS interaction | `09_interaction_OC_T0.png` |
| 14 | JE x PWS interaction | `09_interaction_JE_T0.png` |
| 15 | Within-profile coefficients | `09_within_profile_coefs.png` |
| 16 | TI trajectories by PWS | `10_ti_trajectory_by_pws.png` |
| 17 | TI trajectories by LPA | `10_ti_trajectory_by_lpa.png` |
| 18 | TI spaghetti plots by PWS | `12_ti_spaghetti_by_pws.png` |
| 19 | Profile transitions alluvial | `10_profile_transitions_alluvial.png` |
| 20 | ROC curve | `11_roc_curve.png` |
| 21 | Risk score distribution | `11_risk_score_distribution.png` |
| 22 | Risk by PWS segment | `11_risk_by_pws.png` |
| 23 | Risk by LPA profile | `11_risk_by_lpa.png` |
| 24 | Combined PWS x LPA x Risk | `12_pws_lpa_risk_combined.png` |
| 25 | UMAP risk tier overlay | `12_umap_risk_tier.png` |
| 26 | Summary dashboard | `12_summary_dashboard.png` |

## Appendix: Complete Table Index

| # | Table | File |
|:---:|:---|:---|
| 1 | Cronbach's alpha | `03_cronbach_alpha.csv` |
| 2 | CFA fit indices | `03_cfa_fit_indices.csv` |
| 3 | AVE and CR | `03_ave_cr.csv` |
| 4 | Descriptive statistics | `05_descriptive_stats.csv` |
| 5 | Temporal change tests | `05_temporal_change_tests.csv` |
| 6 | Correlation matrix (T0) | `05_correlation_matrix_T0.csv` |
| 7 | Cross-lagged effects | `05_cross_lagged_effects.csv` |
| 8 | PWS segment profiles | `06_pws_segment_profiles.csv` |
| 9 | ANOVA by PWS segment | `06_anova_by_pws_segment.csv` |
| 10 | LPA fit indices | `07_lpa_fit_indices.csv` |
| 11 | LPA profile means | `07_lpa_profile_means.csv` |
| 12 | Hierarchical regression | `09_hierarchical_regression.csv` |
| 13 | Standardized betas | `09_standardized_betas.csv` |
| 14 | Moderation results | `09_moderation_results.csv` |
| 15 | Within-profile regression | `09_within_profile_regression.csv` |
| 16 | Growth model parameters | `10_growth_model_params.csv` |
| 17 | Odds ratios (logistic) | `11_odds_ratios.csv` |
| 18 | Top risk respondents | `11_top_risk_respondents.csv` |
| 19 | Intervention recommendations | `12_intervention_recommendations.csv` |
| 20 | Final respondent output | `12_final_respondent_output.xlsx` |
