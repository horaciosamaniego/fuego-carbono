#!/usr/bin/env bash
# run_ssp126.sh — rerun everything downstream of the fitted models with SSP1-2.6 added.
# No refitting: the BRT models (02_brt.R) are unchanged.
#
# First:  python3 add_ssp126.py
# Then, from the repository root:
#   nohup bash run_ssp126.sh > ssp126.log 2>&1 &        # all steps
#   nohup bash run_ssp126.sh 3 >> ssp126.log 2>&1 &     # resume from step 3
#   tail -f ssp126.log
#
# Stops at the first error. Downloads and per-GCM projections already on disk
# are skipped, so after fixing an error you can resume from the step that failed.

set -euo pipefail
start="${1:-1}"
step() { echo; echo "==== $(date '+%H:%M') $* ===="; }

if [ "$start" -le 1 ]; then
  step "1/9 Download CHELSA SSP1-2.6, 2041-2070 (existing files are skipped)"
  Rscript R/00_get_chelsa.R
fi

if [ "$start" -le 2 ]; then
  for s in full reduced_alt final; do
    step "2/9 Projections, predictor set: $s"
    Rscript -e "active_set <- '$s'; source('R/03_project.R')"
  done
fi

if [ "$start" -le 3 ]; then
  step "3/9 Irrecoverable carbon at risk (all sets, both rules; recomputed so SSP1-2.6 is included)"
  Rscript -e "force <- TRUE; source('R/04_carbon.R')"
fi

if [ "$start" -le 4 ]; then
  step "4/9 Diagnostics: Brier skill and spread among GCMs"
  Rscript R/05d_diagnostics.R
fi

if [ "$start" -le 5 ]; then
  step "5/9 Extrapolation (MESS)"
  Rscript R/05e_extrapolation.R
fi

if [ "$start" -le 6 ]; then
  step "6/9 Main-text Figures 5-7 (files fig4-fig6; the others do not use the scenarios)"
  Rscript R/05_figures.R 4 5 6
fi

if [ "$start" -le 7 ]; then
  step "7/9 Figure S7c-d (any rule)"
  Rscript R/05_figures.R any 4 5
fi

if [ "$start" -le 8 ]; then
  step "8/9 Figure S6 (change by GCM)"
  Rscript R/05g_figures_si.R 7
fi

if [ "$start" -le 9 ]; then
  step "9/9 Supplementary tables and the numbers for the text"
  Rscript R/06_appendix.R
  Rscript R/07_results_numbers.R
fi

step "Done"
