# 00_setup.R
# Run once per machine to create the project library.
# Requires: install.packages("renv")

if (!requireNamespace("renv", quietly = TRUE)) install.packages("renv")

# First run only: initialise renv (creates renv.lock)
# renv::init()

pkgs <- c("terra", "sf", "gbm", "dismo", "blockCV",
          "ggplot2", "tidyterra", "dplyr", "readr")

install.packages(setdiff(pkgs, rownames(installed.packages())))

# After installing and confirming everything runs:
# renv::snapshot()
