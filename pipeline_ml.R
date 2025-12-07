#!/usr/bin/env Rscript
# ========================================
# PIPELINE ML COMPLET - RENDEMENT AGRICOLE
# ========================================

# Installation et chargement des packages
packages <- c(
  "tidyverse", "caret", "fastDummies",
  "randomForest", "gbm", "e1071", "rpart",
  "Metrics", "ggplot2", "gridExtra"
)

for (pkg in packages) {
  if (!require(pkg, character.only = TRUE, quietly = TRUE)) {
    cat("Installation de", pkg, "...\n")
    install.packages(pkg, repos = "https://cran.rstudio.com/")
    library(pkg, character.only = TRUE)
  }
}

cat("\n")
cat("=====================================================\n")
cat("   PARTIE 1: CHARGEMENT ET FUSION DES DONNÉES       \n")
cat("=====================================================\n\n")

# ========================================
# CHARGEMENT ET NETTOYAGE CIBLÉ
# ========================================

cat("=== CHARGEMENT ET NETTOYAGE ===\n")

# 1. Yield data
df_yield <- read.csv("yield.csv", stringsAsFactors = FALSE) %>%
  select(Year, Area, Item, Value) %>%
  rename(hg_ha_yield = Value)
cat("✓ yield.csv chargé:", nrow(df_yield), "lignes\n")

# 2. Rainfall data
df_rain <- read.csv("rainfall.csv", stringsAsFactors = FALSE)
names(df_rain) <- trimws(names(df_rain))
df_rain <- df_rain %>%
  select(Year, Area, average_rain_fall_mm_per_year) %>%
  mutate(average_rain_fall_mm_per_year = as.numeric(average_rain_fall_mm_per_year)) %>%
  drop_na()
cat("✓ rainfall.csv chargé:", nrow(df_rain), "lignes\n")

# 3. Pesticides data
df_pes <- read.csv("pesticides.csv", stringsAsFactors = FALSE)
names(df_pes) <- trimws(names(df_pes))
df_pes <- df_pes %>%
  select(Year, Area, Value) %>%
  rename(pesticides_tonnes = Value) %>%
  mutate(pesticides_tonnes = as.numeric(pesticides_tonnes)) %>%
  drop_na()
cat("✓ pesticides.csv chargé:", nrow(df_pes), "lignes\n")

# 4. Temperature data
df_temp <- read.csv("temp.csv", stringsAsFactors = FALSE)
names(df_temp) <- trimws(names(df_temp))
df_temp <- df_temp %>%
  rename(Area = country, Year = year) %>%
  select(Year, Area, avg_temp) %>%
  mutate(avg_temp = as.numeric(avg_temp)) %>%
  drop_na()
cat("✓ temp.csv chargé:", nrow(df_temp), "lignes\n\n")

# ========================================
# FUSION
# ========================================

cat("=== FUSION DES DATASETS ===\n")

yield_df <- df_yield %>%
  inner_join(df_rain, by = c("Year", "Area"), relationship = "many-to-many") %>%
  inner_join(df_pes, by = c("Year", "Area"), relationship = "many-to-many") %>%
  inner_join(df_temp, by = c("Year", "Area"), relationship = "many-to-many")

cat("✓ Dataset fusionné:", nrow(yield_df), "lignes\n\n")

# ========================================
# ONE-HOT ENCODING + NETTOYAGE DES NOMS
# ========================================

cat("=== ONE-HOT ENCODING ===\n")
yield_df_onehot <- dummy_cols(
  yield_df,
  select_columns = c("Area", "Item"),
  remove_first_dummy = FALSE,
  remove_selected_columns = TRUE
)

# Renommer Area_ → Country_
names(yield_df_onehot) <- gsub("^Area_", "Country_", names(yield_df_onehot))

# 🔑 CORRECTION CLÉ : rendre les noms compatibles avec les formules R
names(yield_df_onehot) <- make.names(names(yield_df_onehot), unique = TRUE)

cat("Dimensions après encoding:", dim(yield_df_onehot), "\n\n")

# ========================================
# SÉPARATION FEATURES / LABEL
# ========================================

label <- yield_df_onehot$hg_ha_yield
features <- yield_df_onehot %>%
  select(-hg_ha_yield, -Year)


# Sauvegarder les noms des colonnes pour le dashboard
saveRDS(names(features), "feature_names.rds")

# Vérifier que tout est numérique
if (!all(sapply(features, is.numeric))) {
  bad <- names(features)[!sapply(features, is.numeric)]
  stop("Colonnes non numériques détectées :", paste(bad, collapse = ", "))
}

cat("Features:", ncol(features), "colonnes | Label:", length(label), "obs\n\n")

# ========================================
# NORMALISATION
# ========================================

preproc <- preProcess(features, method = c("range"))
features_scaled <- predict(preproc, features)

# ========================================
# TRAIN/TEST SPLIT
# ========================================

set.seed(42)
idx <- createDataPartition(label, p = 0.8, list = FALSE)
X_train <- features_scaled[idx, ]
X_test  <- features_scaled[-idx, ]
y_train <- label[idx]
y_test  <- label[-idx]

train_data <- as.data.frame(X_train); train_data$target <- y_train
test_data  <- as.data.frame(X_test);  test_data$target  <- y_test

# ========================================
# ENTRAÎNEMENT
# ========================================

cat("=== ENTRAÎNEMENT DES MODÈLES ===\n")

# Random Forest
model_rf <- randomForest(target ~ ., data = train_data, ntree = 100, importance = TRUE)
pred_rf <- predict(model_rf, test_data)
rmse_rf <- Metrics::rmse(y_test, pred_rf)
r2_rf   <- cor(y_test, pred_rf)^2

# GBM
model_gbm <- gbm(target ~ ., data = train_data, distribution = "gaussian",
                 n.trees = 100, interaction.depth = 4, shrinkage = 0.1, verbose = FALSE)
pred_gbm <- predict(model_gbm, test_data, n.trees = 100)
rmse_gbm <- Metrics::rmse(y_test, pred_gbm)
r2_gbm   <- cor(y_test, pred_gbm)^2

# Résultats
results_df <- data.frame(
  Model = c("Random Forest", "Gradient Boosting"),
  Test_RMSE = c(rmse_rf, rmse_gbm),
  Test_R2 = c(r2_rf, r2_gbm)
)

# Sauvegarde
write.csv(results_df, "model_comparison_results.csv", row.names = FALSE)

best_idx <- which.min(results_df$Test_RMSE)
best_name <- results_df$Model[best_idx]

if (best_name == "Gradient Boosting") {
  saveRDS(model_gbm, "best_model.rds")
} else {
  saveRDS(model_rf, "best_model.rds")
}
saveRDS(preproc, "scaler.rds")

cat("✅ Modèles entraînés et artefacts sauvegardés.\n\n")

# ========================================
# VISUALISATION
# ========================================

p1 <- ggplot(results_df, aes(x = reorder(Model, Test_RMSE), y = Test_RMSE)) +
  geom_col(fill = "steelblue") +
  geom_text(aes(label = round(Test_RMSE, 2)), hjust = -0.1) +
  coord_flip() + labs(title = "Test RMSE") + theme_minimal()

p2 <- ggplot(results_df, aes(x = reorder(Model, -Test_R2), y = Test_R2)) +
  geom_col(fill = "darkgreen") +
  geom_text(aes(label = round(Test_R2, 3)), hjust = -0.1) +
  coord_flip() + labs(title = "Test R²") + theme_minimal()

ggplot2::ggsave("model_comparison_rmse.png", p1, width = 8, height = 4, dpi = 120)
ggsave("model_comparison_r2.png", p2, width = 8, height = 4, dpi = 120)

cat("Fichiers générés :\n")
cat(" - model_comparison_results.csv\n")
cat(" - best_model.rds\n")
cat(" - scaler.rds\n")
cat(" - model_comparison_rmse.png\n")
cat(" - model_comparison_r2.png\n")
cat("\n🏆 Meilleur modèle :", best_name, "\n")