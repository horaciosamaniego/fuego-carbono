# run_after_carbon.R
# Everything that depends on 04_carbon.R, in one go.
# Run from the repository root once 04_carbon.R has finished:  source("R/run_after_carbon.R")

source("R/check_pipeline.R")              # 1. confirm every input and output is in place

figs <- c(2, 5, 6)                        # 2. figures that use the carbon results
source("R/05_figures.R")

source("R/06_appendix.R")                 # 3. Supplementary Information tables (S2-S10 + workbook)

source("R/07_results_numbers.R")          # 4. numbers for the [X] placeholders in Results 3.4-3.6