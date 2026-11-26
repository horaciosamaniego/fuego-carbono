# 00_get_chelsa.R
# Download CHELSA V2.1 bioclimatic layers and crop them to the study box:
#   - present day, 1981-2010 (bio1-bio19)
#   - CHELSA CMIP6 projections, 2041-2070, for the GCMs in 00_config.R
#     under SSP3-7.0 and SSP5-8.5
#
# Safe to rerun: files that already exist are skipped, so an interrupted run
# can simply be restarted.
# Writes data/raw/chelsa_manifest.csv (source URL, status, SHA-256, date written)
# for the provenance table in the README.
#
# Run from the repository root:  source("R/00_get_chelsa.R")
# Needs the 'digest' package for the checksums.

source("R/00_config.R")
library(terra)

server        <- "https://os.unil.cloud.switch.ch/chelsa02/"
box           <- ext(-76, -67, -48, -27)   # lon -76 to -67, lat -48 to -27 (same box as MODIS)
ssps          <- c("ssp126", "ssp370", "ssp585")
future_period <- "2041-2070"

dir_present <- file.path(path_raw, "chelsa")
dir_future  <- file.path(path_raw, "chelsa_future")
dir.create(dir_present, recursive = TRUE, showWarnings = FALSE)
dir.create(dir_future,  recursive = TRUE, showWarnings = FALSE)

# ---- Helpers ---------------------------------------------------------------

# List the file paths stored on the server under a prefix.
# The CHELSA server is a public storage bucket that can list its own contents.
list_keys <- function(prefix) {
  url <- paste0(server, "?list-type=2&prefix=", prefix)
  x <- tryCatch(paste(readLines(url, warn = FALSE), collapse = ""),
                error = function(e) "")
  regmatches(x, gregexpr("(?<=<Key>)[^<]+(?=</Key>)", x, perl = TRUE))[[1]]
}

# Read one remote layer, crop it to the study box, and save it.
# Returns "skipped", "downloaded" or "failed".
fetch <- function(key, out) {
  if (file.exists(out)) return("skipped")
  message("  ", basename(out))
  ok <- tryCatch({
    crop(rast(paste0("/vsicurl/", server, key)), box, filename = out, overwrite = TRUE)
    TRUE
  }, error = function(e) {
    message("  FAILED: ", conditionMessage(e))
    if (file.exists(out)) file.remove(out)   # don't leave a partial file behind
    FALSE
  })
  if (ok) "downloaded" else "failed"
}

targets <- list()
add_target <- function(var, period, gcm, ssp, key, out) {
  targets[[length(targets) + 1]] <<- data.frame(
    var = var, period = period, gcm = gcm, ssp = ssp,
    url = paste0(server, key), file = out, status = fetch(key, out)
  )
}

# ---- 1. Present day, 1981-2010 (known path pattern) ------------------------
message("Present day, 1981-2010")
for (i in 1:19) {
  id    <- sprintf("bio%02d", i)
  fname <- sprintf("CHELSA_%s_1981-2010_V.2.1.tif", id)
  key   <- sprintf("chelsa/global/bioclim/%s/1981-2010/%s", id, fname)
  add_target(id, "1981-2010", NA_character_, NA_character_,
             key, file.path(dir_present, fname))
}

# ---- 2. CMIP6 projections, 2041-2070 (paths read from the server) ----------
message("CMIP6, ", future_period)
future_ok <- any(grepl(future_period, list_keys("chelsa/global/bioclim/bio01/")))

if (!future_ok) {
  warning("Could not list the projection files on the server (listing may be ",
          "disabled). The present-day layers were still processed. Copy one ",
          "future file link from the CHELSA browser so the paths can be set by hand.")
} else {
  for (i in 1:19) {
    id   <- sprintf("bio%02d", i)
    keys <- list_keys(sprintf("chelsa/global/bioclim/%s/", id))
    keys <- keys[grepl(future_period, keys) & grepl("\\.tif$", keys)]

    for (gcm in gcms_cmip6) for (ssp in ssps) {
      k <- keys[grepl(gcm, keys, ignore.case = TRUE) &
                grepl(ssp, keys, ignore.case = TRUE)]
      if (length(k) != 1) {
        warning(sprintf("%s %s %s: found %d files, expected 1", id, gcm, ssp, length(k)))
        next
      }
      add_target(id, future_period, gcm, ssp, k, file.path(dir_future, basename(k)))
    }
  }
}

# ---- 3. Manifest -----------------------------------------------------------
manifest <- do.call(rbind, targets)
have <- file.exists(manifest$file)

manifest$sha256  <- NA_character_
manifest$written <- NA_character_
manifest$sha256[have] <- vapply(manifest$file[have],
                                function(f) digest::digest(f, algo = "sha256", file = TRUE),
                                character(1))
manifest$written[have] <- format(file.info(manifest$file[have])$mtime, "%Y-%m-%d")

readr::write_csv(manifest, file.path(path_raw, "chelsa_manifest.csv"))

message("\nFiles by period and status:")
print(table(manifest$period, manifest$status))
if (future_ok) {
  message("\nProjection files by GCM and scenario (expect 19 in each cell):")
  fut <- manifest[manifest$period == future_period & have, ]
  print(table(fut$gcm, fut$ssp))
}
if (any(manifest$status == "failed")) {
  message("Some layers failed. Rerun this script to retry only those.")
}