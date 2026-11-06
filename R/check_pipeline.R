# check_pipeline.R
# Pre-flight check: is every input and output of the pipeline in place?
# Prints one line per item (OK / MISSING) and what to run if it's missing.
# Changes nothing.
#
# Run from the repository root:  source("R/check_pipeline.R")

source("R/00_config.R")

rows <- list()
chk <- function(step, item, ok, fix = "") {
  rows[[length(rows) + 1]] <<- data.frame(step = step, item = item,
                                          status = if (isTRUE(ok)) "OK" else "MISSING",
                                          fix = if (isTRUE(ok)) "" else fix)
}
n_files <- function(dir, pattern) length(list.files(dir, pattern = pattern, recursive = TRUE))
p <- function(...) file.path(...)

# ---- Configuration -------------------------------------------------------------
chk("config", "predictor_sets and active_set defined",
    exists("predictor_sets") && exists("active_set") && active_set %in% names(predictor_sets),
    "add the predictor-set block to 00_config.R")
chk("config", "burn_rules defined", exists("burn_rules"), "add burn_rules to 00_config.R")

# ---- Raw data ------------------------------------------------------------------
chk("data", "MODIS MCD64A1: 1800 .hdf files",
    n_files(p(path_raw, "mcd64a1"), "\\.hdf$") == 1800, "download / rsync the MODIS files")
chk("data", "CHELSA present: 19 layers",
    n_files(p(path_raw, "chelsa"), "1981-2010.*\\.tif$") == 19, "run 00_get_chelsa.R")
man_f <- p(path_raw, "chelsa_manifest.csv")
n_fut <- if (file.exists(man_f)) {
  m <- read.csv(man_f); sum(m$period == "2041-2070" & file.exists(m$file))
} else 0
chk("data", "CHELSA future: 190 layers (5 GCMs x 2 SSPs x 19)", n_fut == 190,
    paste0("run 00_get_chelsa.R (found ", n_fut, ")"))
chk("data", "gHM v3 (cropped)", n_files(p(path_raw, "ghm"), "\\.tif$") >= 1, "run 00_get_ghm.R")
for (what in c("Irrecoverable.*Total", "Uncertainty.*Irrecoverable", "Ecosystem")) {
  n <- n_files(p(path_raw, "noon2022"), paste0(what, ".*_chile\\.tif$"))
  chk("data", paste0("Carbon layer '", what, "' (cropped, exactly 1 file)"), n == 1,
      paste0("run 00_get_carbon.R (found ", n, ")"))
}
for (f in c("comunas_study.gpkg", "regions_study.gpkg", "study_area.gpkg")) {
  chk("data", paste("Boundaries:", f), file.exists(p(path_raw, "boundaries", f)),
      "run 00_get_boundaries.R")
}
chk("data", "Protected areas: protected_areas_study.gpkg",
    file.exists(p(path_raw, "snaspe", "protected_areas_study.gpkg")), "run 00_get_snaspe.R")

# ---- 01_prep.R -----------------------------------------------------------------
for (f in c(paste0("burn_response_", names(burn_rules), ".tif"),
            "burn_fraction_1km.tif", "predictors_present.tif", "prevalence.csv",
            "train_table.csv")) {
  chk("01_prep", f, file.exists(p(path_proc, f)), "run 01_prep.R")
}
chk("01_prep", "burned_500m.tif (only for check_burned_area.R)",
    file.exists(p(path_proc, "burned_500m.tif")),
    "add the writeRaster(burned_500m, ...) line to 01_prep.R")

# ---- 02_brt.R and 03_project.R, per predictor set ------------------------------
sets <- if (exists("predictor_sets")) names(predictor_sets) else character(0)
for (s in sets) {
  for (r in names(burn_rules)) {
    chk(paste0("02_brt [", s, "]"), paste0("brt_", r, "_", s, ".rds"),
        file.exists(p(path_out, paste0("brt_", r, "_", s, ".rds"))),
        paste0("set active_set <- '", s, "' and run 02_brt.R"))
    for (t in c("relative_influence", "cv_metrics", "brt_tuning")) {
      f <- paste0(t, "_", r, "_", s, ".csv")
      chk(paste0("02_brt [", s, "]"), f, file.exists(p(path_out, "tables", f)),
          paste0("run 02_brt.R for '", s, "' (or rename an unsuffixed table)"))
    }
    f <- paste0("calibration_latitude_", r, "_", s, ".csv")
    chk(paste0("03_project [", s, "]"), f, file.exists(p(path_out, "tables", f)),
        paste0("run 03_project.R for '", s, "' (or rename an unsuffixed table)"))
  }
  pd <- p(path_proc, "projections", s)
  for (r in names(burn_rules)) {
    n <- n_files(pd, paste0("^prob_", r, "_"))
    chk(paste0("03_project [", s, "]"), paste0("prob_", r, "_*: present + 10 GCMs + 4 summaries"),
        n >= 15, paste0("set active_set <- '", s, "' and run 03_project.R (found ", n, ")"))
  }
}
chk("02_brt", "sample_share.csv", file.exists(p(path_out, "tables", "sample_share.csv")),
    "run 02_brt.R")

# ---- 04_carbon.R ---------------------------------------------------------------
chk("04_carbon", "appendix_predictor_set_comparison.csv",
    file.exists(p(path_out, "tables", "appendix_predictor_set_comparison.csv")),
    "run 04_carbon.R (after 02 and 03 for each set)")

# ---- Report --------------------------------------------------------------------
res <- do.call(rbind, rows)
print(res, right = FALSE, row.names = FALSE)
message(sprintf("\n%d of %d items OK", sum(res$status == "OK"), nrow(res)))