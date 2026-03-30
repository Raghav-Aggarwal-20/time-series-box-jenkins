# prepare_shiny.R
# ============================================================================
# Prepares the Shiny app for local testing and shinyapps.io deployment.
# Copies data files into the dashboard/ folder (shinyapps.io requires
# all files to be within the app directory).
#
# Usage: Rscript prepare_shiny.R
# ============================================================================

cat("Preparing Shiny app for deployment...\n")

# Create data subfolder inside dashboard/
dir.create("dashboard/data", showWarnings = FALSE)

# Copy data files
file.copy("data/Gym_membership_20042025.csv",
          "dashboard/data/Gym_membership_20042025.csv",
          overwrite = TRUE)
file.copy("data/ICE_Bofa_NonSeasonal_20042025.csv",
          "dashboard/data/ICE_Bofa_NonSeasonal_20042025.csv",
          overwrite = TRUE)

cat("  ✓ Data files copied to dashboard/data/\n")
cat("\nTo deploy to shinyapps.io:\n")
cat("  1. library(rsconnect)\n")
cat("  2. rsconnect::setAccountInfo(name='YOUR_ACCOUNT',\n")
cat("       token='YOUR_TOKEN', secret='YOUR_SECRET')\n")
cat("  3. rsconnect::deployApp('dashboard')\n")
cat("\nTo test locally:\n")
cat("  shiny::runApp('dashboard')\n")
