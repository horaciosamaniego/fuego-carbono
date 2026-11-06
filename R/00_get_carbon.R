# 00_get_carbon.R
# Download the irrecoverable-carbon layers (Noon et al. 2022, 2024 update)
# from Zenodo, verify them, and crop every GeoTIFF inside the archives to the
# study box.
#
# Source: Zenodo record 17645053 (DOI 10.5281/zenodo.17645053), CC BY-NC 4.0
#   01_Irrecoverable_Carbon_Total_v1a_2024.zip   total irrecoverable carbon, 2024 (~2.7 GB)
#   12_Uncertainty_Irrecoverable_Carbon.zip      uncertainty layers (~1.1 GB)
#   17_Ecosystem_v1a_300m.zip                    ecosystem classes (~136 MB)
#   21_...Update Summary_2025.pdf                what changed since the 2022 paper
#
# Safe to rerun: downloads resume where they stopped (including partial files
# left by wget), and cropped files that already exist are skipped.
# Writes data/raw/noon2022_manifest.csv.
#
# Run from the repository root:  source("R/00_get_carbon.R")
# Needs the 'curl', 'jsonlite' and 'digest' packages.

source("R/00_config.R")
library(terra)

record  <- "17645053"
dest    <- file.path(path_raw, "noon2022")
box     <- ext(-76, -67, -48, -27)   # same box as MODIS and CHELSA
dir.create(dest, recursive = TRUE, showWarnings = FALSE)

files <- c(
  "01_Irrecoverable_Carbon_Total_v1a_2024.zip",
  "12_Uncertainty_Irrecoverable_Carbon.zip",
  "17_Ecosystem_v1a_300m.zip",                 # ecosystem classes behind the carbon estimates
  # (categorical: resample with method = "mode")
  "21_Irrecoverable Carbon Data Update Summary_2025.pdf"
)
urls  <- sprintf("https://zenodo.org/records/%s/files/%s?download=1",
                 record, utils::URLencode(files))
local <- file.path(dest, files)

# ---- 1. Download (resumable) ----------------------------------------------
message("Downloading from Zenodo record ", record, " ...")
res <- curl::multi_download(urls, local, resume = TRUE, progress = TRUE)
if (!all(res$success)) {
  print(res[!res$success, c("destfile", "status_code", "error")])
  stop("Some downloads failed. Rerun this script to resume them.")
}

# ---- 2. Verify against Zenodo's published MD5 checksums -------------------
api <- tryCatch(jsonlite::fromJSON(sprintf("https://zenodo.org/api/records/%s", record)),
                error = function(e) NULL)
md5_expected <- rep(NA_character_, length(files))
if (!is.null(api)) {
  idx <- match(files, api$files$key)
  md5_expected <- sub("^md5:", "", api$files$checksum[idx])
} else {
  warning("Could not read checksums from the Zenodo API; files were not verified.")
}
md5_observed <- unname(tools::md5sum(local))
bad <- !is.na(md5_expected) & md5_observed != md5_expected
if (any(bad)) {
  stop("Checksum mismatch for: ", paste(files[bad], collapse = ", "),
       ". Delete those files and rerun.")
}
message("Downloads verified.")

# ---- 3. List archive contents ---------------------------------------------
zips <- local[grepl("\\.zip$", local)]
for (z in zips) {
  message("\nContents of ", basename(z), ":")
  print(utils::unzip(z, list = TRUE)[, c("Name", "Length")])
}

# ---- 4. Crop every GeoTIFF in the archives to the study box ---------------
# Each .tif is extracted to a temporary folder, cropped, and then deleted,
# so the global layers never stay on disk.
unzip_tool <- if (nzchar(Sys.which("unzip"))) "unzip" else "internal"
tmp <- file.path(dest, "_tmp")
dir.create(tmp, showWarnings = FALSE)

cropped <- list()
for (z in zips) {
  tifs <- utils::unzip(z, list = TRUE)$Name
  tifs <- tifs[grepl("\\.tif$", tifs, ignore.case = TRUE)]
  for (t in tifs) {
    out <- file.path(dest, sub("\\.tif$", "_chile.tif", basename(t), ignore.case = TRUE))
    if (!file.exists(out)) {
      message("Cropping ", t)
      utils::unzip(z, files = t, exdir = tmp, junkpaths = TRUE, unzip = unzip_tool)
      crop(rast(file.path(tmp, basename(t))), box, filename = out, overwrite = TRUE)
      file.remove(file.path(tmp, basename(t)))
    }
    cropped[[length(cropped) + 1]] <- data.frame(archive = basename(z), layer = t, file = out)
  }
}
unlink(tmp, recursive = TRUE)

# ---- 5. Manifest -----------------------------------------------------------
cropped <- do.call(rbind, cropped)
cropped$sha256  <- vapply(cropped$file, function(f) digest::digest(f, algo = "sha256", file = TRUE),
                          character(1))
cropped$written <- format(file.info(cropped$file)$mtime, "%Y-%m-%d")

downloads <- data.frame(archive = files, url = urls,
                        md5_zenodo = md5_expected, md5_local = md5_observed)
manifest <- merge(downloads, cropped, by = "archive", all.x = TRUE)
readr::write_csv(manifest, file.path(path_raw, "noon2022_manifest.csv"))

message("\nCropped layers:")
print(cropped[, c("archive", "layer")])