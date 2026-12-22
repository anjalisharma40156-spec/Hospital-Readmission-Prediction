# Hospital Readmission Prediction

An end-to-end machine learning project using R to predict early hospital readmission among patients with diabetes. The project compares Logistic Regression and Decision Tree models and evaluates the impact of class weighting and threshold tuning on minority-class detection.

## Project Objective

The objective is to identify patients who may be readmitted to a hospital within 30 days using historical hospital encounter data.

## Dataset

**Source:** [UCI Machine Learning Repository – Diabetes 130-US Hospitals](https://archive.ics.uci.edu/dataset/296/diabetes+130-us+hospitals+for+years+1999-2008)

- Dataset size: 101,766 encounters and 50 columns.
- Coverage: 130 US hospitals and integrated delivery networks.
- Period: 1999–2008.

### Target Definition

The original `readmitted` variable contains three categories:

- `<30`: Readmitted within 30 days — Positive class (1).
- `>30`: Readmitted after 30 days.
- `NO`: Not readmitted.

For this project, binary classification is used:

- **Positive (1):** `<30`
- **Negative (0):** `>30` or `NO`

Original target distribution:

| Category | Encounters |
|---|---:|
| `<30` | 11,357 |
| `>30` | 35,545 |
| `NO` | 54,864 |

The binary definition is deliberate. This project does not perform three-class classification.

Raw dataset files are excluded from GitHub. The pipeline downloads and extracts the dataset locally when required.

## Tools and Technologies

- R
- Logistic Regression
- Decision Tree
- Data preprocessing
- Class weighting
- Threshold tuning
- ROC and AUC
- Confusion matrix
- Git and GitHub

## Methodology

1. Handle missing values, including `?` and empty strings.
2. Retain the first encounter per patient to reduce patient-level leakage between training and test sets.
3. Exclude identifiers and selected non-predictive fields.
4. Create a stratified 80:20 training and test split.
5. Fit preprocessing steps using training data only.
6. Train Logistic Regression and Decision Tree models.
7. Apply positive-class weighting to address class imbalance.
8. Tune classification thresholds using a validation subset of the training data.
9. Evaluate the final models on the held-out test set.

## Model Evaluation

The following results are from the held-out test set.

| Model | Threshold | Accuracy | Precision | Recall | F1-score | ROC-AUC |
|---|---:|---:|---:|---:|---:|---:|
| Logistic Regression (Original) | 0.50 | 0.91184 | 0.42857 | 0.00477 | 0.00943 | 0.63542 |
| Decision Tree (Original) | 0.50 | 0.91198 | 0.00000 | 0.00000 | 0.00000 | 0.63118 |
| Weighted Logistic Regression | 0.62 | 0.83117 | 0.16512 | 0.22637 | 0.19095 | 0.63220 |
| Weighted Decision Tree | 0.56 | 0.75308 | 0.16125 | 0.42971 | 0.23450 | 0.65053 |

### Key Findings

- The original models achieved high accuracy but very low positive-class recall.
- Class weighting and threshold tuning improved the detection of early readmissions.
- The Weighted Decision Tree achieved the highest recall of 42.97%.
- Improved recall came with more false positives and lower accuracy.
- Accuracy alone is not sufficient for evaluating an imbalanced classification problem.

The selected thresholds were tuned using training-validation data, not the held-out test set.

**Clinical limitation:** The thresholds and predictions are experimental and have not been clinically validated. The models must not be used for clinical decision-making.

## Project Structure

```text
Hospital-Readmission-Prediction/
│
├── R/
│   ├── download_dataset.R
│   ├── inspect_dataset.R
│   ├── inspect_target.R
│   ├── preprocess_data.R
│   ├── train_logistic.R
│   ├── train_decision_tree.R
│   ├── improve_models.R
│   ├── compare_models.R
│   ├── check_dependencies.R
│   ├── check_syntax.R
│   ├── verify_preprocessing.R
│   └── run_all.R
│
├── outputs/
│   ├── Model metrics
│   ├── ROC curves
│   ├── Confusion matrices
│   ├── Feature importance
│   └── Model comparisons
│
├── data/             # Downloaded locally; raw data excluded from Git
├── .gitignore
├── .gitattributes
└── README.md
```

## How to Run

### Requirements

- R installed
- Rscript available in the system PATH
- Internet connection for the initial dataset download

### Run the complete pipeline

Open a terminal in the project root and execute:

```bash
Rscript R/run_all.R
```

The pipeline downloads and extracts the dataset when necessary, checks required packages, performs preprocessing, trains the models, and generates evaluation results.

Generated charts, metrics and comparison files are saved in the `outputs/` directory.

## Limitations

- The dataset is historical and covers 1999–2008.
- The project combines delayed readmission and no readmission into one negative class.
- Retaining only the first encounter per patient discards later encounter information.
- The positive class is imbalanced, and the improved models still have limited precision.
- AUC measures ranking performance and does not establish a clinically useful threshold.
- Demographic attributes may introduce fairness concerns; subgroup evaluation is needed.

## Disclaimer

This is an educational machine learning project developed for academic and portfolio purposes. It is not a clinically validated system and must not be used to make medical decisions.
