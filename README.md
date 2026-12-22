# Hospital Readmission Prediction

An R machine-learning project that predicts whether a unique patient with diabetes will be readmitted to a hospital within 30 days.

## Objective and target

The original UCI `readmitted` field contains three categories: `<30`, `>30`, and `NO`. This project performs **binary classification**:

- Positive class (`1`): readmitted within 30 days (`<30`)
- Negative class (`0`): readmitted after 30 days (`>30`) or not readmitted (`NO`)

This binary target is deliberate; the models and metrics do not represent a three-class prediction task.

## Dataset

- Source: [UCI Machine Learning Repository — Diabetes 130-US Hospitals for Years 1999-2008](https://archive.ics.uci.edu/dataset/296/diabetes+130-us+hospitals+for+years+1999-2008)
- Download archive: [UCI dataset ZIP](https://archive.ics.uci.edu/static/public/296/diabetes+130-us+hospitals+for+years+1999-2008.zip)
- Dataset size: 101,766 encounters and 50 columns
- Source target counts: 11,357 `<30`, 35,545 `>30`, and 54,864 `NO`

The dataset covers care at 130 US hospitals and integrated delivery networks from 1999 through 2008. It contains demographic and clinical information and has missing values. It is retrospective, reflects historical care and coding practices, and may not represent current patients or hospitals. Raw CSVs and the downloaded archive are excluded from Git; the pipeline downloads them locally when they are absent.

## Methodology

1. Treat `?` and empty strings as missing values.
2. Keep the first encounter per patient to avoid placing repeat records for the same patient in both train and test splits.
3. Exclude encounter and patient identifiers, weight, payer code, medical specialty, and the original target field from predictors.
4. Create an 80/20 stratified train/test split before fitting preprocessing steps.
5. Estimate numeric medians, categorical levels, and high-cardinality grouping from training data only. Impute numeric values and encode categories; group less frequent category levels into `Other`.
6. Train Logistic Regression and a Decision Tree. The original evaluation uses a 0.50 threshold.
7. For the improved comparison, use positive-class weighting and tune classification thresholds against a stratified validation split drawn only from the training portion. The held-out test set is not used to select thresholds.

## Evaluation results

The 14,304-row held-out test set results below are reproduced in `outputs/original_vs_improved_comparison.csv`.

| Model and approach | Threshold | Accuracy | Precision | Recall | F1 | ROC-AUC |
|---|---:|---:|---:|---:|---:|---:|
| Logistic Regression, original | 0.50 | 0.91184 | 0.42857 | 0.00477 | 0.00943 | 0.63542 |
| Decision Tree, original | 0.50 | 0.91198 | 0.00000 | 0.00000 | 0.00000 | 0.63118 |
| Logistic Regression, weighted and tuned | 0.62 | 0.83117 | 0.16512 | 0.22637 | 0.19095 | 0.63220 |
| Decision Tree, weighted and tuned | 0.56 | 0.75308 | 0.16125 | 0.42971 | 0.23450 | 0.65053 |

Class weighting and threshold tuning increase positive-class recall, with more false positives and lower accuracy. Accuracy alone is misleading for this imbalanced target. See the saved confusion matrices and ROC charts in `outputs/`.

**The selected thresholds and all model predictions are experimental and have not been clinically validated. They are not suitable for clinical decision-making.** The validation procedure selects thresholds by F1 on this dataset; it does not establish a safe or useful clinical operating point.

## Run the project

Run from the repository root in an environment with R and `Rscript` available:

```bash
Rscript R/run_all.R
```

The pipeline downloads the UCI ZIP archive into `data/` and extracts the CSV files when `data/diabetic_data.csv` is missing. Required R packages are checked and installed into the user library when needed. The scripts regenerate preprocessing data, model metrics, charts, and comparisons under `outputs/`.

Individual scripts are in `R/`. Outputs include target distribution, original and weighted confusion matrices and ROC curves, feature-importance CSVs, and model comparison CSVs.

## Limitations

- The data is retrospective and spans 1999-2008; contemporary care and populations may differ.
- This task combines `>30` and `NO` into one negative class, so it does not distinguish delayed readmission from no readmission.
- Only the first encounter per patient is retained, which avoids patient-level split leakage but discards temporal encounter information.
- The target is imbalanced. Even the improved models have modest precision; many predicted positives are false alarms.
- AUC evaluates ranking across thresholds and does not by itself identify a useful decision threshold.
- Demographic attributes may encode inequities; fairness and subgroup performance need further analysis.
- This project is educational and is not a clinical tool. No threshold, prediction, or model has clinical validation.
