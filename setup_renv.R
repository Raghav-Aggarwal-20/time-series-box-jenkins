# setup_renv.R
# ============================================================================
# Run this ONCE after cloning the repo to set up the reproducible R environment.
# Usage: Open R in the project root directory and run:
#   source("setup_renv.R")
# ============================================================================

# Set CRAN mirror FIRST (required when running from terminal via Rscript)
options(repos = c(CRAN = "https://cloud.r-project.org"))

# 1. Initialize renv (creates renv/ folder, .Rprofile, renv.lock)
if (!requireNamespace("renv", quietly = TRUE)) {
  install.packages("renv")
}
renv::init(bare = TRUE)

# 2. Install all required packages
packages <- c(
  # Core time series
  "forecast",     # ARIMA, ETS, auto.arima, forecasting
  "tseries",      # ADF test, KPSS test
  "TSA",          # Runs test, lag plots (course package)
  "lmtest",       # Coefficient tests

  # Data manipulation
  "dplyr",
  "tidyr",
  "readr",
  "lubridate",
  "purrr",
  "tibble",
  "scales",

  # Visualization
  "ggplot2",
  "plotly",

  # Reporting
  "knitr",
  "rmarkdown",

  # Shiny dashboard
  "shiny",
  "bslib",

  # Deployment
  "rsconnect"
)

renv::install(packages)

# 3. Take a snapshot (locks exact versions in renv.lock)
renv::snapshot()

cat("\n============================================\n")
cat("renv setup complete!\n")
cat("All package versions are now locked in renv.lock\n")
cat("To restore this environment later: renv::restore()\n")
cat("============================================\n")
