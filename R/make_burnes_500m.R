# make_burned_500m.R
# Builds data/processed/burned_500m.tif, the 500 m burned/unburned mosaic that
# check_burned_area.R needs for Figure S1, straight from the MCD64A1 .hdf files.
# No need to rerun 01_prep.R.
#
#   1 = burned at least once in fire_years, 0 = never burned, NA = never mapped
#   (MCD64A1 "Burn Date": 1-366 = day of burning, 0 = unburned,
#    -1 = unmapped, -2 = water)
#
# Kept in the native MODIS sinusoidal grid, as check_burned_area.R expects.
# Run from the repository root:   Rscript R/make_burned_500m.R
# Then:                           Rscript R/check_burned_area.R
# Takes a while (one read per monthly file: 6 tiles x 300 months).

source("R/00_config.R")
library(terra)

burn_dir <- file.path(path_raw, "mcd64a1")
out_file <- file.path(path_proc, "burned_500m.tif")

files <- list.files(burn_dir, pattern = "\\.hdf$", full.names = TRUE, recursive = TRUE)
if (!length(files)) stop("No .hdf files in ", burn_dir, call. = FALSE)

yr      <- as.integer(sub(".*\\.A(\\d{4})\\d{3}\\..*", "\\1", basename(files)))
files   <- files[yr %in% fire_years]
tile_of <- sub(".*\\.(h\\d{2}v\\d{2})\\..*", "\\1", basename(files))
message(length(files), " monthly files, tiles: ", paste(sort(unique(tile_of)), collapse = ", "))

# -2, -1 -> NA; 0 -> 0; 1..366 -> 1
rcl <- rbind(c(-Inf, -0.5, NA), c(-0.5, 0.5, 0), c(0.5, Inf, 1))

one_tile <- function(fs, tile) {
  acc <- NULL
  for (i in seq_along(fs)) {
    r <- rast(describe(fs[i], sds = TRUE)$name[1])        # first subdataset = Burn Date
    b <- classify(r, rcl)
    acc <- if (is.null(acc)) b else max(acc, b, na.rm = TRUE)
    if (i %% 60 == 0 || i == length(fs)) message("  ", tile, ": ", i, "/", length(fs))
  }
  names(acc) <- "burned"
  acc
}

by_tile <- split(files, tile_of)
tiles   <- Map(function(fs, t) one_tile(sort(fs), t), by_tile, names(by_tile))

burned_500m <- mosaic(sprc(unname(tiles)), fun = "max")
dir.create(path_proc, recursive = TRUE, showWarnings = FALSE)
writeRaster(burned_500m, out_file, overwrite = TRUE, datatype = "INT1U")

message("Written ", out_file, ": ", global(burned_500m, "sum", na.rm = TRUE)[1, 1],
        " burned pixels of ", global(burned_500m, "notNA")[1, 1], " mapped")
        