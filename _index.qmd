# Hospital Billing Disparities
## By Destiny McKenzie
### This contains an overview of the final project for DS 201. For more detail, check out the tutorial video or run the notebook in Posit Cloud. The links will be provided at the end.

## Introduction

Access to medical care in the United States is heavily shaped by
socioeconomic status, insurance coverage, and demographic
characteristics. Even when patients reach a hospital, the financial
burden of treatment varies widely depending on whether they have
comprehensive insurance, limited coverage, or none at all. According to
KFF, low-income families make up 80.1% of the non-elderly uninsured
population, and 38.6% of uninsured adults report delaying or skipping
needed care because of cost. CDC National Health Interview Survey data
likewise shows that financial and non-financial barriers, such as
insurance acceptance and administrative hurdles, disproportionately
affect publicly insured, uninsured, and lower-income adults across age,
race, ethnicity, and sex. Because cost is a central barrier to care, it
matters whether the financial burden of a hospital stay is distributed
fairly.

Hospital charges should reflect the care a patient receives. Two
patients with the same illness severity and the same length of stay
should be billed similarly. Yet patients with comparable clinical needs
may be billed differently depending on who they are or how they are
insured. Without knowing which groups face higher charges for comparable
care, policymakers, hospital administrators, and patient advocates
cannot tell where financial burden is least justified or where to look
more closely. This tutorial measures those gaps by asking: For patients
with comparable illness severity and length of stay, how much do total
hospital charges differ by race, age group, sex, and primary payer, and
which of these gaps is largest?

We use New York State as a case study. New York combines dense,
demographically diverse urban centers like New York City with rural
upstate communities, and its patients span a wide mix of commercial,
public (Medicare and Medicaid), and self-pay coverage. Our analysis uses
the 2024 Hospital Inpatient Discharges (SPARCS De-Identified) dataset
from the New York State Department of Health. SPARCS, the Statewide
Planning and Research Cooperative System, is an all-payer reporting
system that collects patient-level clinical, demographic, and billing
records from hospitals across the state. We focus on inpatient stays and
use total charges (total_charges), total costs(total_costs), length of
stay (length_of_stay), age group (age_group), sex (gender), race (race),
illness severity (apr_severity_of_illness_description), and primary
payer (payment_typology_1).

**References**:

- [Key Facts about the Uninsured Population \|
  KFF](https://www.kff.org/uninsured/key-facts-about-the-uninsured-population/?entry=executive-summary-introduction)

- [Sociodemographic Differences in Nonfinancial Access Barriers to
  Health Care Among Adults: United States,
  2022](https://www.cdc.gov/nchs/data/nhsr/nhsr207.pdf)

## Business Understanding

State health policymakers could use these results to decide where to
look more closely at billing practices. Hospital administrators can
benchmark expected inpatient charges by illness severity and length of
stay. Patient advocates can identify adult patient groups that may face
a heavier financial burden, and insurers can see how charges vary across
payer categories.

For adult inpatients with comparable illness severity and length of
stay, how much do total hospital charges differ by race, age group, sex,
and primary payer, and which of these gaps is largest? Our goal is
inference rather than prediction as we estimate the size of each gap
rather than forecast individual bills. We use linear and polynomial
regression because their coefficients can be read directly as dollar or
percentage differences between groups, holding severity and length of
stay constant. Polynomial terms \[on length of stay\] allow for a
nonlinear relationship between stay length and charges.

We will evaluate the models using:

- Adjusted R², the share of variation in charges explained by the
  predictors, adjusted for the number of variables in the model

- - Test-set RMSE (root mean squared error), to confirm the model
    generalizes to unseen data and the polynomial terms do not overfit

- Coefficient estimates and 95% confidence intervals, which quantify
  each gap against a reference group

- Residual diagnostics, to check model assumptions (charges are
  right-skewed, so a log transformation is likely)

These records show statistical associations, not causes. Charges are the
amounts hospitals bill, not what insurers pay or what patients owe, so a
gap in charges is not necessarily a gap in out-of-pocket cost.
Unmeasured factors, such as specific procedures and hospital pricing
practices, also drive billing, although we include region to partly
account for them. Our sample covers adult, non-newborn stays only, so
results do not apply to children or newborns. The sample is a filtered
export of 1,000 records and is not perfectly random, so estimates,
especially for small groups, are imprecise. Race and sex are included to
uncover potential disparities in hospital billing, never to justify
discriminatory pricing or clinical decision-making. We describe gaps,
not discrimination.

## Data Understanding

Our data comes from the 2024 Hospital Inpatient Discharges (SPARCS
De-Identified) file published by the New York State Department of Health
\[2024\]. Each row is one inpatient discharge and includes patient
characteristics, diagnoses, and billed charges. The file is
de-identified under HIPAA, so it contains no protected health
information. Some fields, such as ZIP code, are truncated or redacted to
protect privacy, but none of the variables we model are affected. Age is
reported in five groups (0-17, 18-29, 30-49, 50-69, and 70 or older)
rather than exact years, which limits how finely we can model age
effects. The full file contains about 2.2 million discharges across 33
columns. Because our question concerns adult patients, we used the
website’s filters to remove newborn admissions and the 0-17 age group,
and we kept 18 columns. The filtered export contains 1,000 records from
153 hospitals across all 8 New York health service areas. Each row is
one adult discharge. The variables are described below.

Dataset: [Hospital Inpatient Discharges (SPARCS De-Identified): 2024 \|
State of New
York](https://health.data.ny.gov/Health/Hospital-Inpatient-Discharges-SPARCS-De-Identified/sf4k-39ay/explore/query/SELECT%0A%20%20%60health_service_area%60%2C%0A%20%20%60hospital_county%60%2C%0A%20%20%60facility_name%60%2C%0A%20%20%60age_group%60%2C%0A%20%20%60zip_code%60%2C%0A%20%20%60gender%60%2C%0A%20%20%60race%60%2C%0A%20%20%60ethnicity%60%2C%0A%20%20%60length_of_stay%60%2C%0A%20%20%60type_of_admission%60%2C%0A%20%20%60discharge_year%60%2C%0A%20%20%60ccsr_diagnosis_description%60%2C%0A%20%20%60apr_severity_of_illness%60%2C%0A%20%20%60apr_risk_of_mortality%60%2C%0A%20%20%60payment_typology_1%60%2C%0A%20%20%60emergency_department_indicator%60%2C%0A%20%20%60total_charges%60%2C%0A%20%20%60total_costs%60%0AWHERE%0A%20%20caseless_ne%28%60type_of_admission%60%2C%20%22Not%20Available%22%29%0A%20%20AND%20caseless_ne%28%60type_of_admission%60%2C%20%22Newborn%22%29%0A%20%20AND%20caseless_ne%28%60age_group%60%2C%20%220-17%22%29/page/filter)

**Data Description**

``` r
# load in libraries
library(tibble)
```

    Warning: package 'tibble' was built under R version 4.5.3

``` r
library(tidyverse)
```

    Warning: package 'tidyverse' was built under R version 4.5.3

    Warning: package 'tidyr' was built under R version 4.5.3

    Warning: package 'purrr' was built under R version 4.5.3

    Warning: package 'dplyr' was built under R version 4.5.3

    Warning: package 'forcats' was built under R version 4.5.3

    Warning: package 'lubridate' was built under R version 4.5.3

    ── Attaching core tidyverse packages ──────────────────────── tidyverse 2.0.0 ──
    ✔ dplyr     1.2.1     ✔ purrr     1.2.2
    ✔ forcats   1.0.1     ✔ readr     2.1.5
    ✔ ggplot2   3.5.2     ✔ stringr   1.5.2
    ✔ lubridate 1.9.5     ✔ tidyr     1.3.2
    ── Conflicts ────────────────────────────────────────── tidyverse_conflicts() ──
    ✖ dplyr::filter() masks stats::filter()
    ✖ dplyr::lag()    masks stats::lag()
    ℹ Use the conflicted package (<http://conflicted.r-lib.org/>) to force all conflicts to become errors

``` r
library(knitr)

# load in the dataset
hospital_data <- read_csv("hospitalData.csv")
```

    Rows: 1000 Columns: 18
    ── Column specification ────────────────────────────────────────────────────────
    Delimiter: ","
    chr (15): health_service_area, hospital_county, facility_name, age_group, zi...
    dbl  (3): discharge_year, total_charges, total_costs

    ℹ Use `spec()` to retrieve the full column specification for this data.
    ℹ Specify the column types or set `show_col_types = FALSE` to quiet this message.

``` r
#count the number of missing values
missing_val <- colSums(is.na(hospital_data))

# Counts computed from the data itself
quality <- tibble(
  column_name = names(hospital_data),
  missing = missing_val
)

info <- tribble(
  ~column_name,                    ~type,         ~description,
  "health_service_area",           "categorical", "Region of the state where the hospital is located",
  "hospital_county",               "categorical", "County where the hospital is located",
  "facility_name",                 "categorical", "Name of the hospital",
  "age_group",                     "ordinal",     "Patient age bracket (18-29, 30-49, 50-69, 70 or older)",
  "zip_code",                      "categorical", "First three digits of the patient's ZIP code",
  "gender",                        "categorical", "Patient sex as recorded (M/F)",
  "race",                          "categorical", "Patient race as recorded",
  "ethnicity",                     "categorical", "Patient ethnicity, recorded separately from race",
  "length_of_stay",                "ratio",       "Number of days spent in the hospital",
  "type_of_admission",             "categorical", "How the patient was admitted (e.g., emergency, elective)",
  "discharge_year",                "interval",    "Year the patient was discharged",
  "ccsr_diagnosis_description",    "categorical", "Category of the principal diagnosis",
  "apr_severity_of_illness",       "ordinal",     "Severity of the illness (minor to extreme)",
  "apr_risk_of_mortality",         "ordinal",     "Risk of death during the stay (minor to extreme)",
  "payment_typology_1",            "categorical", "Primary expected payer for the stay",
  "emergency_department_indicator","categorical", "Whether the stay involved the emergency department (Y/N)",
  "total_charges",                 "ratio",       "Amount billed by the hospital for the stay (not what was paid)",
  "total_costs",                   "ratio",       "Hospital's estimated cost of providing the care"
)

data_dictionary <- quality %>%
  left_join(info, by = "column_name") %>%
  select(column_name, type, description, missing)

kable(data_dictionary)
```

| column_name | type | description | missing |
|:---|:---|:---|---:|
| health_service_area | categorical | Region of the state where the hospital is located | 1 |
| hospital_county | categorical | County where the hospital is located | 1 |
| facility_name | categorical | Name of the hospital | 0 |
| age_group | ordinal | Patient age bracket (18-29, 30-49, 50-69, 70 or older) | 0 |
| zip_code | categorical | First three digits of the patient’s ZIP code | 37 |
| gender | categorical | Patient sex as recorded (M/F) | 0 |
| race | categorical | Patient race as recorded | 0 |
| ethnicity | categorical | Patient ethnicity, recorded separately from race | 0 |
| length_of_stay | ratio | Number of days spent in the hospital | 0 |
| type_of_admission | categorical | How the patient was admitted (e.g., emergency, elective) | 0 |
| discharge_year | interval | Year the patient was discharged | 0 |
| ccsr_diagnosis_description | categorical | Category of the principal diagnosis | 0 |
| apr_severity_of_illness | ordinal | Severity of the illness (minor to extreme) | 0 |
| apr_risk_of_mortality | ordinal | Risk of death during the stay (minor to extreme) | 0 |
| payment_typology_1 | categorical | Primary expected payer for the stay | 1 |
| emergency_department_indicator | categorical | Whether the stay involved the emergency department (Y/N) | 0 |
| total_charges | ratio | Amount billed by the hospital for the stay (not what was paid) | 0 |
| total_costs | ratio | Hospital’s estimated cost of providing the care | 0 |

## Data Preparation

``` r
# cleaning and preparing the data
hospital_data %>%
  select(total_charges, length_of_stay, apr_severity_of_illness, age_group,
         gender, race, payment_typology_1, health_service_area) %>%
  summarise(across(everything(), ~ sum(is.na(.x))))
```

    # A tibble: 1 × 8
      total_charges length_of_stay apr_severity_of_illness age_group gender  race
              <int>          <int>                   <int>     <int>  <int> <int>
    1             0              0                       0         0      0     0
    # ℹ 2 more variables: payment_typology_1 <int>, health_service_area <int>

``` r
class(hospital_data$length_of_stay)
```

    [1] "character"

``` r
hospital_clean <- hospital_data %>%
  select(-zip_code, -discharge_year) %>%                 # not used in the models
  filter(!is.na(payment_typology_1), !is.na(health_service_area)) %>%
  mutate(
    payer = fct_collapse(payment_typology_1,
      Other = c("Self-Pay", "Federal/State/Local/VA", "Managed Care, Unspecified",
                "Miscellaneous/Other", "Department of Corrections")) %>%
      fct_relevel("Medicare"),
    race = fct_collapse(race, `Other Race` = c("Other Race", "Multi-racial")) %>%
      fct_relevel("White"),
    age_group = fct_relevel(factor(age_group), "18-29"),
    gender = fct_relevel(factor(gender), "F"),
    severity = factor(apr_severity_of_illness,
                      levels = c("Minor", "Moderate", "Major", "Extreme")),
    log_charges = log(total_charges),
    length_of_stay = parse_number(length_of_stay)
  )

nrow(hospital_data) - nrow(hospital_clean)
```

    [1] 2

``` r
hospital_clean %>% count(payer)
```

    # A tibble: 5 × 2
      payer                        n
      <fct>                    <int>
    1 Medicare                   494
    2 Blue Cross/Blue Shield      91
    3 Other                       40
    4 Medicaid                   252
    5 Private Health Insurance   121

``` r
hospital_clean %>% count(race)
```

    # A tibble: 3 × 2
      race                       n
      <fct>                  <int>
    1 White                    536
    2 Black/African American   179
    3 Other Race               283

``` r
hospital_clean %>% count(age_group)
```

    # A tibble: 4 × 2
      age_group       n
      <fct>       <int>
    1 18-29          84
    2 30-49         221
    3 50-69         321
    4 70 or Older   372

``` r
summary(hospital_clean$log_charges)
```

       Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
      5.853  10.192  10.852  10.843  11.404  14.956 

**Preparation for Machine Learning Model** Data preparation serves a
dual purpose: it structures the dataset for exploratory analysis, and it
prepares the data through shuffling and splitting for training our
machine learning model. Rather than relying on explicit programming, the
model learns from this training data to identify underlying patterns and
trends, enabling accurate predictions and statistical inference.

``` r
# shuffle and split the data this will give the ratio data that 
# is in the training set and the test set
set.seed(42)
hospital_clean <- slice_sample(hospital_clean, prop = 1) 

n_train <- floor(0.8 * nrow(hospital_clean))
train <- hospital_clean[1:n_train, ]
test  <- hospital_clean[(n_train + 1):nrow(hospital_clean), ]
c(train = nrow(train), test = nrow(test))
```

    train  test 
      798   200 

We work with the filtered export loaded as hospital_data. The modeling
variables are nearly complete. We drop zip_code (37 missing values) and
discharge_year (always 2024) because neither is used in the models. We
remove two records: one missing its primary payer, a key predictor, and
one with a redacted facility, region, and county. We then combine payer
categories with very few records into “Other” and fold the 11
multi-racial records into “Other Race” so every coefficient can be
estimated. We set reference groups (Medicare, White, ages 18-29, female,
minor severity), model the log of total charges because charges are
strongly right-skewed, shuffle the records because the export is not
fully random, and split them 80/20 into training and test sets. Because
we are not doing hyperparameter tuning, a validation set is not needed.
The dataset that will be used for the rest of the analysis is
**hospital_clean**.

## Exploratory Data Analysis

1.  Charges before and after the log transformation

``` r
par(mfrow = c(1, 2))   # two plots side by side

hist(hospital_clean$total_charges, breaks = 50,
     main = "Total charges are strongly right-skewed",
     xlab = "Total charges ($)", ylab = "Number of stays")

hist(hospital_clean$log_charges, breaks = 50,
     main = "Log of total charges is roughly symmetric",
     xlab = "log(total charges)", ylab = "Number of stays")
```

![](README_files/figure-commonmark/unnamed-chunk-5-1.png)

``` r
par(mfrow = c(1, 1))
```

The histogram of total charges is heavily right-skewed. Most hospital
stays cost relatively little, with a median of about \$51,600, while a
small number of very expensive stays, some above \$1 million, stretch
the tail and pull the mean up to about \$85,200. Because regression
assumes roughly symmetric errors, we model the log of total charges
instead. The second histogram shows that the log transform makes the
distribution roughly symmetric. 2. Charges by each predictor

``` r
par(mfrow = c(1, 1))

boxplot(total_charges ~ severity,  data = hospital_clean, log = "y",
        las = 2, xlab = "", ylab = "Total charges (log scale)", main = "By severity")
```

![](README_files/figure-commonmark/unnamed-chunk-6-1.png)

``` r
boxplot(total_charges ~ age_group, data = hospital_clean, log = "y",
        las = 2, xlab = "", ylab = "Total charges (log scale)", main = "By age group")
```

![](README_files/figure-commonmark/unnamed-chunk-6-2.png)

``` r
boxplot(total_charges ~ payer,     data = hospital_clean, log = "y",
        las = 2, xlab = "", ylab = "Total charges (log scale)", main = "By payer")
```

![](README_files/figure-commonmark/unnamed-chunk-6-3.png)

``` r
boxplot(total_charges ~ race,      data = hospital_clean, log = "y",
        las = 2, xlab = "", ylab = "Total charges (log scale)", main = "By race")
```

![](README_files/figure-commonmark/unnamed-chunk-6-4.png)

``` r
boxplot(total_charges ~ gender,    data = hospital_clean, log = "y",
        las = 2, xlab = "", ylab = "Total charges (log scale)", main = "By sex")
```

![](README_files/figure-commonmark/unnamed-chunk-6-5.png)

``` r
# numeric summary for groups
tapply(hospital_clean$total_charges, hospital_clean$gender, summary)
```

    $F
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
       5508   27246   48910   72984   79943 1861582 

    $M
         Min.   1st Qu.    Median      Mean   3rd Qu.      Max. 
        348.1   25604.5   56814.0   99248.9  101292.5 3127966.0 

``` r
tapply(hospital_clean$total_charges, hospital_clean$race, summary)
```

    $White
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
       4493   25900   50188   82357   85733 1861582 

    $`Black/African American`
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
       5572   24782   54870   76576   91273  699238 

    $`Other Race`
         Min.   1st Qu.    Median      Mean   3rd Qu.      Max. 
        348.1   29108.9   55503.3   96022.4   94421.3 3127966.0 

``` r
tapply(hospital_clean$total_charges, hospital_clean$age_group, summary)
```

    $`18-29`
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
       6698   22169   39474   47665   54439  230308 

    $`30-49`
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
       4493   23142   42587   71782   76886 1275975 

    $`50-69`
         Min.   1st Qu.    Median      Mean   3rd Qu.      Max. 
        348.1   25669.8   53992.3   86789.6   86925.6 3127966.0 

    $`70 or Older`
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
       7549   31686   62298  100263  117233 1861582 

To explore how our predictors relate to total charges, we plotted
boxplots of each variable against total charges on a log scale. These
are raw comparisons that have not yet been adjusted for other variables.
Severity shows the clearest pattern: median charges rise from about
\$38,000 for minor cases to \$47,000 (moderate), \$62,000 (major), and
\$147,000 (extreme), and the spread widens as well. Charges also
increase steadily with age, from a median of about \$39,000 for ages
18-29 to \$62,000 for those 70 or older. Payer type shows distinct
differences. Medicare (median about \$59,600) and private insurance
(about \$56,900) have the highest charges, Medicaid (about \$44,300) and
Blue Cross/Blue Shield (about \$40,300) are lower, and the combined
“Other” payer group is lowest (about \$32,300). Because Medicare
patients tend to be older, part of that gap may reflect age or severity
rather than payer itself, which the regression will help separate.
Charges look fairly consistent across racial groups, with medians
falling in a narrow range from \$50,188 (White) to \$55,503 (Other Race,
which includes multi-racial patients). The means are farther apart,
mainly because of extreme outliers in the Other Race group, where a
maximum charge of about \$3.1 million raises the average. Finally, the
distributions by sex largely overlap, although the median charge for
males (\$56,814) is somewhat higher than for females (\$48,910).

3.  Length of Stay vs Charges

``` r
plot(hospital_clean$length_of_stay, hospital_clean$log_charges,
     pch = 16, col = rgb(0, 0, 0, 0.3),
     xlab = "Length of stay (days)", ylab = "log(total charges)",
     main = "Length of stay vs. log charges")

abline(lm(log_charges ~ length_of_stay, data = hospital_clean), col = "red", lwd = 2)
lines(lowess(hospital_clean$length_of_stay, hospital_clean$log_charges),
      col = "blue", lwd = 2, lty = 2)
legend("bottomright", legend = c("Linear fit", "Smooth curve"),
       col = c("red", "blue"), lty = c(1, 2), lwd = 2)
```

![](README_files/figure-commonmark/unnamed-chunk-8-1.png)

``` r
# correlation between length of stay and log_charges
cor(hospital_clean$log_charges, hospital_clean$length_of_stay)
```

    [1] 0.5347101

We also examined how length of stay relates to total charges using a
scatterplot of length of stay against log charges. The relationship is
clearly positive (correlation of about 0.53): median charges rise from
about \$29,000 for one-day stays to about \$123,000 for stays of 10 to
14 days and over \$670,000 for stays longer than 30 days. The fitted
line does not capture the pattern perfectly. Each additional day adds
less to log charges at longer stays, so the smoothed curve bends below
the straight line. This suggests a nonlinear relationship, so we include
polynomial terms for length of stay in our second model. Most stays are
short (median 3 days), and a few very long stays, including one
top-coded at 120 days, have a large pull on the line.

## Modeling and Evaluation

### Training Model

**1. Model 1: linear regression**

``` r
sapply(train[c("age_group", "gender", "race", "payer", "severity", "health_service_area")],
       function(x) length(unique(x)))
```

              age_group              gender                race               payer 
                      4                   2                   3                   5 
               severity health_service_area 
                      4                   8 

``` r
mod<- lm(log_charges ~ length_of_stay + severity + age_group + gender + race + payer +
           health_service_area, data = train)
summary(mod)
```


    Call:
    lm(formula = log_charges ~ length_of_stay + severity + age_group + 
        gender + race + payer + health_service_area, data = train)

    Residuals:
        Min      1Q  Median      3Q     Max 
    -4.5032 -0.4017  0.0259  0.4194  1.9259 

    Coefficients:
                                      Estimate Std. Error t value Pr(>|t|)    
    (Intercept)                       9.690818   0.145157  66.761  < 2e-16 ***
    length_of_stay                    0.051008   0.003414  14.941  < 2e-16 ***
    severityModerate                  0.166634   0.061294   2.719  0.00670 ** 
    severityMajor                     0.387027   0.067480   5.735 1.39e-08 ***
    severityExtreme                   0.839565   0.101678   8.257 6.41e-16 ***
    age_group30-49                    0.129854   0.094452   1.375  0.16959    
    age_group50-69                    0.130221   0.094197   1.382  0.16724    
    age_group70 or Older              0.294450   0.104885   2.807  0.00512 ** 
    genderM                           0.011695   0.047780   0.245  0.80670    
    raceBlack/African American       -0.091115   0.069719  -1.307  0.19164    
    raceOther Race                   -0.104142   0.059348  -1.755  0.07970 .  
    payerBlue Cross/Blue Shield       0.092881   0.093778   0.990  0.32227    
    payerOther                       -0.202030   0.126720  -1.594  0.11128    
    payerMedicaid                    -0.181402   0.073224  -2.477  0.01345 *  
    payerPrivate Health Insurance     0.177843   0.085684   2.076  0.03826 *  
    health_service_areaCentral NY     0.026043   0.135912   0.192  0.84809    
    health_service_areaFinger Lakes  -0.238706   0.132053  -1.808  0.07105 .  
    health_service_areaHudson Valley  0.629455   0.121277   5.190 2.68e-07 ***
    health_service_areaLong Island    0.757588   0.112285   6.747 2.95e-11 ***
    health_service_areaNew York City  0.807835   0.107282   7.530 1.41e-13 ***
    health_service_areaSouthern Tier  0.025577   0.240525   0.106  0.91534    
    health_service_areaWestern NY    -0.411424   0.137904  -2.983  0.00294 ** 
    ---
    Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1

    Residual standard error: 0.6527 on 776 degrees of freedom
    Multiple R-squared:  0.5517,    Adjusted R-squared:  0.5396 
    F-statistic: 45.48 on 21 and 776 DF,  p-value: < 2.2e-16

We modeled log total charges as a linear function of length of stay,
illness severity, age group, sex, race, payer, and health service area.
The model explains about 54% of the variation in log charges (adjusted
R² = 0.540). Because the outcome is on the natural log scale, we
exponentiate each coefficient and subtract 1 to read it as a percent
difference in charges, holding the other variables constant. Using a
0.05 threshold, the key predictors are length of stay, illness severity,
age group, payer, and health service area.

Clinical factors. Each additional day in the hospital is associated with
about 5.2% higher charges (exp(0.051) − 1, p \< 0.001). Illness severity
is rated from minor to extreme. Compared with Minor severity, Moderate
cases are associated with 18.1% higher charges (p = 0.0067), Major cases
with 47.3% higher (p \< 0.001), and Extreme cases with 131.5% higher (p
\< 0.001).

Region. Compared with the baseline region (Capital/Adirondacks), stays
in downstate regions are associated with substantially higher charges:
124.3% higher in New York City, 113.3% in Long Island, and 87.7% in the
Hudson Valley (all p \< 0.001). Western NY is associated with 33.7%
lower charges (p = 0.0029). Region shows the largest differences in the
model, larger than any patient characteristic.

Age. Only patients aged 70 or older differ significantly from the
youngest baseline group (18-29), with charges about 34.2% higher (p =
0.0051).

Payer. Compared with the baseline payer (Medicare), Medicaid is
associated with 16.6% lower charges (p = 0.0135) and private health
insurance with 19.5% higher charges (p = 0.0383).

Sex and race. After accounting for clinical and geographic factors,
neither sex (p = 0.8067) nor any race category (all p \> 0.05) shows a
statistically significant association with charges. This does not prove
there is no difference, since the confidence intervals are wide,
especially for smaller groups.

Other categories. Central NY, Finger Lakes, Southern Tier, Blue
Cross/Blue Shield, and the combined Other payer group do not differ
significantly from their baselines (p \> 0.05).

Sex and Race. Neither gender ((p = 0.8067)) nor race ((p \> 0.05) for
all categories) has a statistically significant effect on total charges
once clinical and geographic factors are controlled for. Other Regions
and Payers. Central NY, Finger Lakes, Southern Tier, Blue Cross/Blue
Shield, and Other payers do not differ significantly from their
respective baselines ((p \> 0.05)).

**2. Model 2: polynomial regression** ANOVA stands for analysis of
variance. It is a method for testing whether the population means of a
quantitative variable outcome differ across groups(categorical).

``` r
mod2 <- lm(log_charges ~ poly(length_of_stay, 2, raw = TRUE) + severity + age_group +
           gender + race + payer + health_service_area, data = train)

mod3 <- lm(log_charges ~ poly(length_of_stay, 3, raw = TRUE) + severity + age_group +
           gender + race + payer + health_service_area, data = train)

anova(mod, mod2, mod3)
```

    Analysis of Variance Table

    Model 1: log_charges ~ length_of_stay + severity + age_group + gender + 
        race + payer + health_service_area
    Model 2: log_charges ~ poly(length_of_stay, 2, raw = TRUE) + severity + 
        age_group + gender + race + payer + health_service_area
    Model 3: log_charges ~ poly(length_of_stay, 3, raw = TRUE) + severity + 
        age_group + gender + race + payer + health_service_area
      Res.Df    RSS Df Sum of Sq        F    Pr(>F)    
    1    776 330.64                                    
    2    775 291.57  1    39.072 104.9826 < 2.2e-16 ***
    3    774 288.06  1     3.502   9.4102  0.002233 ** 
    ---
    Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1

The ANOVA table compares all 3 models to test whether adding polynomial
terms for length_of_stay improves the fit over a simple linear
relationship.

Model 1 vs Model 2 compares the impacts of adding a quadratic term.
Adding a squared term drops the residual sum of squares (RSS) from
330.64 to 291.57, reducing the unexplained error. As a result, the
F-statistic is very large, indicating an improvement in the fit over the
linear model.

Model 2 vs Model 3 compares the impact of adding a cubic term. Adding
the term further reduces RSS form 291.57 to 288.06. This improvement is
also statistically significant but a much smaller gain.

**Testing Model**

3.  Evaluate on Test Set

``` r
rmse <- function(actual, pred) sqrt(mean((actual - pred)^2))

models <- list(Linear = mod, Quadratic = mod2, Cubic = mod3)

results <- data.frame(
  model        = names(models),
  adj_r2       = sapply(models, function(m) summary(m)$adj.r.squared),
  train_rmse   = sapply(models, function(m) rmse(train$log_charges, predict(m))),
  test_rmse    = sapply(models, function(m) rmse(test$log_charges, predict(m, newdata = test)))
)
round(results[, -1], 3)
```

              adj_r2 train_rmse test_rmse
    Linear     0.540      0.644     0.657
    Quadratic  0.593      0.604     0.633
    Cubic      0.598      0.601     0.626

To verify that the polynomial terms improve performance on unseen data
rather than overfitting the training set, we compared the root mean
squared error (RMSE, on the log-charges scale) on both the training and
test sets. Moving from the linear to the quadratic model reduced the
test RMSE from 0.657 to 0.633 and raised the adjusted R² from 0.540 to
0.593. The cubic model yielded a further, smaller improvement, with the
lowest test RMSE of 0.626 and an adjusted R² of 0.598. The gap between
test and training RMSE stayed small for all three models (0.013 for
linear, 0.029 for quadratic, and 0.025 for cubic), so we found no
evidence of overfitting. Most of the improvement comes from the
quadratic term, and the cubic term adds a smaller refinement; because
the test set is small (about 200 stays), this last difference should be
interpreted cautiously. A test RMSE of 0.626 corresponds to a typical
prediction error of a factor of about 1.87 (exp(0.626)), so the model is
better suited to describing group differences than to predicting the
charge of an individual stay. Based on its adjusted R², test RMSE, and
ANOVA result, we select the cubic model as our final model.

### Machine Learning Visual Representation

- Used Gen-AI to help generate the visual plots

``` r
# 1. Create a smooth, sorted grid of days from 0 to 60
days <- seq(0, 60, length.out = 200)

# 2. Build a newdata frame holding all other predictors at their first/baseline levels
grid <- data.frame(
  length_of_stay      = days,
  severity            = factor(levels(factor(train$severity))[1], levels = levels(factor(train$severity))),
  age_group           = factor(levels(factor(train$age_group))[1], levels = levels(factor(train$age_group))),
  gender              = factor(levels(factor(train$gender))[1], levels = levels(factor(train$gender))),
  race                = factor(levels(factor(train$race))[1], levels = levels(factor(train$race))),
  payer               = factor(levels(factor(train$payer))[1], levels = levels(factor(train$payer))),
  health_service_area = factor(levels(factor(train$health_service_area))[1], levels = levels(factor(train$health_service_area)))
)

# 3. Generate predictions (replace mod, mod2, mod3 with your actual model object names)
pred1 <- predict(mod,  newdata = grid)
pred2 <- predict(mod2, newdata = grid)
pred3 <- predict(mod3, newdata = grid)

# 4. Define the plotting function
ylims <- range(train$log_charges, na.rm = TRUE)

panel <- function(pred, title, col) {
  plot(train$length_of_stay, train$log_charges,
       xlim = c(0, 60), ylim = ylims, pch = 16, col = rgb(0, 0, 0, 0.25),
       xlab = "Length of stay (days)", ylab = "log(total charges)", main = title)
  lines(days, pred, col = col, lwd = 3)
}

# 5. Generate 3 separate plots (one per figure in R Markdown / RStudio)
par(mfrow = c(1, 1))
panel(pred1, "Model 1: Linear",    "blue")
```

![](README_files/figure-commonmark/unnamed-chunk-12-1.png)

``` r
panel(pred2, "Model 2: Quadratic", "red")
```

![](README_files/figure-commonmark/unnamed-chunk-12-2.png)

``` r
panel(pred3, "Model 3: Cubic",     "darkgreen")
```

![](README_files/figure-commonmark/unnamed-chunk-12-3.png)

The three graphs show how each model fits the training data as a
function of length of stay. The lines show predictions for a single
patient profile with the other variables held constant, so they show the
shape of each fit rather than passing through the center of the data.

The first graph (blue) is the linear model. A straight line assumes that
each additional day adds the same percentage to charges, so it cannot
follow the curve in the data. This suggests the model is too simple for
the relationship with length of stay, which a more complex model should
capture.

The second graph (red) is the quadratic model. Its curve bends with the
data and follows the pattern more closely, which is supported by a lower
test RMSE (0.633 versus 0.657) and a higher adjusted R-Squared (0.593
versus 0.540). Because the test error also improved, the extra
flexibility reflects a real pattern rather than noise in the training
data.

The third graph (green) is the cubic model. Its curve differs only
slightly from the quadratic, with a small further gain in fit (test RMSE
0.626, adjusted R-Squared 0.598). The test error did not rise relative
to the training error, so we found no evidence of overfitting. The cubic
curve is the least certain at long stays, where few observations exist.

### Answer to Research Question

**Do charges differ by age, race, sex, and primary payer?**

To answer our research question, we ask whether medical treatment for
patients with comparable illness severity and length of stay differ by
race, age group, sex, and primary payer, and which of these gaps is
largest. We use Model 3 (the cubic model), selected above for its
adjusted R-Squared, test RMSE, and ANOVA result. Because its typical
prediction error is large, we use it to describe group differences, not
to predict the charge of an individual stay.

``` r
#difference in charges vs. reference group, with 95% confidence intervals
estimate <- coef(mod3)
ci  <- confint(mod3)
gaps <- data.frame(
  term     = names(estimate),
  pct_diff = round(100 * (exp(estimate) - 1), 1),
  lower    = round(100 * (exp(ci[, 1]) - 1), 1),
  upper    = round(100 * (exp(ci[, 2]) - 1), 1)
)
gaps[grepl("age_group|gender|race|payer", gaps$term), ]
```

                                                           term pct_diff lower
    age_group30-49                               age_group30-49     18.5  -0.4
    age_group50-69                               age_group50-69     16.0  -2.4
    age_group70 or Older                   age_group70 or Older     27.9   5.5
    genderM                                             genderM      0.4  -8.0
    raceBlack/African American       raceBlack/African American    -12.1 -22.6
    raceOther Race                               raceOther Race     -9.4 -18.8
    payerBlue Cross/Blue Shield     payerBlue Cross/Blue Shield      9.5  -7.8
    payerOther                                       payerOther    -15.9 -33.4
    payerMedicaid                                 payerMedicaid    -17.3 -27.7
    payerPrivate Health Insurance payerPrivate Health Insurance     16.3  -0.7
                                  upper
    age_group30-49                 40.9
    age_group50-69                 37.9
    age_group70 or Older           55.1
    genderM                         9.6
    raceBlack/African American      0.0
    raceOther Race                  1.0
    payerBlue Cross/Blue Shield    30.1
    payerOther                      6.1
    payerMedicaid                  -5.4
    payerPrivate Health Insurance  36.1

``` r
# Which factor matters most overall?
drop1(mod3, test = "F")
```

    Single term deletions

    Model:
    log_charges ~ poly(length_of_stay, 3, raw = TRUE) + severity + 
        age_group + gender + race + payer + health_service_area
                                        Df Sum of Sq    RSS     AIC  F value
    <none>                                           288.06 -765.10         
    poly(length_of_stay, 3, raw = TRUE)  3   137.689 425.75 -459.34 123.3194
    severity                             3    11.429 299.49 -740.06  10.2361
    age_group                            3     2.579 290.64 -763.99   2.3098
    gender                               1     0.003 288.07 -767.10   0.0091
    race                                 2     1.907 289.97 -763.84   2.5621
    payer                                4     9.301 297.36 -747.74   6.2480
    health_service_area                  7   125.279 413.34 -490.95  48.0877
                                           Pr(>F)    
    <none>                                           
    poly(length_of_stay, 3, raw = TRUE) < 2.2e-16 ***
    severity                            1.293e-06 ***
    age_group                             0.07505 .  
    gender                                0.92417    
    race                                  0.07779 .  
    payer                               5.974e-05 ***
    health_service_area                 < 2.2e-16 ***
    ---
    Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1

To compare which factors are most strongly associated with charges, we
used F-tests that drop each factor from the final (cubic) model in turn.
Length of stay (F = 123.3), health service area (F = 48.1), and illness
severity (F = 10.2) have the strongest associations with total charges
(all p \< 0.001). Among the demographic and insurance factors in our
research question, payer is the only one with clear evidence of an
association (F = 6.25, p \< 0.001). Age group (p = 0.075) and race (p =
0.078) show weak, borderline evidence, and sex shows none (p = 0.92). In
other words, after accounting for severity, length of stay, and hospital
region, the largest gap in charges is associated with a patient’s
primary payer, while differences by sex are negligible. These are
associations, not causes: payer is correlated with age (for example,
Medicare patients are older), and charges are billed amounts, not
payments.

After controlling for illness severity, length of stay, and hospital
region, the clearest differences in charges were by age and payer.
Patients aged 70 or older had charges about 27.9% higher than those aged
18-29 (95% CI: 5.5% to 55.1%), and Medicaid patients had charges about
17.3% lower than Medicare patients (95% CI: -27.7% to -5.4%). Private
insurance was associated with charges 16.3% higher than Medicare (95%
CI: -0.7% to 36.1%). Black patients had charges about 12.1% lower than
White patients, but the interval reaches zero (95% CI: -22.6% to 0.0%),
so the evidence is weak. Charges did not differ meaningfully by sex
(+0.4%, 95% CI: -8.0% to 9.6%). Overall, payer showed the strongest
evidence of an association with charges among the four factors we
examined, and age showed the largest single estimated gap, although with
considerable uncertainty. These are associations rather than causal
effects, and all intervals are wide because of the modest sample size.

### Model Diagnostics

``` r
par(mfrow = c(1, 1))
plot(mod3)
```

![](README_files/figure-commonmark/unnamed-chunk-14-1.png)

![](README_files/figure-commonmark/unnamed-chunk-14-2.png)

![](README_files/figure-commonmark/unnamed-chunk-14-3.png)

![](README_files/figure-commonmark/unnamed-chunk-14-4.png)

We checked the model’s assumptions with diagnostic plots. The residuals
vs fitted plot shows no clear curve or funnel shape, which suggests that
the cubic term has captured the nonlinear relationship with length of
stay and that the linearity and constant variance assumptions are
reasonable. The Q-Q plot shows that most residuals follow the diagonal
line, supporting approximate normality, even though a few extreme low
residuals depart from the line in the lower tail. In the scale-location
plot, the line is fairly horizontal, so there is no strong evidence of
non-constant variance. One assumption we cannot check from these plots
is independence: stays from the same hospital may be more similar to
each other than to stays from other hospitals, and the region variable
only partly accounts for this. The residuals vs leverage plot flags one
highly influential stay because it is outside Cook’s distance, which we
examine below.

### Checking Influential Observation

``` r
cooks <- cooks.distance(mod3)

# sorts all cooks distance values in decreasing order and only shows the first 5 values
head(sort(cooks, decreasing = TRUE),5)
```

            286         477         673         628         666 
    11.16990709  0.16420578  0.05391064  0.04478186  0.02751351 

The most influential, point 286, where the length of stay is about 120,
was changed to numerical in data preparation section because the length
of stay exceeded 120 days as it was “120+”, changing to 120 was a way to
ensure that the column length_of_stay remains numerical. This stay is
beyond Cooks distance at about 11.16.

``` r
top <- which.max(cooks)
train[top, c("total_charges", "length_of_stay", "severity", "payer", "health_service_area")]
```

    # A tibble: 1 × 5
      total_charges length_of_stay severity payer    health_service_area
              <dbl>          <dbl> <fct>    <fct>    <chr>              
    1       857399.            120 Extreme  Medicaid New York City      

``` r
# refit all three models without that stay
train2 <- train[-top, ]
mod_b  <- update(mod,  data = train2)
mod2_b <- update(mod2, data = train2)
mod3_b <- update(mod3, data = train2)

anova(mod_b, mod2_b, mod3_b)
```

    Analysis of Variance Table

    Model 1: log_charges ~ length_of_stay + severity + age_group + gender + 
        race + payer + health_service_area
    Model 2: log_charges ~ poly(length_of_stay, 2, raw = TRUE) + severity + 
        age_group + gender + race + payer + health_service_area
    Model 3: log_charges ~ poly(length_of_stay, 3, raw = TRUE) + severity + 
        age_group + gender + race + payer + health_service_area
      Res.Df    RSS Df Sum of Sq      F    Pr(>F)    
    1    775 310.04                                  
    2    774 290.98  1   19.0586 51.995 1.327e-12 ***
    3    773 283.34  1    7.6425 20.850 5.778e-06 ***
    ---
    Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1

``` r
# checking the gaps change?
est_b <- coef(mod3_b); ci_b <- confint(mod3_b)
gaps_b <- data.frame(
  pct_diff = round(100 * (exp(est_b) - 1), 1),
  lower    = round(100 * (exp(ci_b[, 1]) - 1), 1),
  upper    = round(100 * (exp(ci_b[, 2]) - 1), 1)
)
gaps_b[grepl("age_group|gender|race|payer", rownames(gaps_b)), ]
```

                                  pct_diff lower upper
    age_group30-49                    19.2   0.3  41.6
    age_group50-69                    15.3  -2.9  36.9
    age_group70 or Older              27.4   5.3  54.3
    genderM                            0.8  -7.6   9.9
    raceBlack/African American       -12.1 -22.6  -0.1
    raceOther Race                   -10.0 -19.2   0.3
    payerBlue Cross/Blue Shield        9.5  -7.7  29.9
    payerOther                       -16.5 -33.7   5.2
    payerMedicaid                    -18.2 -28.4  -6.5
    payerPrivate Health Insurance     14.9  -1.7  34.4

Row 286 is a real outlier. Its Cook’s distance is 11.2, against 0.16 for
the next largest.

The cubic term gets stronger without it. Dropping the stay raises the
cubic’s F-statistic from 9.4 to 20.9 (p \< 0.001). The quadratic is also
significant (F = 52.0). So the curve isn’t being created by that one
point, and the case for polynomial terms holds.

The gaps barely move. Every estimate shifts by about 1.5 percentage
points or less. Therefore, we will keep the cubic model as well as keep
stay of 120 in the main results.

## Limitations

These are observational records. The gaps we estimate show how charges
differ across groups after controlling for severity, length of stay, and
region, but they cannot show why. We describe gaps, not discrimination.

Total charges are the amounts hospitals bill, not what insurers pay or
what patients owe, and costs averaged only about 28% of charges. A gap
in charges is not necessarily a gap in out-of-pocket cost. Small,
non-random sample. We used a filtered export of 1,000 adult discharges
from a file of about 2.2 million. The export was somewhat clustered (for
example, the share of Extreme-severity stays was higher in the first
rows), so results may not represent all of New York. Our estimates are
imprecise for small groups: only about 140 Black/African American
patients and 85 patients aged 18-29 were in the sample, and the
confidence intervals are wide. Scope. We excluded newborns and children,
so results apply to adult inpatient stays only.

We did not control for specific diagnoses or procedures, hospital size
or type, or hospital pricing policies. We included region as a partial
control, but stays at the same hospital are probably more alike than our
model assumes, which can make our confidence intervals too narrow.

Age is available only in five brackets, race has broad categories (with
multi-racial patients combined into “Other Race”), and small payer
categories were combined into “Other.”

One stay had a very high Cook’s distance (11.2). Refitting without it
left the polynomial terms significant and changed the estimated gaps by
about 1.5 percentage points or less, so our conclusions are not
sensitive to it.

## Conclusion

The analysis focused on adult inpatients with comparable illness
severity and length of stay and how much do total hospital charges
differ by race, age group, sex, and primary payer, and which gap is
largest? We modeled log total charges using multiple linear regression
and polynomial regression. Adding polynomial terms for length of stay
improved the model (adjusted R-Squared rose from 0.540 to 0.598, and
test RMSE fell from 0.657 to 0.626 on the log scale), and we selected
the cubic model. After controlling for severity, length of stay, and
region:

Payer had the strongest association with charges among the four factors
of interest. Medicaid stays were about 17% lower than Medicare stays
(95% CI: -28% to -5%), and private insurance stays were about 16% higher
(95% CI: -1% to +36%).

Age showed the largest single gap: patients 70 or older had charges
about 28% higher than those aged 18-29 (95% CI: +6% to +55%), though
with considerable uncertainty. Race showed weak evidence of a gap.
Charges for Black patients were about 12% lower than for White patients,
but the interval reaches zero.

Sex showed no meaningful gap (+0.4%, 95% CI: -8% to +10%). Clinical and
geographic factors mattered more than any demographic factor. Length of
stay, hospital region, and illness severity had the strongest
associations. For example, stays in New York City were about 125% higher
than in Capital/Adirondacks, and Extreme severity was \[about 71%\]
higher than Minor.

Through this analysis, I can concluded that policymakers should look
first at regional and payer-level differences in billing, since those
were larger than differences by patient demographics, and examine
whether the downstate premium reflects costs or pricing practices.
Hospital administrators can use the severity- and stay-adjusted
estimates as a benchmark for expected charges, and flag stays that fall
far from it. Researchers should replicate this on the full 2.2 million
records, add diagnosis and procedure information, and use actual
payments rather than charges, to see whether the payer and age gaps hold
up.

## Deployment

Because out goal is inference, deployment means making the analysis
reproducible and usable by potential stakeholder. The notebook loads the
data from the project’s GitHub repository, runs every step from cleaning
to modeling. It can be run in Posit Could. The model should not be used
to predict individual charges, only to identify groups and regions where
billing patterns warrant closer review.

## More Information
**Presentation Video**
[![Watch Presentation](https://img.shields.io/badge/Watch%20Tutorial-YouTube-red?logo=youtube)](https://youtu.be/66-oZ15-4xc)

**Tutorial Video**
[![Watch Tutorial](https://img.shields.io/badge/Watch%20Tutorial-YouTube-red?logo=youtube)](https://youtu.be/e-4tTZhtnrM)

**Posit Cloud Notebook**
[![Open in Posit Cloud](https://img.shields.io/badge/Open%20in-Posit%20Cloud-75AADB?logo=rstudio&logoColor=white)](https://posit.cloud/content/13490572)

**GitHub IO Page**
[GitHub Repository](https://github.com/desmckenzie/Data-Science-Final-Project.git)
