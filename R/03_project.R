# 03_project.R
# Predict fire probability for the present and for the CMIP6 projections,
# for each burn rule (majority = main, any = sensitivity).
#
# Steps, for each burn rule:
#   1. Predict the present day from the present-day predictor stack.
#   2. Predict each GCM x SSP (2041-2070), with gHM held at its 2020 value.
#   3. Prior correction: convert each prediction from the 50/50 training
#      sample to a true probability of burning at least once in ~25 years.
#   4. Ensemble mean and between-GCM SD per SSP, and change from the present.
#
# Inputs (stops with a message if any is missing):
#   outputs/brt_<rule>.rds               fitted models, from 02_brt.R
#   data/processed/prevalence.csv        prevalence per rule, from 01_prep.R
#   data/processed/predictors_present.tif  present-day stack, from 01_prep.R
#   data/raw/chelsa_manifest.csv         future CHELSA files, from 00_get_chelsa.R
#   data/raw/boundaries/study_area.gpkg  from 00_get_boundaries.R
#
# Outputs (data/processed/projections/):
#   prob_<rule>_present.tif
#   prob_<rule>_<ssp>_<gcm>.tif           one per GCM
#   prob_<rule>_<ssp>_mean.tif / _sd.tif  ensemble mean and between-GCM SD
#   change_<rule>_<ssp>.tif               ensemble mean minus present
# All values are corrected probabilities of burning at least once in ~25 years.
#
# Run from the repository root:  source("R/03_project.R")

source("R/00_config.R")
library(terra)
library(gbm)

rules    <- names(burn_rules)                 # "majority", "any"
ssps     <- c("ssp126", "ssp370", "ssp585")
period   <- "2041-2070"
proj_dir <- file.path(path_proc, "projections", active_set)   # one folder per predictor set
message("Predictor set: '", active_set, "'")
dir.create(proj_dir, recursive = TRUE, showWarnings = FALSE)

# ---- Check inputs -------------------------------------------------------------
need <- c(
  setNames(file.path(path_out, paste0("brt_", rules, "_", active_set, ".rds")),
           paste("model for rule", rules, "(run 02_brt.R)")),
  "prevalence (add the prevalence block to 01_prep.R)" =
    file.path(path_proc, "prevalence.csv"),
  "present-day predictors (add the writeRaster(preds) line to 01_prep.R)" =
    file.path(path_proc, "predictors_present.tif"),
  "training-sample shares (run 02_brt.R)" =
    file.path(path_out, "tables", "sample_share.csv"),
  "future CHELSA manifest (run 00_get_chelsa.R)" =
    file.path(path_raw, "chelsa_manifest.csv"),
  "study area (run 00_get_boundaries.R)" =
    file.path(path_raw, "boundaries", "study_area.gpkg")
)
missing <- need[!file.exists(need)]
if (length(missing) > 0) {
  stop("Missing inputs:\n", paste0("  - ", names(missing), ": ", missing, collapse = "\n"),
       call. = FALSE)
}

sa      <- vect(file.path(path_raw, "boundaries", "study_area.gpkg"))
present <- mask(crop(rast(file.path(path_proc, "predictors_present.tif")), sa), sa)
ghm     <- present[["gHM"]]                       # held fixed in the future
prev    <- readr::read_csv(file.path(path_proc, "prevalence.csv"), show_col_types = FALSE)
share   <- readr::read_csv(file.path(path_out, "tables", "sample_share.csv"),
                           show_col_types = FALSE)

# ---- Helpers ------------------------------------------------------------------
# Number of trees to use: gbm.step stores the CV-optimal number
n_trees <- function(m) if (!is.null(m$gbm.call$best.trees)) m$gbm.call$best.trees else m$n.trees

# Prior correction from a training sample with share 'sample_share' of burned
# cells to the true prevalence in the study area
prior_correct <- function(p, prevalence, sample_share = 0.5) {
  r <- (prevalence / (1 - prevalence)) / (sample_share / (1 - sample_share))
  p * r / (p * r + (1 - p))
}

predict_p <- function(stack, model, prevalence, sample_share) {
  p <- predict(stack, model, n.trees = n_trees(model), type = "response", na.rm = TRUE)
  prior_correct(p, prevalence, sample_share)
}

# Future predictor stack for one GCM x SSP, read via the download manifest
man <- readr::read_csv(file.path(path_raw, "chelsa_manifest.csv"), show_col_types = FALSE)
future_stack <- function(gcm, ssp) {
  f <- man[man$period == period & toupper(man$gcm) == toupper(gcm) &
             tolower(man$ssp) == ssp & file.exists(man$file), ]
  f <- f[order(as.integer(sub("bio", "", f$var))), ]
  if (nrow(f) != 19) stop(sprintf("%s %s: found %d of 19 bioclim layers", gcm, ssp, nrow(f)),
                          call. = FALSE)
  bio <- rast(f$file)
  names(bio) <- paste0("bio", as.integer(sub("bio", "", f$var)))   # bio01 -> bio1
  bio <- resample(bio, present, method = "bilinear")   # same grid as the present stack
  mask(c(bio, ghm), present[[1]])
}

out <- function(...) file.path(proj_dir, paste0(paste(..., sep = "_"), ".tif"))

# ---- Predict ------------------------------------------------------------------
for (rule in rules) {
  model <- readRDS(file.path(path_out, paste0("brt_", rule, "_", active_set, ".rds")))
  pv    <- prev$prevalence[prev$rule == rule]
  ss    <- share$sample_share[share$rule == rule]
  message("\nRule '", rule, "' (prevalence ", round(pv, 4),
          ", share in training sample ", round(ss, 3), ")")
  
  # Present
  p_now <- predict_p(present, model, pv, ss)
  writeRaster(p_now, out("prob", rule, "present"), overwrite = TRUE)
  message("  present: mean ", round(global(p_now, "mean", na.rm = TRUE)[1, 1], 4))
  
  # Calibration by 1-degree latitude band: mean predicted probability vs the
  # observed share of cells burned (same response the model was trained on).
  # Close agreement in the south means regional and park-level totals are
  # usable there even though ranking within the south is weak (D11).
  obs <- rast(file.path(path_proc, paste0("burn_response_", rule, ".tif")))
  if (!compareGeom(obs, p_now, stopOnError = FALSE)) obs <- resample(obs, p_now, method = "near")
  obs  <- mask(obs, p_now)
  band <- floor(init(p_now, "y"))
  pred_b <- setNames(zonal(p_now, band, fun = "mean", na.rm = TRUE), c("lat_band", "predicted"))
  obs_b  <- setNames(zonal(obs,   band, fun = "mean", na.rm = TRUE), c("lat_band", "observed"))
  n_b    <- setNames(zonal(!is.na(p_now), band, fun = "sum"),        c("lat_band", "n_cells"))
  calib  <- merge(merge(pred_b, obs_b), n_b)
  calib$ratio <- calib$predicted / calib$observed
  calib <- calib[order(calib$lat_band, decreasing = TRUE), ]
  message("  calibration by latitude band (north to south):")
  print(calib, digits = 3, row.names = FALSE)
  readr::write_csv(calib, file.path(path_out, "tables",
                                    paste0("calibration_latitude_", rule, "_", active_set, ".csv")))
  
  # Future: correct each GCM first, then average (the correction is not linear)
  for (ssp in ssps) {
    p_gcm <- lapply(gcms_cmip6, function(gcm) {
      f <- out("prob", rule, ssp, gcm)
      if (!file.exists(f)) {
        message("  ", ssp, " ", gcm)
        writeRaster(predict_p(future_stack(gcm, ssp), model, pv, ss), f, overwrite = TRUE)
      }
      rast(f)
    })
    p_gcm <- rast(p_gcm)
    names(p_gcm) <- gcms_cmip6
    
    p_mean <- mean(p_gcm)
    writeRaster(p_mean,             out("prob", rule, ssp, "mean"), overwrite = TRUE)
    writeRaster(stdev(p_gcm),       out("prob", rule, ssp, "sd"),   overwrite = TRUE)
    writeRaster(p_mean - p_now,     out("change", rule, ssp),       overwrite = TRUE)
    message("  ", ssp, " ensemble: mean ",
            round(global(p_mean, "mean", na.rm = TRUE)[1, 1], 4))
  }
}

# TODO (Phase 4): extrapolation check (e.g. MESS) to flag future climates
# outside the range of the training data.