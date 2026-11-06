00_get_boundaries.R
# Download the comuna boundaries published by the Biblioteca del Congreso
# Nacional (BCN) and build the study-area layers:
#   comunas_study.gpkg   comunas in the regions Valparaíso to Los Lagos, mainland only
#   regions_study.gpkg   the same, dissolved by region
#   study_area.gpkg      the same, dissolved into one polygon (used to mask rasters)
#
# Source: BCN, comunas_final.zip
#   https://www.bcn.cl/obtienearchivo?id=repositorio/10221/10396/5/comunas_final.zip
#
# BCN has refused automatic downloads before (HTTP 401). If that happens, the
# script stops and tells you where to save the file from your browser.
#
# Run from the repository root:  source("R/00_get_boundaries.R")

source("R/00_config.R")
library(sf)
library(dplyr)

url <- "https://www.bcn.cl/obtienearchivo?id=repositorio/10221/10396/5/comunas_final.zip"
# ---- Fields and values of the BCN layer (hard-coded, checked by inspection) --
# Fields: objectid, shape_leng, dis_elec, cir_sena, cod_comuna, codregion,
#         st_area_sh, st_length_, Region, Comuna, Provincia
region_field <- "Region"
comuna_field <- "Comuna"
keep_fields  <- c("cod_comuna", "codregion", "Region", "Provincia", "Comuna")

# Study regions, spelled exactly as in the BCN layer
study_regions <- c(
  "Región de Valparaíso",
  "Región Metropolitana de Santiago",
  "Región del Libertador Bernardo O'Higgins",
  "Región del Maule",
  "Región de Ñuble",
  "Región del Bío-Bío",
  "Región de La Araucanía",
  "Región de Los Ríos",
  "Región de Los Lagos"
)

# Island comunas of Valparaíso, outside the mainland study area
# (matched ignoring accents and case, in case of spelling variants)
island_comunas <- c("juan fernandez", "isla de pascua")
norm <- function(x) {
  x <- chartr("áéíóúüñÁÉÍÓÚÜÑ", "aeiouunAEIOUUN", enc2utf8(x))
  gsub("[^a-z ]", "", tolower(x))
}

# Equal-area projection centred on the study area (planar operations and areas)
crs_area <- "+proj=laea +lat_0=-38 +lon_0=-72 +datum=WGS84 +units=m +no_defs"

out_dir <- file.path(path_raw, "boundaries")
zip     <- file.path(out_dir, "comunas_final.zip")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---- 1. Download ------------------------------------------------------------
manual_msg <- paste0(
  "Download the file in your browser from\n  ", url,
  "\nsave it as\n  ", normalizePath(zip, mustWork = FALSE), "\nand rerun this script."
)

if (!file.exists(zip) || file.size(zip) == 0) {
  options(timeout = max(600, getOption("timeout")))
  ok <- tryCatch({
    download.file(url, zip, mode = "wb",
                  headers = c(`User-Agent` = "Mozilla/5.0 (X11; Linux x86_64)"))
    TRUE
  }, error = function(e) FALSE, warning = function(w) FALSE)
  if (!ok) {
    if (file.exists(zip)) file.remove(zip)
    stop("The server refused the automatic download.\n", manual_msg, call. = FALSE)
  }
}

if (is.null(tryCatch(unzip(zip, list = TRUE), error = function(e) NULL))) {
  file.remove(zip)
  stop("The downloaded file is not a zip archive.\n", manual_msg, call. = FALSE)
}

src_note <- file.path(out_dir, "boundaries_source.txt")
if (!file.exists(src_note)) {
  writeLines(c(paste("source:", url),
               paste("file date:", format(file.info(zip)$mtime, "%Y-%m-%d")),
               paste("md5:", unname(tools::md5sum(zip)))),
             src_note)
}

unzip(zip, exdir = file.path(out_dir, "bcn"))
shp <- list.files(file.path(out_dir, "bcn"), pattern = "\\.shp$",
                  recursive = TRUE, full.names = TRUE)
stopifnot("No shapefile found in the archive" = length(shp) >= 1)
if (length(shp) > 1) message("Several shapefiles found; using: ", basename(shp[1]))

# ---- 2. Read and inspect ----------------------------------------------------
# If accents look garbled, add: options = "ENCODING=LATIN1"
com <- st_read(shp[1], quiet = TRUE)
message("Comunas: ", nrow(com))
message("Fields: ", paste(names(com), collapse = ", "))
message("CRS: ", st_crs(com)$input)
if (is.na(st_crs(com))) stop("The shapefile has no CRS (.prj missing). Don't guess one.",
                             call. = FALSE)

# Fail early if the file's fields or region names are not what we expect
missing_fields <- setdiff(keep_fields, names(com))
if (length(missing_fields) > 0) {
  stop("Fields not found: ", paste(missing_fields, collapse = ", "), call. = FALSE)
}
missing_regions <- setdiff(study_regions, unique(com[[region_field]]))
if (length(missing_regions) > 0) {
  message("Region names in the file:"); print(sort(unique(com[[region_field]])))
  stop("Study regions not found (check spelling): ",
       paste(missing_regions, collapse = "; "), call. = FALSE)
}

# ---- 3. Study comunas, mainland only ----------------------------------------
com <- com[, keep_fields]
com <- st_transform(com, 4326)

com_study <- com[com[[region_field]] %in% study_regions, ]
message("\nComunas in the nine study regions: ", nrow(com_study))

is_island <- norm(com_study[[comuna_field]]) %in% island_comunas
message("Island comunas removed: ",
        if (any(is_island)) paste(com_study[[comuna_field]][is_island], collapse = ", ")
        else "none found (check the names in 'island_comunas')")
com_study <- com_study[!is_island, ]

# Planar equal-area copy: avoids the spherical engine's strictness about
# repeated vertices, and gives true areas
com_study <- st_make_valid(st_transform(com_study, crs_area))
com_study$area_km2 <- as.numeric(st_area(com_study)) / 1e6

# Sanity check: the study comunas should fall within lon -76..-68, lat -45..-32
bb <- st_bbox(st_transform(com_study, 4326))
message("Bounding box of the study comunas (WGS 84):"); print(round(bb, 2))
if (bb["xmin"] < -77 || bb["ymax"] > -31 || bb["ymin"] < -46) {
  warning("The study area extends further than expected; check for islands or a CRS problem.")
}

message("\nComunas in the study area: ", nrow(com_study))
print(table(com_study[[region_field]]))

# ---- 4. Dissolve to regions and to one study-area polygon -------------------
reg_study <- com_study |>
  group_by(region = .data[[region_field]]) |>
  summarise(area_km2 = sum(area_km2), .groups = "drop")
study_area <- st_sf(name = "study_area", geometry = st_union(com_study))

message(sprintf("\nStudy area: %.0f km2", as.numeric(st_area(study_area)) / 1e6))
print(st_drop_geometry(reg_study))

# ---- 5. Save (back in WGS 84, to match the rasters) -------------------------
st_write(st_transform(com_study,  4326), file.path(out_dir, "comunas_study.gpkg"),
         delete_dsn = TRUE, quiet = TRUE)
st_write(st_transform(reg_study,  4326), file.path(out_dir, "regions_study.gpkg"),
         delete_dsn = TRUE, quiet = TRUE)
st_write(st_transform(study_area, 4326), file.path(out_dir, "study_area.gpkg"),
         delete_dsn = TRUE, quiet = TRUE)
         