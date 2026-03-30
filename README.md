# Time Series Forecasting: Box-Jenkins Analysis of Seasonal & Non-Seasonal Data

End-to-end time series analysis applying the **Box-Jenkins methodology** to two contrasting real-world datasets — one behavioral, one financial — with out-of-sample evaluation, benchmark comparisons, cross-domain COVID-19 recovery analysis, and an interactive Shiny dashboard.

## Dashboard
![Dashboard Preview](images/gym_forecast_comparison.png)
![COVID-19 Recovery Analysis](images/covid19_indexed.png) 

## Datasets

| Dataset | Type | Model | Source |
|---------|------|-------|--------|
| Google Trends "Gym Membership" (US, 2004-2025) | Seasonal (monthly) | SARIMA(1,1,1)(0,1,1)_{12} | [Google Trends](https://trends.google.com/trends/explore?date=all&geo=US&q=gym%20membership) |
| ICE BofA US High Yield OAS Spread (2004-2025) | Non-seasonal (daily -> monthly) | ARIMA(0,1,1) + Box-Cox (lambda = -0.88) | [FRED](https://fred.stlouisfed.org/series/BAMLH0A0HYM2) |

## Key Results

### Forecast Accuracy (24-Month Holdout Backtest)

**Gym Membership (Seasonal)**

| Model | RMSE | MAE | MAPE |
|-------|------|-----|------|
| **SARIMA(1,1,1)(0,1,1)[12]** | **8.39** | **5.63** | **6.82%** |
| ETS(M,A,M) | 11.57 | 8.27 | 10.17% |

**OAS Credit Spread (Non-Seasonal)**

| Model | RMSE | MAE | MAPE |
|-------|------|-----|------|
| **ARIMA(0,1,1) + Box-Cox** | **0.51** | **0.45** | **15.26%** |
| ETS(A,N,N) | 0.56 | 0.51 | 17.22% |

The manually identified Box-Jenkins models outperform automated ETS alternatives on both datasets, validating the model selection process.

### COVID-19 Recovery Asymmetry

| Metric | Gym Membership | OAS Spread |
|--------|---------------|------------|
| Pre-COVID Baseline | 50.9 (index) | 4.03 pp |
| COVID Extreme | 16 (index) | 8.14 pp |
| Shock Magnitude | 68.5% decline | 102% spike |
| Recovery Timeline | ~24 months | ~6 months |

Financial markets recovered from COVID-19 far faster than consumer behavior -- credit spreads normalized within months (driven by Fed intervention), while gym search interest took ~2 years to return to pre-pandemic levels (constrained by physical reopenings and habit reformation).

## Project Structure

```
├── analysis/
│   ├── 01_seasonal_gym_membership.Rmd      # SARIMA modeling (Box-Jenkins workflow)
│   ├── 02_nonseasonal_oas_spread.Rmd       # ARIMA + Box-Cox modeling
│   ├── 03_backtest_benchmarks.Rmd          # Train/test evaluation + ETS comparison
│   └── 04_cross_series_covid.Rmd           # COVID-19 recovery overlay analysis
├── dashboard/
│   └── app.R                               # Interactive Shiny dashboard
├── data/
│   ├── Gym_membership_20042025.csv
│   └── ICE_Bofa_NonSeasonal_20042025.csv
├── report/
│   └── MA641_Final_ProjectReport.pdf       # Original course report
├── output/                                 # Rendered HTML/PDF outputs
├── setup_renv.R                            # One-command environment setup
├── prepare_shiny.R                         # Shiny deployment prep
├── render_all.R                            # Knit all Rmd files
└── renv.lock                               # Locked package versions
```

## Methodology

### Core Analysis (Analyses 01 & 02)

Full Box-Jenkins workflow for each series:

1. **Exploratory analysis** — time plots, lag plots, STL decomposition, outlier detection
2. **Stationarity testing** — ADF and KPSS tests; variance stabilization via Box-Cox
3. **Differencing** — `ndiffs()` / `nsdiffs()` guided, verified post-differencing
4. **Model identification** — ACF/PACF pattern analysis for candidate order selection
5. **Candidate fitting** — multiple ARIMA/SARIMA models compared via AIC, BIC, AICc
6. **Residual diagnostics** — Ljung-Box, Shapiro-Wilk, runs test, 4-panel residual plots
7. **Forecasting** — point forecasts with 80%/95% prediction intervals

### Extensions (Analyses 03 & 04)

- **Out-of-sample backtesting** — 24-month holdout with RMSE, MAE, MAPE
- **ETS benchmarking** — exponential smoothing comparison against Box-Jenkins models
- **Cross-series COVID analysis** — normalized recovery trajectories, quantified timelines
- **Interactive Shiny dashboard** — series exploration, forecast comparison, COVID overlay

## Live Dashboard

[**View the Interactive Dashboard**](https://raghav123.shinyapps.io/dashboard/)

The dashboard includes four tabs:
- **Series Explorer** — interactive time series plots with optional STL decomposition
- **Forecast Comparison** — configurable backtest with accuracy metrics
- **COVID-19 Recovery** — indexed and normalized cross-series comparison
- **About** — project context and methodology summary

## Reproducibility

### Quick Start

```bash
# Clone the repo
git clone https://github.com/Raghav-Aggarwal-20/time-series-box-jenkins.git
cd time-series-box-jenkins

# Set up the R environment (installs all packages with locked versions)
Rscript -e "source('setup_renv.R')"

# Render all analyses
Rscript render_all.R

# Run the Shiny dashboard locally
Rscript prepare_shiny.R
Rscript -e "shiny::runApp('dashboard')"
```

### Requirements

- **R** >= 4.1.0
- **RStudio** (recommended for interactive use, not required)
- **pandoc** (install via `brew install pandoc` on macOS)
- Packages managed by `renv` — run `setup_renv.R` once

### Environment Management

This project uses [`renv`](https://rstudio.github.io/renv/) for reproducible package management. The `renv.lock` file records exact package versions.

```r
renv::restore()    # Restore the exact environment
renv::snapshot()   # Update lockfile after adding packages
```

## Deploy Dashboard to shinyapps.io

```r
# 1. Create free account at https://www.shinyapps.io
# 2. Get your token from Account > Tokens
library(rsconnect)
rsconnect::setAccountInfo(
  name   = 'YOUR_ACCOUNT',
  token  = 'YOUR_TOKEN',
  secret = 'YOUR_SECRET'
)

# 3. Prepare data files and deploy
source("prepare_shiny.R")
rsconnect::deployApp("dashboard")
```

## Tools & Libraries

| Category | Tools |
|----------|-------|
| Language | R, R Markdown |
| Time Series | forecast, TSA, tseries |
| Visualization | ggplot2, plotly |
| Dashboard | Shiny, bslib |
| Environment | renv |
| Deployment | shinyapps.io, rsconnect |

## Author

**Raghav Aggarwal**

## References

1. Box, G.E.P., Jenkins, G.M., Reinsel, G.C., and Ljung, G.M. (2015). *Time Series Analysis: Forecasting and Control*. Wiley.
2. Cryer, J.D. and Chan, K.S. (2008). *Time Series Analysis with Applications in R*. Springer.
3. Hyndman, R.J. and Athanasopoulos, G. (2021). *Forecasting: Principles and Practice*, 3rd edition. OTexts.

## License

This project is for educational and portfolio purposes.