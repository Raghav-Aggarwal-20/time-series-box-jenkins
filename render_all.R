# render_all.R
# Knit all analysis Rmd files to the output/ directory
# Usage: Rscript render_all.R

library(rmarkdown)

rmd_files <- list.files("analysis", pattern = "\\.Rmd$", full.names = TRUE)

for (rmd in rmd_files) {
  cat("Rendering:", rmd, "\n")
  tryCatch({
    rmarkdown::render(
      input = rmd,
      output_dir = "output",
      output_format = "all",
      quiet = FALSE
    )
    cat("  ✓ Done\n")
  }, error = function(e) {
    cat("  ✗ ERROR:", conditionMessage(e), "\n")
  })
}

cat("\nAll rendering complete. Check output/ for results.\n")
