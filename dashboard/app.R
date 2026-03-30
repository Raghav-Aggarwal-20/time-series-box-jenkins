# =============================================================================
# Shiny Dashboard: Time Series Forecasting Explorer
# =============================================================================
# Run locally:  Rscript prepare_shiny.R && shiny::runApp("dashboard")
# Deploy:       rsconnect::deployApp("dashboard")
# =============================================================================

library(shiny)
library(bslib)
library(plotly)
library(forecast)
library(dplyr)
library(tidyr)
library(readr)
library(lubridate)

# =============================================================================
# DATA LOADING (runs once at app startup)
# =============================================================================

load_gym_data <- function() {
  raw <- read.csv("data/Gym_membership_20042025.csv",
                  skip = 3, header = FALSE, stringsAsFactors = FALSE)
  colnames(raw) <- c("Month", "Interest")
  raw$Interest <- as.numeric(raw$Interest)
  raw$Date <- as.Date(paste0(raw$Month, "-01"), format = "%Y-%m-%d")
  raw <- raw[!is.na(raw$Interest), ]
  list(
    df = raw,
    ts = ts(raw$Interest,
            start = c(year(min(raw$Date)), month(min(raw$Date))),
            frequency = 12)
  )
}

load_oas_data <- function() {
  raw <- read_csv("data/ICE_Bofa_NonSeasonal_20042025.csv",
                  show_col_types = FALSE)
  colnames(raw) <- c("date", "oas")
  raw <- raw %>%
    mutate(date = as.Date(date), oas = as.numeric(oas)) %>%
    arrange(date)

  monthly <- raw %>%
    mutate(Date = floor_date(date, unit = "month")) %>%
    group_by(Date) %>%
    summarise(Value = mean(oas, na.rm = TRUE), .groups = "drop") %>%
    arrange(Date)

  list(
    df = monthly,
    ts = ts(monthly$Value,
            start = c(year(min(monthly$Date)), month(min(monthly$Date))),
            frequency = 12)
  )
}

gym_data <- load_gym_data()
oas_data <- load_oas_data()

# =============================================================================
# UI
# =============================================================================

ui <- page_navbar(
  title = "Time Series Forecasting Explorer",
  theme = bs_theme(bootswatch = "flatly"),

  # --- Tab 1: Series Explorer ---
  nav_panel("Series Explorer",
    layout_sidebar(
      sidebar = sidebar(
        width = 300,
        selectInput("explorer_series", "Select Series:",
                    choices = c("Gym Membership (Seasonal)" = "gym",
                                "OAS Spread (Non-Seasonal)" = "oas")),
        checkboxInput("show_decomp", "Show STL Decomposition", FALSE),
        hr(),
        h5("Series Summary"),
        verbatimTextOutput("series_summary")
      ),
      plotlyOutput("explorer_plot", height = "450px"),
      conditionalPanel(
        condition = "input.show_decomp == true",
        plotOutput("decomp_plot", height = "500px")
      )
    )
  ),

  # --- Tab 2: Forecast Comparison ---
  nav_panel("Forecast Comparison",
    layout_sidebar(
      sidebar = sidebar(
        width = 300,
        selectInput("fc_series", "Select Series:",
                    choices = c("Gym Membership (Seasonal)" = "gym",
                                "OAS Spread (Non-Seasonal)" = "oas")),
        sliderInput("fc_holdout", "Holdout Period (months):",
                    min = 12, max = 36, value = 24, step = 6),
        checkboxGroupInput("fc_models", "Models to Compare:",
                           choices = c("ARIMA/SARIMA (Box-Jenkins)" = "arima",
                                       "ETS (Exponential Smoothing)" = "ets"),
                           selected = c("arima", "ets")),
        actionButton("run_forecast", "Run Backtest", class = "btn-primary"),
        hr(),
        h5("Accuracy Metrics"),
        tableOutput("accuracy_table")
      ),
      plotlyOutput("forecast_plot", height = "450px"),
      br(),
      plotlyOutput("residual_plot", height = "300px")
    )
  ),

  # --- Tab 3: COVID-19 Recovery ---
  nav_panel("COVID-19 Recovery",
    layout_sidebar(
      sidebar = sidebar(
        width = 300,
        selectInput("covid_view", "Visualization:",
                    choices = c("Indexed Recovery (Baseline = 100)" = "indexed",
                                "Normalized (0-1 Scale)" = "normalized")),
        hr(),
        h5("Recovery Summary"),
        tableOutput("recovery_table")
      ),
      plotlyOutput("covid_plot", height = "500px")
    )
  ),

  # --- Tab 4: About ---
  nav_panel("About",
    div(style = "max-width: 800px; margin: 30px auto; padding: 0 20px;",
      h3("About This Project"),
      p("This dashboard demonstrates the Box-Jenkins methodology in Time Series Analysis, applied to two contrasting datasets."),
      h4("Datasets"),
      tags$ul(
        tags$li(strong("Seasonal:"), " Google Trends search interest for 'gym membership'
                 in the U.S. (2004-2025). Modeled with SARIMA(1,1,1)(0,1,1)[12]."),
        tags$li(strong("Non-Seasonal:"), " ICE BofA US High Yield OAS credit spread
                 (2004-2025). Modeled with ARIMA(0,1,1) + Box-Cox transformation.")
      ),
      h4("Extensions Beyond Course Project"),
      tags$ul(
        tags$li("Train/test backtesting with RMSE, MAE, MAPE metrics"),
        tags$li("ETS benchmark comparisons"),
        tags$li("Cross-series COVID-19 recovery analysis"),
        tags$li("This interactive dashboard")
      ),
      hr(),
      p("Author: Raghav Aggarwal"),
    )
  )
)

# =============================================================================
# SERVER
# =============================================================================

server <- function(input, output, session) {

  # ===================== TAB 1: Explorer =====================================

  current_data <- reactive({
    if (input$explorer_series == "gym") gym_data else oas_data
  })

  output$explorer_plot <- renderPlotly({
    data <- current_data()

    if (input$explorer_series == "gym") {
      df <- data$df
      p <- plot_ly(df, x = ~Date, y = ~Interest, type = "scatter", mode = "lines",
                   line = list(color = "#E63946", width = 1.2)) %>%
        layout(title = "Gym Membership Search Interest",
               xaxis = list(title = ""),
               yaxis = list(title = "Search Index (0-100)"),
               hovermode = "x unified")
    } else {
      df <- data$df
      p <- plot_ly(df, x = ~Date, y = ~Value, type = "scatter", mode = "lines",
                   line = list(color = "#457B9D", width = 1.2)) %>%
        layout(title = "ICE BofA High Yield OAS Spread",
               xaxis = list(title = ""),
               yaxis = list(title = "OAS (percentage points)"),
               hovermode = "x unified")
    }
    p
  })

  output$series_summary <- renderPrint({
    summary(current_data()$ts)
  })

  output$decomp_plot <- renderPlot({
    data <- current_data()
    decomp <- stl(data$ts, s.window = "periodic")
    plot(decomp, main = "STL Decomposition")
  })

  # ===================== TAB 2: Forecast Comparison ==========================

  forecast_results <- eventReactive(input$run_forecast, {
    series_key <- input$fc_series
    holdout    <- input$fc_holdout
    models_sel <- input$fc_models

    if (series_key == "gym") {
      full_ts <- gym_data$ts
    } else {
      full_ts <- oas_data$ts
    }

    n <- length(full_ts)
    train_end_idx <- n - holdout
    test_start_idx <- train_end_idx + 1

    train_ts <- ts(full_ts[1:train_end_idx],
                   start = start(full_ts), frequency = 12)

    train_end <- end(train_ts)
    test_start_year <- train_end[1] + (train_end[2] == 12)
    test_start_month <- ifelse(train_end[2] == 12, 1, train_end[2] + 1)

    test_ts <- ts(full_ts[test_start_idx:n],
                  start = c(test_start_year, test_start_month),
                  frequency = 12)

    results <- list(train = train_ts, test = test_ts, forecasts = list(),
                    accuracy = list(), best_fit = NULL)

    # Box-Cox lambda for OAS
    lam <- if (series_key == "oas") BoxCox.lambda(train_ts, method = "guerrero") else NULL

    if ("arima" %in% models_sel) {
      if (series_key == "gym") {
        fit <- Arima(train_ts, order = c(1, 1, 1),
                     seasonal = list(order = c(0, 1, 1), period = 12))
        label <- "SARIMA(1,1,1)(0,1,1)[12]"
      } else {
        fit <- Arima(train_ts, order = c(0, 1, 1), lambda = lam)
        label <- "ARIMA(0,1,1)+BoxCox"
      }
      fc <- forecast(fit, h = holdout)
      actual <- as.numeric(test_ts)
      pred <- as.numeric(fc$mean)
      n_cmp <- min(length(actual), length(pred))
      err <- actual[1:n_cmp] - pred[1:n_cmp]

      results$forecasts[[label]] <- fc
      results$accuracy[[label]] <- data.frame(
        Model = label,
        RMSE = round(sqrt(mean(err^2)), 2),
        MAE  = round(mean(abs(err)), 2),
        MAPE = round(mean(abs(err / actual[1:n_cmp])) * 100, 2)
      )
      results$best_fit <- fit
    }

    if ("ets" %in% models_sel) {
      fit_e <- if (!is.null(lam)) ets(train_ts, lambda = lam) else ets(train_ts)
      fc_e <- forecast(fit_e, h = holdout)
      lab_e <- paste0("ETS(", fit_e$method, ")")
      actual <- as.numeric(test_ts)
      pred_e <- as.numeric(fc_e$mean)
      n_cmp <- min(length(actual), length(pred_e))
      err_e <- actual[1:n_cmp] - pred_e[1:n_cmp]

      results$forecasts[[lab_e]] <- fc_e
      results$accuracy[[lab_e]] <- data.frame(
        Model = lab_e,
        RMSE = round(sqrt(mean(err_e^2)), 2),
        MAE  = round(mean(abs(err_e)), 2),
        MAPE = round(mean(abs(err_e / actual[1:n_cmp])) * 100, 2)
      )
      if (is.null(results$best_fit)) results$best_fit <- fit_e
    }

    results
  })

  output$forecast_plot <- renderPlotly({
    req(forecast_results())
    res <- forecast_results()
    full_ts <- if (input$fc_series == "gym") gym_data$ts else oas_data$ts

    # Build date vector
    s <- start(full_ts)
    dates <- seq(as.Date(paste0(s[1], "-", formatC(s[2], width = 2, flag = "0"), "-01")),
                 by = "month", length.out = length(full_ts))

    # Only show last 5 years + holdout for clarity
    recent_start <- max(dates) %m-% months(60 + input$fc_holdout)
    show_idx <- dates >= recent_start

    p <- plot_ly() %>%
      add_lines(x = dates[show_idx], y = as.numeric(full_ts)[show_idx],
                name = "Actual", line = list(color = "black", width = 1.5))

    test_dates <- tail(dates, input$fc_holdout)
    colors <- c("#E63946", "#457B9D", "#2A9D8F")
    i <- 1
    for (nm in names(res$forecasts)) {
      vals <- as.numeric(res$forecasts[[nm]]$mean)[1:length(test_dates)]
      p <- p %>% add_lines(x = test_dates, y = vals, name = nm,
                           line = list(color = colors[i], width = 2, dash = "dash"))
      i <- min(i + 1, length(colors))
    }

    # Add vertical line at train/test split
    y_lab <- if (input$fc_series == "gym") "Search Index" else "OAS (pp)"
    p %>% layout(
      title = "Forecast vs Actual (Holdout Period)",
      shapes = list(list(type = "line",
                         x0 = as.character(test_dates[1]),
                         x1 = as.character(test_dates[1]),
                         y0 = 0, y1 = 1, yref = "paper",
                         line = list(color = "grey", dash = "dot"))),
      xaxis = list(title = ""),
      yaxis = list(title = y_lab),
      hovermode = "x unified",
      legend = list(orientation = "h", y = -0.12)
    )
  })

  output$accuracy_table <- renderTable({
    req(forecast_results())
    acc <- bind_rows(forecast_results()$accuracy) %>% arrange(RMSE)
    acc
  }, striped = TRUE, hover = TRUE, digits = 2)

  output$residual_plot <- renderPlotly({
    req(forecast_results())
    res <- forecast_results()
    if (is.null(res$best_fit)) return(plotly_empty())
    r <- residuals(res$best_fit)
    plot_ly(x = ~as.numeric(r), type = "histogram", nbinsx = 25,
            marker = list(color = "#457B9D",
                          line = list(color = "white", width = 0.5))) %>%
      layout(title = "Residual Distribution (First Selected Model)",
             xaxis = list(title = "Residual"),
             yaxis = list(title = "Count"))
  })

  # ===================== TAB 3: COVID Recovery ===============================

  output$covid_plot <- renderPlotly({
    # Build combined monthly data
    gym_monthly <- gym_data$df %>%
      select(Date, Value = Interest) %>%
      mutate(Series = "Gym Membership")

    oas_monthly <- oas_data$df %>%
      select(Date, Value) %>%
      mutate(Series = "OAS Spread")

    combined <- bind_rows(gym_monthly, oas_monthly) %>%
      filter(Date >= as.Date("2019-01-01"), Date <= as.Date("2023-06-01"))

    # Compute baselines (Jan 2019 - Feb 2020)
    gym_base <- combined %>%
      filter(Series == "Gym Membership", Date <= as.Date("2020-02-01")) %>%
      summarise(b = mean(Value)) %>% pull(b)
    oas_base <- combined %>%
      filter(Series == "OAS Spread", Date <= as.Date("2020-02-01")) %>%
      summarise(b = mean(Value)) %>% pull(b)

    if (input$covid_view == "indexed") {
      combined <- combined %>%
        mutate(Value = ifelse(Series == "Gym Membership",
                              Value / gym_base * 100,
                              Value / oas_base * 100))
      y_title <- "Index (Pre-COVID Baseline = 100)"
      chart_title <- "Recovery Indexed to Pre-COVID Levels"
    } else {
      combined <- combined %>%
        group_by(Series) %>%
        mutate(Value = (Value - min(Value)) / (max(Value) - min(Value))) %>%
        ungroup()
      y_title <- "Normalized (0-1)"
      chart_title <- "Normalized Series Comparison"
    }

    p <- plot_ly()
    for (s in unique(combined$Series)) {
      sub <- combined %>% filter(Series == s)
      col <- if (s == "Gym Membership") "#E63946" else "#457B9D"
      p <- p %>% add_lines(x = sub$Date, y = sub$Value, name = s,
                           line = list(color = col, width = 2))
    }

    shapes <- list(
      list(type = "line",
           x0 = "2020-03-11", x1 = "2020-03-11",
           y0 = 0, y1 = 1, yref = "paper",
           line = list(color = "grey", dash = "dash"))
    )
    if (input$covid_view == "indexed") {
      shapes[[2]] <- list(type = "line",
                          y0 = 100, y1 = 100, x0 = 0, x1 = 1,
                          xref = "paper",
                          line = list(color = "grey", dash = "dot"))
    }

    p %>% layout(
      title = chart_title,
      shapes = shapes,
      xaxis = list(title = ""),
      yaxis = list(title = y_title),
      hovermode = "x unified",
      legend = list(orientation = "h", y = -0.12)
    )
  })

  output$recovery_table <- renderTable({
    gym_df <- gym_data$df
    oas_df <- oas_data$df

    gym_base <- mean(gym_df$Interest[gym_df$Date >= as.Date("2019-01-01") &
                                       gym_df$Date <= as.Date("2020-02-01")],
                     na.rm = TRUE)
    gym_min <- min(gym_df$Interest[gym_df$Date >= as.Date("2020-03-01") &
                                     gym_df$Date <= as.Date("2020-06-01")],
                   na.rm = TRUE)

    oas_base <- mean(oas_df$Value[oas_df$Date >= as.Date("2019-01-01") &
                                    oas_df$Date <= as.Date("2020-02-01")],
                     na.rm = TRUE)
    oas_max <- max(oas_df$Value[oas_df$Date >= as.Date("2020-03-01") &
                                  oas_df$Date <= as.Date("2020-06-01")],
                   na.rm = TRUE)

    data.frame(
      Metric = c("Pre-COVID Baseline", "COVID Extreme", "Shock Magnitude"),
      `Gym Membership` = c(
        round(gym_base, 1),
        gym_min,
        paste0(round((gym_base - gym_min) / gym_base * 100, 1), "% decline")
      ),
      `OAS Spread` = c(
        paste0(round(oas_base, 2), " pp"),
        paste0(round(oas_max, 2), " pp"),
        paste0(round((oas_max - oas_base) / oas_base * 100, 1), "% spike")
      ),
      check.names = FALSE
    )
  }, striped = TRUE, hover = TRUE)
}

# =============================================================================
# RUN
# =============================================================================
shinyApp(ui = ui, server = server)
