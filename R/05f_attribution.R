# 05f_attribution.R — which predictors drive the projected change?  (Results 3.5, SI S1.7)
#
# For each predictor set: replace one predictor at a time by its projected value (one GCM x SSP),
# keep the others at present-day values, predict, prior-correct, and record the change in mean
# probability over the study area. Interactions mean the single-predictor effects need not add up
# to the total change; they show which predictors the projection is sensitive to.
#
# Run:  Rscript R/05f_attribution.R                       (MPI-ESM1-2-HR, SSP5-8.5, majority rule)
#       Rscript R/05f_attribution.R ssp370 UKESM1-0-LL any
# Output: outputs/tables/attribution_<rule>_<ssp>_<gcm>.csv, printed summary

source("R/00_config.R")
suppressPackageStartupMessages({ library(terra); library(gbm) })

a    <- commandArgs(trailingOnly = TRUE)
ssp  <- if (length(a) >= 1) a[1] else "ssp585"
gcm  <- if (length(a) >= 2) a[2] else "MPI-ESM1-2-HR"
rule <- if (length(a) >= 3) a[3] else "majority"
period <- "2041-2070"

sets <- list(full    = c(paste0("bio", 1:19), "gHM"),
             reduced_alt = c("bio1", "bio2", "bio3", "bio4", "bio6", "bio12", "bio15", "gHM"),
             final   = c("bio5", "bio4", "bio6", "bio14", "gHM"))
set_label <- c(full = "full", reduced_alt = "reduced", final = "final")

sa      <- vect(file.path(path_raw, "boundaries", "study_area.gpkg"))
present <- mask(crop(rast(file.path(path_proc, "predictors_present.tif")), sa), sa)
prev    <- readr::read_csv(file.path(path_proc, "prevalence.csv"), show_col_types = FALSE)
share   <- readr::read_csv(file.path(path_out, "tables", "sample_share.csv"), show_col_types = FALSE)
pv <- prev$prevalence[prev$rule == rule]; ss <- share$sample_share[share$rule == rule]

prior_correct <- function(p) { r <- (pv / (1 - pv)) / (ss / (1 - ss)); p * r / (p * r + (1 - p)) }
n_trees <- function(m) if (!is.null(m$gbm.call$best.trees)) m$gbm.call$best.trees else m$n.trees
mean_p  <- function(stk, m) {
  p <- predict(stk, m, n.trees = n_trees(m), type = "response", na.rm = TRUE)
  global(prior_correct(p), "mean", na.rm = TRUE)[[1]]
}

# Future stack (as in 03_project.R)
man <- readr::read_csv(file.path(path_raw, "chelsa_manifest.csv"), show_col_types = FALSE)
f <- man[man$period == period & toupper(man$gcm) == toupper(gcm) & tolower(man$ssp) == ssp & file.exists(man$file), ]
f <- f[order(as.integer(sub("bio", "", f$var))), ]
stopifnot("expected 19 future bioclim layers" = nrow(f) == 19)
bio <- rast(f$file); names(bio) <- paste0("bio", as.integer(sub("bio", "", f$var)))
future <- mask(c(resample(bio, present, method = "bilinear"), present[["gHM"]]), present[[1]])

rows <- list()
cat(sprintf("Attribution: %s %s, %s rule (change in study-area mean P)\n", ssp, gcm, rule))
for (s in names(sets)) {
  v <- sets[[s]]
  m <- readRDS(file.path(path_out, paste0("brt_", rule, "_", s, ".rds")))
  p0 <- mean_p(present[[v]], m)
  p1 <- mean_p(future[[v]], m)
  cat(sprintf("\n  %s: present %.4f, all predictors future %.4f (%+.4f, %+.0f%%)\n",
              set_label[[s]], p0, p1, p1 - p0, 100 * (p1 / p0 - 1)))
  for (k in setdiff(v, "gHM")) {                      # gHM is held fixed in the projections
    stk <- present[[v]]; stk[[k]] <- future[[k]]
    pk  <- mean_p(stk, m)
    rows[[length(rows) + 1]] <- data.frame(set = set_label[[s]], variable = k, p_present = p0,
      p_one_future = pk, change = pk - p0, share_of_total = (pk - p0) / (p1 - p0), total_change = p1 - p0)
  }
  r <- do.call(rbind, rows[vapply(rows, function(x) x$set == set_label[[s]], logical(1))])
  r <- r[order(r$change), ]
  for (i in seq_len(nrow(r)))
    cat(sprintf("    %-6s %+.4f  (%4.0f%% of total)\n", r$variable[i], r$change[i], 100 * r$share_of_total[i]))
}
out <- do.call(rbind, rows)
fn  <- file.path(path_out, "tables", paste0("attribution_", rule, "_", ssp, "_", gcm, ".csv"))
readr::write_csv(out, fn); message("\nSaved ", fn)
