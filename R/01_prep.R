# 01_prep.R
# Build the analysis-ready training table:
#   - binarised MCD64A1 burned/unburned pixels, 2001–fire_years end
#   - CHELSA bioclimatic variables (bio1–bio19)
#   - gHM
#   - spatial fold assignment (k-means on coordinates)
#
# Outputs: data/processed/train_table.csv

source("R/00_config.R")
library(terra)
library(sf)

set.seed(brt_settings$seed)


burn_dir   <- file.path(path_raw, "mcd64a1")
files      <- list.files(burn_dir, pattern = "\\.hdf$", full.names = TRUE)

file_year  <- as.integer(sub(".*\\.A(\\d{4})\\d{3}\\..*", "\\1", basename(files)))
file_tile  <- sub(".*\\.(h\\d{2}v\\d{2})\\..*", "\\1", basename(files))
keep       <- file_year %in% fire_years
files      <- files[keep]
file_tile  <- file_tile[keep]

# Read one monthly file as a burned mask: 1 = burned, 0 = unburned, NA = fill
read_burn_mask <- function(f) {
  b <- rast(describe(f, sds = TRUE)$name[1])
  m <- b > 0
  m[b < 0] <- NA
  m
}

# Running max across all months of one tile: burned at any time in the period
tile_burned <- function(tile_id) {
  out <- NULL
  for (f in files[file_tile == tile_id]) {
    m   <- read_burn_mask(f)
    out <- if (is.null(out)) m else max(out, m, na.rm = TRUE)
  }
  out
}

tiles         <- unique(file_tile)
burned_tiles  <- lapply(tiles, tile_burned)
burned_500m   <- mosaic(sprc(burned_tiles), fun = "max")
writeRaster(burned_500m, file.path(path_proc, "burned_500m.tif"),
            overwrite = TRUE, datatype = "INT1U")


# Fraction of valid 500 m cells burned, per 1 km CHELSA cell
template_file <- file.path(path_raw, "chelsa", "CHELSA_bio01_1981-2010_V.2.1.tif")

if (file.exists(template_file)) {
  template  <- rast(template_file)
  burn_frac <- project(burned_500m, template, method = "average")
  writeRaster(burn_frac, file.path(path_proc, "burn_fraction_1km.tif"), overwrite = TRUE)

  # One binary response per rule
  for (rule in names(burn_rules)) {
    resp <- burn_frac > burn_rules[[rule]]
    writeRaster(resp, file.path(path_proc, paste0("burn_response_", rule, ".tif")),
                overwrite = TRUE)
  }
} else {
  message("CHELSA template not found at ", template_file, "; run the CHELSA download first.")
}


# Prevalence of each burn rule within the study area (for the prior correction in 03)
sa <- vect(file.path(path_raw, "boundaries", "study_area.gpkg"))
prev <- sapply(names(burn_rules), function(rule) {
  r <- rast(file.path(path_proc, paste0("burn_response_", rule, ".tif")))
  global(mask(crop(r, sa), sa), "mean", na.rm = TRUE)[1, 1]
})
readr::write_csv(data.frame(rule = names(prev), prevalence = prev),
                 file.path(path_proc, "prevalence.csv"))
print(prev)

# ---- 2. Predictors --------------------------------------------------------
bio_files <- file.path(path_raw, "chelsa", sprintf("CHELSA_bio%02d_1981-2010_V.2.1.tif", 1:19))
stopifnot("Missing CHELSA layers: run the CHELSA download first" = all(file.exists(bio_files)))

bio <- rast(bio_files)
names(bio) <- paste0("bio", 1:19)          # same names as in 02_brt.R

ghm_file <- file.path(path_raw, "ghm", "gHM_v3_2020c_AA_300m.tif")
stopifnot("Missing gHM: download it into data/raw/ghm/ first" = file.exists(ghm_file))

ghm <- rast(ghm_file)
# ghm <- resample(ghm, bio[[1]], method = "bilinear")   # align to the 1 km CHELSA grid
ghm <- resample(ghm, bio[[1]], method = "average")   # 300 m -> 1 km: average, not bilinear
names(ghm) <- "gHM"

preds <- c(bio, ghm)
writeRaster(preds, file.path(path_proc, "predictors_present.tif"), overwrite = TRUE)  

# ---- 3. Sampling: equal burned/unburned, within study extent --------------
resp_maj <- rast(file.path(path_proc, "burn_response_majority.tif"))
resp_any <- rast(file.path(path_proc, "burn_response_any.tif"))
names(resp_maj) <- "burned_majority"
names(resp_any) <- "burned_any"

stk <- c(preds, resp_maj, resp_any)

# Restrict to the study latitudes (the download box is wider than the study area)
study_area <- vect(file.path(path_raw, "boundaries", "study_area.gpkg"))
stk <- mask(crop(stk, study_area), study_area)



df <- as.data.frame(stk, xy = TRUE, na.rm = TRUE)
message("Valid cells in study extent: ", nrow(df))

# Equal numbers of burned and unburned cells, classified by the majority rule.
# The same cells are kept for the any rule, so both models share one sample.
set.seed(brt_settings$seed)

i_burn   <- which(df$burned_majority == 1)
i_unburn <- which(df$burned_majority == 0)
sample_idx <- c(sample(i_burn,   min(n_per_class, length(i_burn))),
                sample(i_unburn, min(n_per_class, length(i_unburn))))
train <- df[sample_idx, ]

# ---- 4. Spatial folds (k-means on coordinates) ----------------------------
km <- kmeans(train[, c("x", "y")], centers = brt_settings$n_spatial_folds, nstart = 10)
train$fold <- km$cluster

message("Rows per fold and class (majority rule):")
print(table(train$fold, train$burned_majority))

# ---- 5. Save --------------------------------------------------------------
readr::write_csv(train, file.path(path_proc, "train_table.csv"))
message("Saved train_table.csv: ", nrow(train), " rows")


message("\n ... computing prevalence of each burn rule within the study area ...")

# Prevalence of each burn rule within the study area (for the prior correction)
sa <- vect(file.path(path_raw, "boundaries", "study_area.gpkg"))
prev <- sapply(names(burn_rules), function(rule) {
  r <- rast(file.path(path_proc, paste0("burn_response_", rule, ".tif")))
  global(mask(crop(r, sa), sa), "mean", na.rm = TRUE)[1, 1]
})
readr::write_csv(data.frame(rule = names(prev), prevalence = prev),
                 file.path(path_proc, "prevalence.csv"))
print(prev)