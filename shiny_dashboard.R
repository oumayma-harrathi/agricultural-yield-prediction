# shiny_dashboard.R
# Dashboard interactif pour le pipeline de rendement agricole

# Charger TOUS les packages nécessaires
packages <- c(
  "shiny", "shinydashboard", "DT", "plotly",
  "dplyr", "readr", "caret", "randomForest"
)

for (pkg in packages) {
  if (!require(pkg, character.only = TRUE, quietly = TRUE)) {
    install.packages(pkg, repos = "https://cran.rstudio.com/")
  }
  library(pkg, character.only = TRUE, warn.conflicts = FALSE)
}

# Vérifier que les artefacts existent
required_files <- c(
  "model_comparison_results.csv",
  "best_model.rds",
  "scaler.rds",
  "feature_names.rds"
)

if (!all(file.exists(required_files))) {
  stop("❌ Exécutez d'abord 'pipeline_ml.R' pour générer tous les fichiers nécessaires.")
}

# Charger les artefacts
results_df <- read.csv("model_comparison_results.csv", stringsAsFactors = FALSE)
best_model <- readRDS("best_model.rds")
scaler     <- readRDS("scaler.rds")
feature_names <- readRDS("feature_names.rds")

# Extraire pays et cultures
country_cols <- grep("^Country_", feature_names, value = TRUE)
crop_cols    <- grep("^Item_", feature_names, value = TRUE)

# Fonction pour afficher des noms lisibles
clean_label <- function(x) {
  x <- gsub("^Country_", "", x)
  x <- gsub("^Item_", "", x)
  x <- gsub("\\.", " ", x)      # "Burkina.Faso" → "Burkina Faso"
  x <- gsub("_", " ", x)        # au cas où
  trimws(gsub("  +", " ", x))   # nettoyer les espaces doubles
}

countries <- sort(clean_label(country_cols))
crops     <- sort(clean_label(crop_cols))

# UI
ui <- dashboardPage(
  skin = "green",
  dashboardHeader(title = "🌾 Prédiction Rendement Agricole"),
  dashboardSidebar(
    sidebarMenu(
      menuItem("📊 Résultats", tabName = "results", icon = icon("chart-bar")),
      menuItem("🔮 Prédire", tabName = "predict", icon = icon("bolt"))
    )
  ),
  dashboardBody(
    tabItems(
      tabItem(
        tabName = "results",
        h2("Performance des Modèles"),
        fluidRow(
          valueBox(round(min(results_df$Test_RMSE), 2), "Meilleur RMSE", icon = icon("line-chart"), color = "olive"),
          valueBox(round(max(results_df$Test_R2), 3), "Meilleur R²", icon = icon("percentage"), color = "teal"),
          valueBox(results_df$Model[which.min(results_df$Test_RMSE)], "Meilleur Modèle", icon = icon("crown"), color = "purple")
        ),
        fluidRow(
          box(
            title = "Tableau de comparaison",
            width = 12,
            status = "primary",
            solidHeader = TRUE,
            DTOutput("results_table")
          )
        )
      ),
      
      tabItem(
        tabName = "predict",
        h2("Prédiction Interactive"),
        fluidRow(
          box(
            title = "Paramètres",
            width = 6,
            status = "primary",
            solidHeader = TRUE,
            selectInput("country", "Pays", choices = countries),
            selectInput("crop", "Culture", choices = crops),
            numericInput("rain", "Pluie (mm/an)", value = 1000, min = 0, max = 5000),
            numericInput("temp", "Température (°C)", value = 20, min = -10, max = 50),
            numericInput("pest", "Pesticides (tonnes)", value = 100, min = 0, max = 10000),
            actionButton("go_pred", "🔮 Prédire", class = "btn-success btn-lg", style = "margin-top:10px;")
          ),
          box(
            title = "Résultat",
            width = 6,
            status = "success",
            solidHeader = TRUE,
            verbatimTextOutput("pred_result")
          )
        )
      )
    )
  )
)

# Serveur
server <- function(input, output, session) {
  
  output$results_table <- renderDT({
    datatable(results_df, options = list(pageLength = 5))
  })
  
  observeEvent(input$go_pred, {
    # Créer un vecteur de features (initialisé à 0)
    new_vec <- rep(0, length(feature_names))
    names(new_vec) <- feature_names
    
    # Recréer les noms exacts tels qu'encodés (avec make.names)
    country_key <- make.names(paste0("Country_", input$country))
    crop_key    <- make.names(paste0("Item_", input$crop))
    
    if (country_key %in% names(new_vec)) new_vec[country_key] <- 1
    if (crop_key %in% names(new_vec))    new_vec[crop_key]    <- 1
    
    # Remplir les variables numériques
    new_vec["average_rain_fall_mm_per_year"] <- input$rain
    new_vec["pesticides_tonnes"] <- input$pest
    new_vec["avg_temp"] <- input$temp
    
    # Transformer en data.frame
    new_df <- as.data.frame(t(new_vec))
    
    # Normaliser (grâce à caret)
    new_scaled <- predict(scaler, new_df)
    
    # Prédire (grâce à randomForest)
    pred_val <- predict(best_model, new_scaled)
    
    output$pred_result <- renderText({
      paste("Rendement prédit :\n", round(pred_val, 2), "hg/ha")
    })
  })
}

# Lancer l'application
shinyApp(ui = ui, server = server)