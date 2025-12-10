# Agricultural Yield Prediction Pipeline

End-to-end ML pipeline for predicting crop yields using climate and agricultural data with interactive Shiny dashboard.

## Project Goal

Build a production-ready machine learning system that predicts agricultural yields from multi-source data (FAO yields, rainfall, temperature, pesticides). The project demonstrates rigorous pipeline design, automated model selection, and deployment via interactive web interface.

## Architecture

**Data Pipeline**:
```
4 CSV Sources → Inner Joins → One-Hot Encoding → Min-Max Normalization → Train/Test Split
```

**Model Comparison**:
```
Random Forest (100 trees) vs Gradient Boosting (100 trees, depth=4)
    ↓
Evaluate: RMSE & R²
    ↓
Auto-select best performer
    ↓
Save artifacts (model, scaler, feature_names)
```

**Deployment**:
```
Shiny Dashboard → Load artifacts → Reconstruct features → Predict in real-time
```

## Key Features

- **Multi-source integration**: Joins 4 heterogeneous datasets (yields, rainfall, temperature, pesticides)
- **Robust preprocessing**: One-hot encoding, name sanitization, min-max normalization
- **Model comparison**: Automated benchmarking of Random Forest vs Gradient Boosting
- **Artifact persistence**: Saves model, scaler, and feature metadata for reproducibility
- **Interactive dashboard**: Modern Shiny UI with 3D visualizations and sensitivity analysis

## Installation & Usage

```bash
# Install R packages
Rscript -e "install.packages(c('tidyverse', 'caret', 'fastDummies', 'randomForest', 'gbm', 'Metrics', 'shiny', 'shinydashboard', 'plotly'))"

# Run ML pipeline
Rscript pipeline_ml.R

# Launch dashboard
Rscript shiny_dashboard_moderne.R
```

Access dashboard at `http://127.0.0.1:xxxx`

## Questions Worth Exploring

### On Data Integration

**Why inner joins instead of left/outer joins?**  
Inner joins ensure complete observations (all features present). But this discards countries/years with partial data. Would imputation be better?  
→ [Handling Missing Data in ML](https://www.jmlr.org/papers/v8/saar-tsechansky07a.html)

**Why many-to-many relationships?**  
Multiple crops per country-year create cartesian products. Does this artificially inflate dataset size? Should data be aggregated first?  
→ [Data Leakage in Time Series](https://arxiv.org/abs/2012.09258)

**How to handle data quality issues?**  
FAO data has inconsistent reporting (missing years, changed definitions). Should outliers be filtered? How?  
→ [Data Quality Framework](https://direct.mit.edu/qss/article/1/1/426/15572)

### On Feature Engineering

**Why remove_first_dummy=FALSE for tree-based models?**  
Linear models require dropping one dummy to avoid multicollinearity. Trees don't suffer from this. But does including all dummies increase memory/computation unnecessarily?  
→ [Categorical Encoding Strategies](https://arxiv.org/abs/2104.03658)

**Why make.names() for column sanitization?**  
R formula syntax breaks on special characters. But this creates ugly names (`Côte.d.Ivoire`). Would numeric IDs + lookup table be cleaner?  
→ [Feature Engineering Best Practices](https://bookdown.org/max/FES/)

**Why normalize features for tree-based models?**  
Decision trees are scale-invariant. Normalization seems unnecessary. Is this over-engineering, or does it help future model extensions?  
→ [Do We Need Feature Scaling?](https://scikit-learn.org/stable/auto_examples/preprocessing/plot_all_scaling.html)

### On Model Selection

**Why Random Forest vs Gradient Boosting instead of XGBoost/LightGBM?**  
Modern libraries are faster and more accurate. But base R implementations are more reproducible. Is simplicity worth the performance gap?  
→ [Benchmarking Tree-Based Models](https://arxiv.org/abs/2207.08815)

**Why only 2 models compared?**  
Could compare 5-10 algorithms (SVM, neural nets, linear regression). Why limit to tree ensembles?  
→ [No Free Lunch Theorem](https://ti.arc.nasa.gov/m/profile/dhw/papers/78.pdf)

**Why RMSE as selection criterion instead of R²?**  
RMSE has units (hg/ha), R² is dimensionless. For domain experts, which is more interpretable?  
→ [Choosing Regression Metrics](https://towardsdatascience.com/metrics-to-evaluate-your-machine-learning-algorithm-f10ba6e38234)

**Why ntree=100 and not 500?**  
Computational cost vs accuracy gain. Does the learning curve plateau at 100 trees, or would more trees help?  
→ [Random Forest Convergence](https://www.stat.berkeley.edu/~breiman/randomforest2001.pdf)

### On Deployment

**Why Shiny instead of Flask/FastAPI?**  
Shiny keeps everything in R ecosystem. But Python APIs are more production-standard. When is Shiny appropriate for deployment?  
→ [Shiny Production Best Practices](https://engineering-shiny.org/)

**Why load full model for each prediction?**  
Dashboard loads `best_model.rds` once at startup. For high-traffic apps, would a model server (TensorFlow Serving, MLflow) be better?  
→ [Model Serving Architectures](https://arxiv.org/abs/2007.14062)

**How to handle concept drift?**  
Climate change means historical relationships may not hold. Should the model retrain periodically? How to detect drift?  
→ [Monitoring ML in Production](https://arxiv.org/abs/2009.09960)

### On Pipeline Design

**Why separate training and dashboard scripts?**  
Modularity vs simplicity tradeoff. Could everything be in one file? When does separation become necessary?  
→ [Software Engineering for ML](https://arxiv.org/abs/2209.09125)

**Why save 3 artifacts (model, scaler, feature_names)?**  
Could combine into single .RData file. Is granular saving better for debugging or overkill?  
→ [MLOps Best Practices](https://ml-ops.org/)

## Potential Enhancements

**Add Cross-Validation**  
Current train/test split is single 80/20. Implement k-fold CV to estimate variance of model performance.

**Feature Importance Analysis**  
Extract `importance()` from Random Forest. Which features (rainfall, temperature, country) drive predictions most?

**Hyperparameter Tuning**  
Use `caret::train()` with grid search for `ntree`, `mtry`, `interaction.depth`. Can tuning improve RMSE by >5%?

**Time Series Validation**  
Current split is random. For production, should train on historical years and test on future years?

**Ensemble Stacking**  
Combine RF and GBM predictions via meta-learner. Does ensemble outperform single best model?

**Confidence Intervals**  
Quantile regression forests provide prediction intervals. How wide are they for different input ranges?

**Geospatial Features**  
Add latitude/longitude, soil type, elevation. Do geographic features improve beyond country dummies?

**Deep Learning Baseline**  
Compare against simple neural network. Do tree-based models outperform on this tabular data?

## Key Learnings

**Pipeline Rigour Matters**: Consistent preprocessing (train scaler on train set only, apply to test) prevents data leakage and ensures production predictions match evaluation metrics.

**Artifact Persistence Enables Deployment**: Saving model, scaler, and feature metadata transforms experimental notebook into deployable system.

**Tree Ensembles Excel on Tabular Data**: For structured data with categorical and numerical features, Random Forest and Gradient Boosting often outperform neural networks with less tuning.

**Interactive Dashboards Add Value**: Shiny interface makes ML accessible to non-technical stakeholders (agronomists, policymakers) who can explore scenarios interactively.

## Dashboard Features

- **Model Comparison**: Interactive plots of RMSE and R² for both algorithms
- **Real-Time Prediction**: Input country, crop, climate variables → get yield prediction
- **Sensitivity Analysis**: Visualize how varying rainfall/temperature affects predictions
- **Educational Content**: Explains Random Forest (parallel voting) vs Gradient Boosting (sequential error correction)
- **3D Visualizations**: Explore rainfall × temperature × yield relationships in 3D space

## References

**Machine Learning Pipelines**
- [Machine Learning Design Patterns (Lakshmanan et al., 2020)](https://www.oreilly.com/library/view/machine-learning-design/9781098115777/)
- [Building ML Powered Applications (Ameisen, 2020)](https://www.oreilly.com/library/view/building-machine-learning/9781492045106/)

**Tree-Based Ensembles**
- [Random Forests (Breiman, 2001)](https://www.stat.berkeley.edu/~breiman/randomforest2001.pdf)
- [Greedy Function Approximation: A Gradient Boosting Machine (Friedman, 2001)](https://projecteuclid.org/euclid.aos/1013203451)

**Feature Engineering**
- [Feature Engineering and Selection (Kuhn & Johnson, 2019)](http://www.feat.engineering/)
- [Categorical Encoding Methods](https://arxiv.org/abs/2104.03658)

**MLOps & Deployment**
- [Machine Learning Operations (ml-ops.org)](https://ml-ops.org/)
- [Engineering Shiny (Fay et al., 2021)](https://engineering-shiny.org/)

**Agricultural ML Applications**
- [Machine Learning in Agriculture: A Review (Liakos et al., 2018)](https://www.mdpi.com/1424-8220/18/8/2674)
- [FAO Statistical Database](http://www.fao.org/faostat/)

---

**Note**: This pipeline uses classical ML (tree ensembles) which often outperforms deep learning on small-to-medium tabular datasets. For production, consider adding monitoring, A/B testing, and automated retraining.