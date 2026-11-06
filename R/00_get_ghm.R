# 00_get_ghm.R
# Download the Global Human Modification index v3 (all threats, 2020, 300 m)
# and crop it to the study box. The source file is a cloud-optimized GeoTIFF,
# so only the blocks over the study box are read.
#
# Source: Theobald et al. (2025) Scientific Data 12, 489.
#   Zenodo record 16907328 (DOI 10.5281/zenodo.16907328), CC BY 4.0
#   File HMv20240801_2020c_AA.tif (global, ~9.5 GB, MD5 faa86714ef11b1f2a481324b141522ff)
#
# Safe to rerun: skips the crop if the output already exists.
# Run from the repository root:  source("R/00_get_ghm.R")

source("R/00_config.R")
library(terra)

url <- "https://zenodo.org/records/16907328/files/HMv20240801_2020c_AA.tif?download=1"
#box <- ext(-76, -67, -48, -27)   # same box as MODIS and CHELSA
out <- file.path(path_raw, "ghm", "gHM_v3_2020c_AA_300m.tif")
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)

if (!file.exists(out)) {
  message("Cropping gHM v3 (2020, all threats) ...")
  crop(rast(paste0("/vsicurl/", url)), box, filename = out, overwrite = TRUE)
}

g <- rast(out)
print(global(g, range, na.rm = TRUE))   # values should lie between 0 and 1

readr::write_csv(
  data.frame(source = url, file = out,
             sha256  = digest::digest(out, algo = "sha256", file = TRUE),
             written = format(file.info(out)$mtime, "%Y-%m-%d")),
  file.path(path_raw, "ghm_manifest.csv")
)