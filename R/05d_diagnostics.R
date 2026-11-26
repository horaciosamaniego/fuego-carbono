# 05d_diagnostics.R — Brier skill and between-GCM spread, for the text (2.9, 3.2, Table 1, 3.5)
#
# 1. Brier score and Brier skill score (BSS) of the present-day, prior-corrected probability,
#    over all cells of the study area with a valid observation:
#       Brier = mean((p - y)^2);  BSS = 1 - Brier / (pi * (1 - pi)),  pi = observed prevalence
# 2. Study-area mean probability for each GCM, scenario and set, with the GCM range,
#    and the change relative to the present.
#
# Inputs:  data/processed/burn_response_<rule>.tif                      (01_prep.R)
#          data/processed/projections/<set>/prob_<rule>_present.tif       (03_project.R)
#          data/processed/projections/<set>/prob_<rule>_<ssp>_<gcm>.tif   (03_project.R)
# Outputs: outputs/tables/brier_scores.csv
#          outputs/tables/gcm_spread.csv
#          outputs/tables/diagnostics_summary.txt
# Run:     Rscript R/05d_diagnostics.R

source("R/00_config.R")
suppressPackageStartupMessages(library(terra))

sets      <- c("full", "reduced_alt", "final")
set_label <- c(full = "full", reduced_alt = "reduced", final = "final")
rules     <- names(burn_rules)
ssps      <- c(ssp126 = "SSP1-2.6", ssp370 = "SSP3-7.0", ssp585 = "SSP5-8.5")
tab_dir   <- file.path(path_out, "tables"); dir.create(tab_dir, FALSE, TRUE)
sa        <- vect(file.path(path_raw, "boundaries", "study_area.gpkg"))
proj_f    <- function(s, r, what) file.path(path_proc, "projections", s, paste0("prob_", r, "_", what, ".tif"))
clip      <- function(x) mask(crop(x, sa), sa)
cell_mean <- function(x) global(x, "mean", na.rm = TRUE)[[1]]

out <- character(0); say <- function(...) { cat(..., "\n", sep = ""); out <<- c(out, paste0(...)) }

# ---- 1. Brier score and skill -----------------------------------------------------------------
brier <- list()
say("== Brier score and skill (present day, all valid cells of the study area) ==")
for (r in rules) {
  y  <- clip(rast(file.path(path_proc, paste0("burn_response_", r, ".tif"))))
  for (s in sets) {
    p  <- clip(rast(proj_f(s, r, "present")))
    p  <- resample(p, y, method = "near")          # same grid; guards against tiny extent differences
    ok <- !is.na(p) & !is.na(y)
    pv <- mask(p, ok, maskvalues = 0); yv <- mask(y, ok, maskvalues = 0)
    pi <- cell_mean(yv)
    bs <- cell_mean((pv - yv)^2)
    brier[[length(brier) + 1]] <- data.frame(set = set_label[[s]], rule = r, n_cells = global(ok, "sum")[[1]],
                                             prevalence = pi, mean_p = cell_mean(pv),
                                             brier = bs, bss = 1 - bs / (pi * (1 - pi)))
    say(sprintf("  %-8s %-9s Brier %.4f   BSS %.3f   (prevalence %.4f, mean P %.4f)",
                set_label[[s]], r, bs, 1 - bs / (pi * (1 - pi)), pi, cell_mean(pv)))
  }
}
brier <- do.call(rbind, brier)
readr::write_csv(brier, file.path(tab_dir, "brier_scores.csv"))

# ---- 2. Between-GCM spread --------------------------------------------------------------------
say("")
say("== Study-area mean P by GCM: ensemble mean [GCM range], change vs present ==")
spread <- list()
for (r in rules) for (s in sets) {
  p0 <- cell_mean(clip(rast(proj_f(s, r, "present"))))
  for (k in names(ssps)) {
    f <- proj_f(s, r, paste0(k, "_", gcms_cmip6))
    f <- f[file.exists(f)]
    if (!length(f)) { say("  missing GCM files for ", s, " ", r, " ", k); next }
    g <- vapply(f, function(x) cell_mean(clip(rast(x))), numeric(1))
    names(g) <- sub(paste0(".*_", k, "_(.*)\\.tif$"), "\\1", basename(f))
    spread[[length(spread) + 1]] <- data.frame(set = set_label[[s]], rule = r, ssp = ssps[[k]], gcm = names(g),
                                               p_present = p0, p_future = g, change_pct = 100 * (g / p0 - 1))
    say(sprintf("  %-8s %-9s %s: mean %.3f (%+.0f%%), GCMs %.3f–%.3f (%+.0f%% to %+.0f%%); lowest %s, highest %s",
                set_label[[s]], r, ssps[[k]], mean(g), 100 * (mean(g) / p0 - 1), min(g), max(g),
                100 * (min(g) / p0 - 1), 100 * (max(g) / p0 - 1), names(g)[which.min(g)], names(g)[which.max(g)]))
  }
}
spread <- do.call(rbind, spread)
readr::write_csv(spread, file.path(tab_dir, "gcm_spread.csv"))

# Do all GCMs agree on the sign of the change, per set and scenario?
say("")
say("== Sign agreement among GCMs (number projecting a decline / total) ==")
agg <- aggregate(change_pct ~ set + rule + ssp, spread, function(v) c(dec = sum(v < 0), n = length(v)))
for (i in seq_len(nrow(agg)))
  say(sprintf("  %-8s %-9s %s: %d of %d decline", agg$set[i], agg$rule[i], agg$ssp[i],
              agg$change_pct[i, "dec"], agg$change_pct[i, "n"]))

writeLines(out, file.path(tab_dir, "diagnostics_summary.txt"))
message("Saved outputs/tables/diagnostics_summary.txt, brier_scores.csv, gcm_spread.csv")
