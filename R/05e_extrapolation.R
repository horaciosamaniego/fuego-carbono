# 05e_extrapolation.R — how far do the projections extrapolate beyond the training data?  (SI S1.9)
#
# For each GCM x SSP (2041-2070) and for the present, computes:
#   - univariate novelty: share of study-area cells below the minimum or above the maximum of
#     each predictor in the training data;
#   - MESS (multivariate environmental similarity surface; Elith et al. 2010) for each predictor
#     set, using the 20,000 training cells as reference. MESS < 0 means that at least one
#     predictor lies outside the training range; the most dissimilar variable (MoD) says which.
# Shares are reported for the whole study area and south of 39°S, where the largest relative
# increases in fire probability are projected.
#
# Inputs:  data/processed/train_table.csv, data/processed/predictors_present.tif,
#          data/raw/chelsa_manifest.csv (future CHELSA layers), study_area.gpkg
# Outputs: outputs/tables/extrapolation_mess.csv, extrapolation_univariate.csv,
#          extrapolation_summary.txt
# Run:     Rscript R/05e_extrapolation.R      (a few minutes per GCM x SSP)

source("R/00_config.R")
suppressPackageStartupMessages(library(terra))

vars    <- c(paste0("bio", 1:19), "gHM")
sets    <- list(full    = vars,
                reduced = c("bio1", "bio2", "bio3", "bio4", "bio6", "bio12", "bio15", "gHM"),  # reduced_alt in code
                final   = c("bio5", "bio4", "bio6", "bio14", "gHM"))
ssps    <- c(ssp126 = "SSP1-2.6", ssp370 = "SSP3-7.0", ssp585 = "SSP5-8.5")
period  <- "2041-2070"
tab_dir <- file.path(path_out, "tables"); dir.create(tab_dir, FALSE, TRUE)

# ---- Reference (training cells) and present-day stack, masked to the study area ---------------
ref <- readr::read_csv(file.path(path_proc, "train_table.csv"), show_col_types = FALSE)
ref <- ref[complete.cases(ref[, vars]), vars]
sa      <- vect(file.path(path_raw, "boundaries", "study_area.gpkg"))
present <- mask(crop(rast(file.path(path_proc, "predictors_present.tif"))[[vars]], sa), sa)
south   <- init(present[[1]], "y") < -39

# Future stack for one GCM x SSP (same construction as 03_project.R)
man <- readr::read_csv(file.path(path_raw, "chelsa_manifest.csv"), show_col_types = FALSE)
future_stack <- function(gcm, ssp) {
  f <- man[man$period == period & toupper(man$gcm) == toupper(gcm) &
           tolower(man$ssp) == ssp & file.exists(man$file), ]
  f <- f[order(as.integer(sub("bio", "", f$var))), ]
  if (nrow(f) != 19) stop(sprintf("%s %s: found %d of 19 bioclim layers", gcm, ssp, nrow(f)), call. = FALSE)
  bio <- rast(f$file)
  names(bio) <- paste0("bio", as.integer(sub("bio", "", f$var)))
  bio <- resample(bio, present, method = "bilinear")
  mask(c(bio, present[["gHM"]]), present[[1]])[[vars]]
}

# ---- MESS similarity per variable (Elith et al. 2010) ----------------------------------------
similarity <- function(stk) {
  s <- lapply(vars, function(v) {
    r <- ref[[v]]; mn <- min(r); mx <- max(r); F <- ecdf(r)
    app(stk[[v]], function(p) {
      f <- 100 * F(p)
      ifelse(f == 0, 100 * (p - mn) / (mx - mn),
      ifelse(f <= 50, 2 * f,
      ifelse(f < 100, 2 * (100 - f), 100 * (mx - p) / (mx - mn))))
    })
  })
  s <- rast(s); names(s) <- vars; s
}
share <- function(x, where = NULL) {
  if (!is.null(where)) x <- mask(x, where, maskvalues = 0)
  global(x, "mean", na.rm = TRUE)[[1]]
}

mess_rows <- list(); uni_rows <- list()
run_one <- function(stk, scen, gcm) {
  sim <- similarity(stk)
  for (s in names(sets)) {
    m   <- min(sim[[sets[[s]]]])
    neg <- m < 0
    mod <- which.min(sim[[sets[[s]]]])
    mv  <- values(mod)[values(neg) %in% 1]
    top <- if (length(mv)) {
      tb <- sort(table(sets[[s]][mv]), decreasing = TRUE)
      paste(sprintf("%s %.0f%%", names(tb)[1:min(3, length(tb))], 100 * tb[1:min(3, length(tb))] / sum(tb)), collapse = ", ")
    } else ""
    mess_rows[[length(mess_rows) + 1]] <<- data.frame(
      set = s, scenario = scen, gcm = gcm, share_neg = share(neg), share_neg_south = share(neg, south),
      most_dissimilar = top)
  }
  for (v in vars) {
    r <- ref[[v]]
    out <- (stk[[v]] < min(r)) | (stk[[v]] > max(r))
    uni_rows[[length(uni_rows) + 1]] <<- data.frame(variable = v, scenario = scen, gcm = gcm,
      share_outside = share(out), share_outside_south = share(out, south))
  }
}

message("present"); run_one(present, "present", "—")
for (k in names(ssps)) for (g in gcms_cmip6) {
  message(ssps[[k]], " ", g)
  run_one(future_stack(g, k), ssps[[k]], g)
}
mess <- do.call(rbind, mess_rows); uni <- do.call(rbind, uni_rows)
readr::write_csv(mess, file.path(tab_dir, "extrapolation_mess.csv"))
readr::write_csv(uni,  file.path(tab_dir, "extrapolation_univariate.csv"))

# ---- Summary for the text ---------------------------------------------------------------------
out <- character(0); say <- function(...) { cat(..., "\n", sep = ""); out <<- c(out, paste0(...)) }
pc <- function(x) sprintf("%.1f%%", 100 * x)
say("== MESS < 0 (outside the training data in at least one predictor): share of study-area cells ==")
say("   set       scenario   all cells: mean over GCMs [range]     south of 39°S: mean [range]")
for (s in names(sets)) for (sc in c("present", ssps)) {
  x <- mess[mess$set == s & mess$scenario == sc, ]
  say(sprintf("   %-8s  %-9s  %s [%s–%s]               %s [%s–%s]", s, sc,
              pc(mean(x$share_neg)), pc(min(x$share_neg)), pc(max(x$share_neg)),
              pc(mean(x$share_neg_south)), pc(min(x$share_neg_south)), pc(max(x$share_neg_south))))
}
say("")
say("== Most dissimilar variables where MESS < 0 (SSP5-8.5, first GCM listed; see CSV for all) ==")
for (s in names(sets)) {
  x <- mess[mess$set == s & mess$scenario == "SSP5-8.5", ]
  say("   ", s, ": ", x$most_dissimilar[1], " (", x$gcm[1], ")")
}
say("")
say("== Univariate: predictors with > 1% of cells outside the training range (mean over GCMs) ==")
ua <- aggregate(cbind(share_outside, share_outside_south) ~ variable + scenario, uni, mean)
ua <- ua[ua$share_outside > 0.01, ]
ua <- ua[order(ua$scenario, -ua$share_outside), ]
if (!nrow(ua)) say("   none") else
  for (i in seq_len(nrow(ua))) say(sprintf("   %-9s %-6s %s of cells (%s south of 39°S)", ua$scenario[i],
                                           ua$variable[i], pc(ua$share_outside[i]), pc(ua$share_outside_south[i])))
writeLines(out, file.path(tab_dir, "extrapolation_summary.txt"))
message("Saved outputs/tables/extrapolation_summary.txt")
