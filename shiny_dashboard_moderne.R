# shiny_dashboard_moderne.R
# Dashboard interactif MODERNE pour le pipeline de rendement agricole

# ========================================
# INSTALLATION & CHARGEMENT DES PACKAGES
# ========================================
packages <- c(
  "shiny", "shinydashboard", "DT", "plotly",
  "dplyr", "readr", "caret", "randomForest",
  "shinyWidgets", "htmltools", "ggplot2"
)

for (pkg in packages) {
  if (!require(pkg, character.only = TRUE, quietly = TRUE)) {
    install.packages(pkg, repos = "https://cran.rstudio.com/")
  }
  library(pkg, character.only = TRUE, warn.conflicts = FALSE)
}

# ========================================
# VÉRIFICATION DES FICHIERS
# ========================================

required_files <- c(
  "model_comparison_results.csv",
  "best_model.rds",
  "scaler.rds",
  "feature_names.rds",
  "yield.csv",
  "rainfall.csv",
  "temp.csv"
)

missing_files <- required_files[!file.exists(required_files)]
if (length(missing_files) > 0) {
  stop(paste("❌ Fichiers manquants:", paste(missing_files, collapse = ", "), 
             "\nExécutez d'abord 'pipeline_ml.R' pour générer tous les fichiers nécessaires."))
}

# ========================================
# CHARGEMENT DES ARTEFACTS
# ========================================

results_df <- read.csv("model_comparison_results.csv", stringsAsFactors = FALSE)
best_model <- readRDS("best_model.rds")
scaler     <- readRDS("scaler.rds")
feature_names <- readRDS("feature_names.rds")

# Extraire pays et cultures
country_cols <- grep("^Country_", feature_names, value = TRUE)
crop_cols    <- grep("^Item_", feature_names, value = TRUE)

clean_label <- function(x) {
  x <- gsub("^Country_", "", x)
  x <- gsub("^Item_", "", x)
  x <- gsub("\\.", " ", x)
  x <- gsub("_", " ", x)
  trimws(gsub("  +", " ", x))
}

countries <- sort(clean_label(country_cols))
crops     <- sort(clean_label(crop_cols))

# ========================================
# CSS PERSONNALISÉ MODERNE
# ========================================

custom_css <- tags$head(
  tags$style(HTML("
    @import url('https://fonts.googleapis.com/css2?family=Poppins:wght@300;400;600;700&display=swap');
    
    body {
      font-family: 'Poppins', sans-serif !important;
      background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    }
    
    .main-header .logo {
      font-weight: 700 !important;
      font-size: 24px !important;
      background: linear-gradient(135deg, #667eea 0%, #764ba2 100%) !important;
    }
    
    .content-wrapper {
      background: transparent !important;
    }
    
    .box {
      border-radius: 15px !important;
      box-shadow: 0 10px 30px rgba(0,0,0,0.2) !important;
      border: none !important;
      transition: transform 0.3s ease !important;
    }
    
    .box:hover {
      transform: translateY(-5px) !important;
    }
    
    .info-box {
      border-radius: 15px !important;
      background: linear-gradient(135deg, #667eea 0%, #764ba2 100%) !important;
      color: white !important;
      box-shadow: 0 10px 30px rgba(0,0,0,0.2) !important;
      transition: all 0.3s ease !important;
    }
    
    .info-box:hover {
      transform: scale(1.05) !important;
      box-shadow: 0 15px 40px rgba(0,0,0,0.3) !important;
    }
    
    .info-box-icon {
      background: rgba(255,255,255,0.2) !important;
    }
    
    .btn-predict {
      background: linear-gradient(135deg, #f093fb 0%, #f5576c 100%) !important;
      border: none !important;
      border-radius: 25px !important;
      padding: 15px 40px !important;
      font-size: 18px !important;
      font-weight: 600 !important;
      color: white !important;
      box-shadow: 0 10px 30px rgba(245, 87, 108, 0.4) !important;
      transition: all 0.3s ease !important;
    }
    
    .btn-predict:hover {
      transform: translateY(-3px) !important;
      box-shadow: 0 15px 40px rgba(245, 87, 108, 0.6) !important;
    }
    
    .game-card {
      background: white;
      border-radius: 15px;
      padding: 20px;
      margin: 10px 0;
      box-shadow: 0 5px 15px rgba(0,0,0,0.1);
      transition: all 0.3s ease;
      cursor: pointer;
    }
    
    .game-card:hover {
      transform: translateY(-5px);
      box-shadow: 0 10px 25px rgba(0,0,0,0.2);
    }
    
    .model-step {
      background: linear-gradient(135deg, #a8edea 0%, #fed6e3 100%);
      border-radius: 10px;
      padding: 15px;
      margin: 10px 0;
      font-size: 16px;
      font-weight: 500;
    }
    
    .highlight-number {
      font-size: 48px;
      font-weight: 700;
      background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
      -webkit-background-clip: text;
      -webkit-text-fill-color: transparent;
    }
    
    .section-title {
      font-size: 28px;
      font-weight: 700;
      color: #2d3748;
      margin-bottom: 20px;
      text-align: center;
    }
    
    .pulse {
      animation: pulse 2s infinite;
    }
    
    @keyframes pulse {
      0% { transform: scale(1); }
      50% { transform: scale(1.05); }
      100% { transform: scale(1); }
    }
  "))
)

# ========================================
# INTERFACE UTILISATEUR
# ========================================

ui <- dashboardPage(
  skin = "purple",
  
  dashboardHeader(title = "🌾 ML Agricole Pro"),
  
  dashboardSidebar(
    sidebarMenu(
      menuItem("📊 Performance", tabName = "results", icon = icon("chart-line")),
      menuItem("🎮 Random Forest", tabName = "rf_game", icon = icon("tree")),
      menuItem("⚡ Gradient Boosting", tabName = "gb_game", icon = icon("rocket")),
      menuItem("🔮 Prédiction", tabName = "predict", icon = icon("magic")),
      menuItem("📈 Visualisation 3D", tabName = "viz3d", icon = icon("cube"))
    )
  ),
  
  dashboardBody(
    custom_css,
    
    tabItems(
      # ========================================
      # TAB 1: RÉSULTATS
      # ========================================
      tabItem(
        tabName = "results",
        h2("Performance des Modèles", class = "section-title"),
        
        fluidRow(
          infoBox(
            "Meilleur RMSE", 
            round(min(results_df$Test_RMSE, na.rm = TRUE), 2),
            icon = icon("bullseye"), 
            color = "purple",
            fill = TRUE,
            width = 4
          ),
          infoBox(
            "Meilleur R²", 
            round(max(results_df$Test_R2, na.rm = TRUE), 3),
            icon = icon("trophy"), 
            color = "purple",
            fill = TRUE,
            width = 4
          ),
          infoBox(
            "Champion", 
            results_df$Model[which.min(results_df$Test_RMSE)],
            icon = icon("crown"), 
            color = "purple",
            fill = TRUE,
            width = 4
          )
        ),
        
        fluidRow(
          box(
            title = "📊 Comparaison Détaillée",
            width = 12,
            status = "primary",
            solidHeader = TRUE,
            plotlyOutput("comparison_plot", height = "400px")
          )
        ),
        
        fluidRow(
          box(
            title = "📋 Tableau des Résultats",
            width = 12,
            status = "info",
            solidHeader = TRUE,
            DTOutput("results_table")
          )
        )
      ),
      
      # ========================================
      # TAB 2: RANDOM FOREST EXPLIQUÉ
      # ========================================
      tabItem(
        tabName = "rf_game",
        h2("🌳 Random Forest : La Forêt Décisionnelle", class = "section-title"),
        
        fluidRow(
          box(
            title = "🎯 Concept Principal",
            width = 12,
            status = "success",
            solidHeader = TRUE,
            HTML("
              <div style='font-size: 18px; line-height: 1.8;'>
                <p>🌲 <b>Random Forest</b> est comme une <b>forêt d'arbres de décision</b> qui votent ensemble !</p>
                
                <div class='game-card'>
                  <h4>🤔 Imaginez : Devriez-vous aller surfer ?</h4>
                  <p><b>Arbre 1</b> dit : Oui ! (regarde les vagues)</p>
                  <p><b>Arbre 2</b> dit : Oui ! (regarde le vent)</p>
                  <p><b>Arbre 3</b> dit : Non ! (regarde la météo)</p>
                  <p><b>🗳️ Vote majoritaire</b> → <span style='color: green; font-weight: bold;'>OUI, allez surfer !</span></p>
                </div>
              </div>
            ")
          )
        ),
        
        fluidRow(
          box(
            title = "⚙️ Comment ça marche ?",
            width = 6,
            status = "primary",
            solidHeader = TRUE,
            HTML("
              <div class='model-step'>
                <b>Étape 1 :</b> 🎲 Créer des échantillons aléatoires de données
              </div>
              <div class='model-step'>
                <b>Étape 2 :</b> 🌳 Construire plusieurs arbres de décision
              </div>
              <div class='model-step'>
                <b>Étape 3 :</b> 🎯 Chaque arbre fait sa prédiction
              </div>
              <div class='model-step'>
                <b>Étape 4 :</b> 🗳️ Vote majoritaire = Résultat final
              </div>
            ")
          ),
          
          box(
            title = "✨ Avantages",
            width = 6,
            status = "warning",
            solidHeader = TRUE,
            HTML("
              <div style='font-size: 16px;'>
                <p>✅ <b>Précis</b> : Plusieurs opinions valent mieux qu'une</p>
                <p>✅ <b>Robuste</b> : Réduit le risque de surapprentissage</p>
                <p>✅ <b>Flexible</b> : Fonctionne pour classification ET régression</p>
                <p>✅ <b>Rapide</b> : Traite des données manquantes facilement</p>
                <p>❌ <b>Complexe</b> : Difficile d'interpréter la forêt entière</p>
              </div>
            ")
          )
        ),
        
        fluidRow(
          box(
            title = "🎮 Simulation Interactive",
            width = 12,
            status = "success",
            solidHeader = TRUE,
            sliderInput("n_trees_demo", "Nombre d'arbres dans la forêt:", 
                       min = 1, max = 100, value = 10, step = 1),
            actionButton("simulate_rf", "🌲 Simuler Random Forest", 
                        class = "btn btn-success btn-lg"),
            br(), br(),
            plotlyOutput("rf_simulation_plot", height = "400px")
          )
        )
      ),
      
      # ========================================
      # TAB 3: GRADIENT BOOSTING EXPLIQUÉ
      # ========================================
      tabItem(
        tabName = "gb_game",
        h2("⚡ Gradient Boosting : L'Amélioration Continue", class = "section-title"),
        
        fluidRow(
          box(
            title = "🎯 Concept Principal",
            width = 12,
            status = "warning",
            solidHeader = TRUE,
            HTML("
              <div style='font-size: 18px; line-height: 1.8;'>
                <p>🚀 <b>Gradient Boosting</b> apprend de ses <b>erreurs</b> de manière séquentielle !</p>
                
                <div class='game-card'>
                  <h4>🎓 Imaginez : Préparer un examen</h4>
                  <p><b>Tentative 1</b> : Vous faites des erreurs → Score 60%</p>
                  <p><b>Tentative 2</b> : Vous étudiez VOS erreurs → Score 75%</p>
                  <p><b>Tentative 3</b> : Vous corrigez ENCORE → Score 90%</p>
                  <p><b>📈 Amélioration continue</b> → <span style='color: orange; font-weight: bold;'>Excellence atteinte !</span></p>
                </div>
              </div>
            ")
          )
        ),
        
        fluidRow(
          box(
            title = "⚙️ Comment ça marche ?",
            width = 6,
            status = "danger",
            solidHeader = TRUE,
            HTML("
              <div class='model-step'>
                <b>Étape 1 :</b> 🎯 Créer un modèle simple (arbre faible)
              </div>
              <div class='model-step'>
                <b>Étape 2 :</b> 📊 Calculer les erreurs de prédiction
              </div>
              <div class='model-step'>
                <b>Étape 3 :</b> 🔍 Créer un nouvel arbre pour corriger les erreurs
              </div>
              <div class='model-step'>
                <b>Étape 4 :</b> ➕ Additionner tous les arbres = Modèle final
              </div>
              <div class='model-step'>
                <b>Étape 5 :</b> 🔄 Répéter jusqu'à perfection !
              </div>
            ")
          ),
          
          box(
            title = "✨ Avantages",
            width = 6,
            status = "info",
            solidHeader = TRUE,
            HTML("
              <div style='font-size: 16px;'>
                <p>✅ <b>Très Précis</b> : Amélioration itérative = excellence</p>
                <p>✅ <b>Puissant</b> : Gère des relations complexes</p>
                <p>✅ <b>Flexible</b> : Optimise n'importe quelle fonction de perte</p>
                <p>✅ <b>Performant</b> : Utilisé dans les compétitions Kaggle</p>
                <p>❌ <b>Lent</b> : Entraînement séquentiel prend du temps</p>
                <p>❌ <b>Sensible</b> : Peut surapprendre si mal configuré</p>
              </div>
            ")
          )
        ),
        
        fluidRow(
          box(
            title = "🎮 Simulation Interactive",
            width = 12,
            status = "warning",
            solidHeader = TRUE,
            sliderInput("n_boost_demo", "Nombre d'itérations de boosting:", 
                       min = 1, max = 50, value = 10, step = 1),
            actionButton("simulate_gb", "⚡ Simuler Gradient Boosting", 
                        class = "btn btn-warning btn-lg"),
            br(), br(),
            plotlyOutput("gb_simulation_plot", height = "400px")
          )
        ),
        
        fluidRow(
          box(
            title = "⚔️ Random Forest VS Gradient Boosting",
            width = 12,
            status = "primary",
            solidHeader = TRUE,
            HTML("
              <table style='width: 100%; font-size: 16px; text-align: center;'>
                <tr style='background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white;'>
                  <th style='padding: 15px;'>Critère</th>
                  <th style='padding: 15px;'>🌲 Random Forest</th>
                  <th style='padding: 15px;'>⚡ Gradient Boosting</th>
                </tr>
                <tr style='background: #f7fafc;'>
                  <td style='padding: 10px; font-weight: bold;'>Stratégie</td>
                  <td style='padding: 10px;'>Vote en parallèle</td>
                  <td style='padding: 10px;'>Amélioration séquentielle</td>
                </tr>
                <tr style='background: white;'>
                  <td style='padding: 10px; font-weight: bold;'>Vitesse</td>
                  <td style='padding: 10px;'>⚡ Rapide (parallèle)</td>
                  <td style='padding: 10px;'>🐢 Plus lent (séquentiel)</td>
                </tr>
                <tr style='background: #f7fafc;'>
                  <td style='padding: 10px; font-weight: bold;'>Précision</td>
                  <td style='padding: 10px;'>⭐⭐⭐⭐ Très bon</td>
                  <td style='padding: 10px;'>⭐⭐⭐⭐⭐ Excellent</td>
                </tr>
                <tr style='background: white;'>
                  <td style='padding: 10px; font-weight: bold;'>Surapprentissage</td>
                  <td style='padding: 10px;'>✅ Résistant</td>
                  <td style='padding: 10px;'>⚠️ Plus sensible</td>
                </tr>
                <tr style='background: #f7fafc;'>
                  <td style='padding: 10px; font-weight: bold;'>Interprétabilité</td>
                  <td style='padding: 10px;'>🤔 Difficile</td>
                  <td style='padding: 10px;'>🤔 Difficile</td>
                </tr>
              </table>
            ")
          )
        )
      ),
      
      # ========================================
      # TAB 4: PRÉDICTION
      # ========================================
      tabItem(
        tabName = "predict",
        h2("🔮 Prédiction Interactive", class = "section-title"),
        
        fluidRow(
          box(
            title = "🎛️ Paramètres d'Entrée",
            width = 6,
            status = "primary",
            solidHeader = TRUE,
            selectInput("country", "🌍 Pays", choices = countries),
            selectInput("crop", "🌾 Culture", choices = crops),
            sliderInput("rain", "💧 Pluie (mm/an)", 
                       value = 1000, min = 0, max = 5000, step = 50),
            sliderInput("temp", "🌡️ Température (°C)", 
                       value = 20, min = -10, max = 50, step = 1),
            sliderInput("pest", "🧪 Pesticides (tonnes)", 
                       value = 100, min = 0, max = 10000, step = 50),
            br(),
            actionButton("go_pred", "🔮 PRÉDIRE LE RENDEMENT", 
                        class = "btn-predict pulse", 
                        style = "width: 100%;")
          ),
          
          box(
            title = "📊 Résultat de la Prédiction",
            width = 6,
            status = "success",
            solidHeader = TRUE,
            uiOutput("pred_result_ui")
          )
        ),
        
        fluidRow(
          box(
            title = "📈 Analyse de Sensibilité",
            width = 12,
            status = "info",
            solidHeader = TRUE,
            selectInput("sensitivity_var", 
                       "Variable à analyser:",
                       choices = c("Pluie" = "rain", 
                                 "Température" = "temp", 
                                 "Pesticides" = "pest")),
            plotlyOutput("sensitivity_plot", height = "400px")
          )
        )
      ),
      
      # ========================================
      # TAB 5: VISUALISATION 3D
      # ========================================
      tabItem(
        tabName = "viz3d",
        h2("📈 Visualisations 3D Avancées", class = "section-title"),
        
        fluidRow(
          box(
            title = "💎 Visualisation de Données Complexes",
            width = 12,
            status = "success",
            solidHeader = TRUE,
            HTML("
              <div style='font-size: 18px;'>
                <p>🎨 <b>Explorez les relations multidimensionnelles dans vos données agricoles !</b></p>
                <p>✨ Les visualisations 3D interactives permettent de comprendre comment plusieurs variables influencent le rendement.</p>
                <p>🚀 Découvrez les patterns cachés dans l'espace tridimensionnel !</p>
              </div>
            ")
          )
        ),
        
        fluidRow(
          box(
            title = "🌐 Visualisation 3D Interactive - Pluie × Température × Rendement",
            width = 12,
            status = "primary",
            solidHeader = TRUE,
            plotlyOutput("plot3d_main", height = "600px")
          )
        ),
        
        fluidRow(
          box(
            title = "📊 Distribution 3D par Pays (Top 15)",
            width = 12,
            status = "info",
            solidHeader = TRUE,
            plotlyOutput("country_distribution_3d", height = "500px")
          )
        )
      )
    )
  )
)

# ========================================
# SERVEUR
# ========================================

server <- function(input, output, session) {
  
  # ========================================
  # TAB 1: RÉSULTATS
  # ========================================
  
  output$results_table <- renderDT({
    datatable(results_df, 
             options = list(pageLength = 5, dom = 't'),
             rownames = FALSE) %>%
      formatRound(columns = c('Test_RMSE', 'Test_R2'), digits = 3)
  })
  
  output$comparison_plot <- renderPlotly({
    n_models <- nrow(results_df)
    colors <- colorRampPalette(c('#667eea', '#764ba2', '#f093fb'))(n_models)
    
    plot_ly(results_df, x = ~Model, y = ~Test_RMSE, type = 'bar',
           marker = list(color = colors)) %>%
      layout(title = "Comparaison RMSE des Modèles",
            yaxis = list(title = "RMSE (plus bas = meilleur)"),
            xaxis = list(title = ""))
  })
  
  # ========================================
  # TAB 2: SIMULATION RANDOM FOREST
  # ========================================
  
  observeEvent(input$simulate_rf, {
    output$rf_simulation_plot <- renderPlotly({
      n_trees <- input$n_trees_demo
      
      trees <- 1:n_trees
      set.seed(42)
      accuracy <- 60 + 30 * (1 - exp(-trees/20)) + rnorm(n_trees, 0, 2)
      
      plot_ly(x = trees, y = accuracy, type = 'scatter', mode = 'lines+markers',
             marker = list(color = '#48bb78', size = 8),
             line = list(color = '#48bb78', width = 3)) %>%
        layout(title = paste("Précision avec", n_trees, "arbres dans la forêt"),
              xaxis = list(title = "Nombre d'arbres"),
              yaxis = list(title = "Précision (%)"),
              annotations = list(
                x = n_trees,
                y = tail(accuracy, 1),
                text = paste0(round(tail(accuracy, 1), 1), "%"),
                showarrow = TRUE,
                arrowhead = 2
              ))
    })
  })
  
  # ========================================
  # TAB 3: SIMULATION GRADIENT BOOSTING
  # ========================================
  
  observeEvent(input$simulate_gb, {
    output$gb_simulation_plot <- renderPlotly({
      n_boost <- input$n_boost_demo
      
      iterations <- 1:n_boost
      set.seed(42)
      error <- 50 * exp(-iterations/10) + rnorm(n_boost, 0, 1)
      
      plot_ly(x = iterations, y = error, type = 'scatter', mode = 'lines+markers',
             marker = list(color = '#f56565', size = 8),
             line = list(color = '#f56565', width = 3)) %>%
        layout(title = paste("Réduction d'erreur avec", n_boost, "itérations"),
              xaxis = list(title = "Itération de boosting"),
              yaxis = list(title = "Erreur (plus bas = meilleur)"),
              annotations = list(
                x = n_boost,
                y = tail(error, 1),
                text = paste0(round(tail(error, 1), 1), " erreur"),
                showarrow = TRUE,
                arrowhead = 2
              ))
    })
  })
  
  # ========================================
  # TAB 4: PRÉDICTION
  # ========================================
  
  pred_value <- reactiveVal(NULL)
  
  observeEvent(input$go_pred, {
    tryCatch({
      new_vec <- rep(0, length(feature_names))
      names(new_vec) <- feature_names
      
      country_key <- make.names(paste0("Country_", input$country))
      crop_key    <- make.names(paste0("Item_", input$crop))
      
      if (country_key %in% names(new_vec)) new_vec[country_key] <- 1
      if (crop_key %in% names(new_vec))    new_vec[crop_key]    <- 1
      
      new_vec["average_rain_fall_mm_per_year"] <- input$rain
      new_vec["pesticides_tonnes"] <- input$pest
      new_vec["avg_temp"] <- input$temp
      
      new_df <- as.data.frame(t(new_vec))
      new_scaled <- predict(scaler, new_df)
      pred_val <- predict(best_model, new_scaled)
      
      pred_value(pred_val)
    }, error = function(e) {
      showNotification(paste("Erreur de prédiction:", e$message), type = "error", duration = 5)
    })
  })
  
  output$pred_result_ui <- renderUI({
    if (is.null(pred_value())) {
      return(HTML("
        <div style='text-align: center; padding: 50px;'>
          <p style='font-size: 20px; color: #a0aec0;'>
            👆 Configurez les paramètres et cliquez sur le bouton pour obtenir une prédiction
          </p>
        </div>
      "))
    }
    
    pred <- round(pred_value(), 2)
    
    tagList(
      HTML(paste0("
        <div style='text-align: center; padding: 30px;'>
          <div class='highlight-number pulse'>", pred, "</div>
          <p style='font-size: 24px; color: #4a5568; margin-top: 10px;'>
            <b>hg/ha</b> (hectogrammes par hectare)
          </p>
          <hr>
          <p style='font-size: 18px; color: #718096;'>
            🌾 Rendement prédit pour <b>", input$crop, "</b> en <b>", input$country, "</b>
          </p>
          <p style='font-size: 16px; color: #a0aec0;'>
            Conditions : ", input$rain, "mm pluie, ", input$temp, "°C, ", input$pest, " tonnes pesticides
          </p>
        </div>
      "))
    )
  })
  
  output$sensitivity_plot <- renderPlotly({
    req(pred_value())
    
    tryCatch({
      var_name <- input$sensitivity_var
      base_rain <- input$rain
      base_temp <- input$temp
      base_pest <- input$pest
      
      if (var_name == "rain") {
        range_vals <- seq(0, 5000, by = 100)
        x_label <- "Pluie (mm/an)"
        
        predictions <- sapply(range_vals, function(val) {
          new_vec <- rep(0, length(feature_names))
          names(new_vec) <- feature_names
          country_key <- make.names(paste0("Country_", input$country))
          crop_key <- make.names(paste0("Item_", input$crop))
          if (country_key %in% names(new_vec)) new_vec[country_key] <- 1
          if (crop_key %in% names(new_vec)) new_vec[crop_key] <- 1
          new_vec["average_rain_fall_mm_per_year"] <- val
          new_vec["pesticides_tonnes"] <- base_pest
          new_vec["avg_temp"] <- base_temp
          new_df <- as.data.frame(t(new_vec))
          new_scaled <- predict(scaler, new_df)
          predict(best_model, new_scaled)
        })
      } else if (var_name == "temp") {
        range_vals <- seq(-10, 50, by = 1)
        x_label <- "Température (°C)"
        
        predictions <- sapply(range_vals, function(val) {
          new_vec <- rep(0, length(feature_names))
          names(new_vec) <- feature_names
          country_key <- make.names(paste0("Country_", input$country))
          crop_key <- make.names(paste0("Item_", input$crop))
          if (country_key %in% names(new_vec)) new_vec[country_key] <- 1
          if (crop_key %in% names(new_vec)) new_vec[crop_key] <- 1
          new_vec["average_rain_fall_mm_per_year"] <- base_rain
          new_vec["pesticides_tonnes"] <- base_pest
          new_vec["avg_temp"] <- val
          new_df <- as.data.frame(t(new_vec))
          new_scaled <- predict(scaler, new_df)
          predict(best_model, new_scaled)
        })
      } else {
        range_vals <- seq(0, 10000, by = 200)
        x_label <- "Pesticides (tonnes)"
        
        predictions <- sapply(range_vals, function(val) {
          new_vec <- rep(0, length(feature_names))
          names(new_vec) <- feature_names
          country_key <- make.names(paste0("Country_", input$country))
          crop_key <- make.names(paste0("Item_", input$crop))
          if (country_key %in% names(new_vec)) new_vec[country_key] <- 1
          if (crop_key %in% names(new_vec)) new_vec[crop_key] <- 1
          new_vec["average_rain_fall_mm_per_year"] <- base_rain
          new_vec["pesticides_tonnes"] <- val
          new_vec["avg_temp"] <- base_temp
          new_df <- as.data.frame(t(new_vec))
          new_scaled <- predict(scaler, new_df)
          predict(best_model, new_scaled)
        })
      }
      
      plot_ly(x = range_vals, y = predictions, type = 'scatter', mode = 'lines',
             line = list(color = '#667eea', width = 3)) %>%
        layout(title = paste("Impact de", x_label, "sur le rendement"),
              xaxis = list(title = x_label),
              yaxis = list(title = "Rendement prédit (hg/ha)"))
    }, error = function(e) {
      plot_ly() %>%
        layout(title = paste("Erreur:", e$message))
    })
  })
  
  # ========================================
  # TAB 5: VISUALISATIONS 3D
  # ========================================
  
  output$plot3d_main <- renderPlotly({
    tryCatch({
      df_yield <- read.csv("yield.csv", stringsAsFactors = FALSE)
      df_rain <- read.csv("rainfall.csv", stringsAsFactors = FALSE)
      df_temp <- read.csv("temp.csv", stringsAsFactors = FALSE)
      
      names(df_rain) <- trimws(names(df_rain))
      names(df_temp) <- trimws(names(df_temp))
      
      df_rain <- df_rain %>%
        select(Year, Area, average_rain_fall_mm_per_year) %>%
        mutate(average_rain_fall_mm_per_year = as.numeric(average_rain_fall_mm_per_year)) %>%
        filter(!is.na(average_rain_fall_mm_per_year))
      
      df_temp <- df_temp %>%
        rename(Area = country, Year = year) %>%
        select(Year, Area, avg_temp) %>%
        mutate(avg_temp = as.numeric(avg_temp)) %>%
        filter(!is.na(avg_temp))
      
      df_viz <- df_yield %>%
        select(Year, Area, Value) %>%
        rename(yield = Value) %>%
        filter(!is.na(yield)) %>%
        inner_join(df_rain, by = c("Year", "Area")) %>%
        inner_join(df_temp, by = c("Year", "Area"))
      
      if (nrow(df_viz) > 1000) {
        set.seed(42)
        df_viz <- df_viz %>% sample_n(1000)
      }
      
      plot_ly(df_viz, 
             x = ~average_rain_fall_mm_per_year, 
             y = ~avg_temp, 
             z = ~yield,
             color = ~Area,
             type = 'scatter3d',
             mode = 'markers',
             marker = list(size = 4, opacity = 0.7),
             text = ~paste("Pays:", Area, "<br>Rendement:", round(yield, 2))) %>%
        layout(
          title = "Relation 3D : Pluie × Température × Rendement",
          scene = list(
            xaxis = list(title = "Pluie (mm/an)"),
            yaxis = list(title = "Température (°C)"),
            zaxis = list(title = "Rendement (hg/ha)")
          )
        )
    }, error = function(e) {
      plot_ly() %>%
        layout(title = paste("Erreur de chargement:", e$message))
    })
  })
  
  output$country_distribution_3d <- renderPlotly({
    tryCatch({
      df_yield <- read.csv("yield.csv", stringsAsFactors = FALSE)
      
      country_stats <- df_yield %>%
        group_by(Area) %>%
        summarise(
          mean_yield = mean(Value, na.rm = TRUE),
          sd_yield = sd(Value, na.rm = TRUE),
          count = n(),
          .groups = 'drop'
        ) %>%
        filter(!is.na(mean_yield) & !is.na(sd_yield)) %>%
        arrange(desc(mean_yield)) %>%
        head(15)
      
      plot_ly(country_stats,
             x = ~mean_yield,
             y = ~sd_yield,
             z = ~count,
             text = ~Area,
             type = 'scatter3d',
             mode = 'markers+text',
             marker = list(
               size = 10,
               color = ~mean_yield,
               colorscale = 'Viridis',
               showscale = TRUE,
               colorbar = list(title = "Rendement<br>Moyen")
             ),
             textposition = 'top center') %>%
        layout(
          title = "Distribution 3D : Rendement Moyen × Variabilité × Observations",
          scene = list(
            xaxis = list(title = "Rendement Moyen (hg/ha)"),
            yaxis = list(title = "Écart-type"),
            zaxis = list(title = "Nb d'observations")
          )
        )
    }, error = function(e) {
      plot_ly() %>%
        layout(title = paste("Erreur de chargement:", e$message))
    })
  })
}

# ========================================
# LANCEMENT DE L'APPLICATION
# ========================================

shinyApp(ui = ui, server = server)