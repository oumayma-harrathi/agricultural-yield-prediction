# Agricultural Yield Prediction Pipeline

End-to-end machine learning pipeline for predicting crop yields using climate and agricultural data.

## Project Overview

This project demonstrates the fundamentals of ML pipeline design for classical machine learning:
- Multi-source data integration (FAO yields, rainfall, temperature, pesticides)
- Rigorous preprocessing (one-hot encoding, normalization, feature engineering)
- Model comparison (Random Forest vs Gradient Boosting)
- Artifact persistence for production deployment
- Interactive Shiny dashboard for real-time predictions

## Architecture
```
Data Sources → Integration → Preprocessing → Training → Evaluation → Deployment
     ↓              ↓             ↓              ↓           ↓            ↓
  4 CSVs      Inner Joins   One-Hot + Scale   RF + GBM    RMSE/R²   Shiny App
```

## Project Structure
```
.
├── pipeline_ml.R              # Main ML pipeline
├── shiny_dashboard.R          # Interactive prediction interface
├── yield.csv                  # Crop yield data (FAO)
├── rainfall.csv               # Precipitation data
├── temp.csv                   # Temperature data
├── pesticides.csv             # Pesticide usage data
├── best_model.rds             # Trained model (generated)
├── scaler.rds                 # Normalization parameters (generated)
├── feature_names.rds          # Feature metadata (generated)
└── README.md
```

## Installation

### Prerequisites
- R >= 4.0
- RStudio (recommended)

### Required R Packages
```r
install.packages(c(
  "tidyverse", "caret", "fastDummies",
  "randomForest", "gbm", "Metrics",
  "shiny", "shinydashboard", "DT", "plotly"
))
```

## Usage

### 1. Train the Model
```bash
Rscript pipeline_ml.R
```

This will:
- Load and merge the four data sources
- Apply preprocessing transformations
- Train Random Forest and Gradient Boosting models
- Select the best model based on RMSE
- Save artifacts (model, scaler, feature names)

### 2. Launch the Dashboard
```r
# In R console
shiny::runApp("shiny_dashboard.R")
```

Access the dashboard at `http://127.0.0.1:xxxx`

## Pipeline Stages

### 1. Data Integration
Merge four heterogeneous data sources using inner joins with explicit many-to-many relationships.

### 2. One-Hot Encoding
Transform categorical variables (countries, crops) into binary sparse representation with `remove_first_dummy=FALSE` for tree-based algorithms.

### 3. Feature Name Sanitization
Apply `make.names()` to ensure R formula compatibility and prevent parsing errors.

### 4. Min-Max Normalization
Scale all features to [0,1] range using `preProcess(method="range")`. Parameters computed on train set only to prevent data leakage.

### 5. Train/Test Split
Stratified 80/20 split using `createDataPartition` to preserve target distribution.

### 6. Model Training & Comparison
Train Random Forest and Gradient Boosting, evaluate with RMSE and R², select best performer.

### 7. Artifact Persistence
Save model, scaler, and feature metadata for reproducible predictions.

## Key Design Decisions

**Why Random Forest AND Gradient Boosting?**
- RF: Robust baseline, minimal tuning required
- GBM: Higher accuracy potential, requires careful hyperparameter selection
- Automated selection based on test RMSE avoids subjective bias

**Why Save Preprocessing Artifacts?**
Production predictions require identical transformations to training data. The `scaler.rds` object encapsulates min/max parameters computed exclusively on the train set, preventing data leakage during inference.

**Why `remove_first_dummy=FALSE`?**
Tree-based algorithms don't suffer from multicollinearity. Including all dummy variables simplifies inference and improves interpretability.

## Results

Model performance metrics are saved in `model_comparison_results.csv`:

| Model | Test RMSE | Test R² |
|-------|-----------|---------|
| Random Forest | [value] | [value] |
| Gradient Boosting | [value] | [value] |

## Limitations

This project is intentionally simple to demonstrate pipeline fundamentals:
- No cross-validation or hyperparameter tuning
- No handling of unknown categories in production
- No feature engineering (interactions, derived variables)
- No model monitoring or drift detection

## Future Enhancements

- Advanced feature engineering (polynomial features, interactions)
- Hyperparameter optimization with cross-validation
- REST API deployment (plumber package)
- Model monitoring dashboard
- MLflow integration for experiment tracking

## Tech Stack

- **Language**: R 4.x
- **ML Framework**: caret, randomForest, gbm
- **Data Processing**: tidyverse, dplyr, fastDummies
- **Deployment**: Shiny, shinydashboard
- **Metrics**: Metrics package

## What This Project Demonstrates

1. **Pipeline Architecture**: Structured workflow from raw data to deployed model
2. **Data Leakage Prevention**: Strict temporal separation of train/test transformations
3. **Reproducibility**: Artifact persistence enables consistent predictions
4. **Model Selection**: Evidence-based comparison rather than subjective preference
5. **Production Readiness**: Dashboard demonstrates end-to-end operationalization

## Learning Objectives

This project serves as a reference implementation for:
- Building reproducible ML pipelines
- Preventing common pitfalls (data leakage, inconsistent preprocessing)
- Structuring projects for maintainability
- Deploying models with interactive interfaces


