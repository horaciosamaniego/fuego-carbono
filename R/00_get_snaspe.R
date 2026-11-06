# 00_get_snaspe.R
# Download the protected-area boundaries published by the Ministerio del
# Medio Ambiente (MMA) and keep all designations, flagging the SNASPE
# categories (Parque Nacional, Reserva Nacional, Monumento Natural), so that
# results can be reported both by unit and by protected-area type.
#
# Source: MMA open-data portal "Líneas de Base Públicas", areas-protegidas_shapefile.zip
#   https://lineasdebasepublicas.mma.gob.cl/datos_abiertos/dataset/b08586a7-04b9-4fc8-abe2-9febcd570f2c
# (The BCN Snaspe.zip layer was checked and found to be outdated.)
#
# Use:
#   1. Run once. The script downloads and unzips the file, then prints the
#      fields, the CRS, and the values of candidate category fields.
#   2. Check the printed values of 'designacio'. If the SNASPE categories are
#      spelled differently, edit 'snaspe_types'. List any designations with no
#      land to burn (e.g. marine areas) in 'exclude_types'. Run again.
#
# Outputs (data/raw/snaspe/):
#   protected_areas.gpkg        all designations nationwide, with a 'snaspe' flag
#   protected_areas_study.gpkg  units in the regions Valparaíso to Los Lagos, mainland only
#
# Run from the repository root:  source("R/00_get_snaspe.R")

source("R/00_config.R")
library(sf)

url          <- paste0("https://lineasdebasepublicas.mma.gob.cl/datos_abiertos/dataset/",
                       "b08586a7-04b9-4fc8-abe2-9febcd570f2c/resource/",
                       "5eb4342b-e8f7-4346-a115-015a382f0633/download/",
                       "areas-protegidas_shapefile.zip")
type_field    <- "designacio"   # protected-area type (other key fields: nombre_ap, region)
snaspe_types  <- c("Parque Nacional", "Reserva Nacional", "Monumento Natural")
# Marine designations have no land to burn. (Spellings as in the MMA layer.)
exclude_types <- c("Área Marina Costera Protegida", "Parque Marino", "Reserva Marina")

# Compare text ignoring accents and case
norm <- function(x) tolower(iconv(x, to = "ASCII//TRANSLIT"))

# Equal-area projection centred on the study area, for area calculations
crs_area <- "+proj=laea +lat_0=-38 +lon_0=-72 +datum=WGS84 +units=m +no_defs"

out_dir <- file.path(path_raw, "snaspe")
zip     <- file.path(out_dir, "areas-protegidas_shapefile.zip")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---- 1. Download and unzip -------------------------------------------------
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
    if (file.exists(zip)) file.remove(zip)   # don't leave an empty file behind
    stop("The server refused the automatic download.\n", manual_msg, call. = FALSE)
  }
}

# Make sure it really is a zip archive (a refused request can return a web page)
contents <- tryCatch(unzip(zip, list = TRUE), error = function(e) NULL)
if (is.null(contents)) {
  file.remove(zip)
  stop("The downloaded file is not a zip archive.\n", manual_msg, call. = FALSE)
}

# Provenance note (written once, whether the file came from R or the browser)
src_note <- file.path(out_dir, "snaspe_source.txt")
if (!file.exists(src_note)) {
  writeLines(c(paste("source:", url),
               paste("file date:", format(file.info(zip)$mtime, "%Y-%m-%d")),
               paste("md5:", unname(tools::md5sum(zip)))),
             src_note)
}
unzip(zip, exdir = file.path(out_dir, "mma"))

shp <- list.files(file.path(out_dir, "mma"), pattern = "\\.shp$",
                  recursive = TRUE, full.names = TRUE)
stopifnot("No shapefile found in the archive" = length(shp) >= 1)
if (length(shp) > 1) {
  message("Several shapefiles found:\n  ", paste(basename(shp), collapse = "\n  "),
          "\nUsing the first. Set 'shp_pick' below if another one is the right layer.")
}
shp_pick <- 1   # index into the list above

# Attribute text in Chilean shapefiles is often Latin-1. If accents look
# garbled, add: options = "ENCODING=LATIN1"
pa <- st_read(shp[shp_pick], quiet = TRUE)

# ---- 2. Inspect -------------------------------------------------------------
message("Features: ", nrow(pa))
message("Fields: ", paste(names(pa), collapse = ", "))
message("CRS: ", st_crs(pa)$input)
if (is.na(st_crs(pa))) warning("The shapefile has no CRS (.prj missing). Ask before guessing one.")

for (f in names(pa)[sapply(st_drop_geometry(pa), is.character)]) {
  v <- unique(pa[[f]])
  if (length(v) <= 30) { message("\nValues of '", f, "':"); print(sort(v)) }
}

# ---- 3. Keep all protected-area types, flag SNASPE --------------------------
# Every designation is kept so results can be reported by type. The 'snaspe'
# flag marks the three SNASPE categories, which stay the core of the analysis.
pa <- st_make_valid(pa)
pa <- st_transform(pa, 4326)

pa$snaspe <- norm(pa[[type_field]]) %in% norm(snaspe_types)
if (!any(pa$snaspe)) {
  stop("No units matched 'snaspe_types'. Compare it with the values of '",
       type_field, "' printed above.", call. = FALSE)
}

# Drop designations with no land to burn (e.g. marine areas), once chosen
pa <- pa[!norm(pa[[type_field]]) %in% norm(exclude_types), ]

message("\nProtected areas nationwide, by type (TRUE = SNASPE):")
print(table(pa[[type_field]], pa$snaspe))
st_write(pa, file.path(out_dir, "protected_areas.gpkg"), delete_dsn = TRUE, quiet = TRUE)

# ---- 4. Study-area subset: regions Valparaíso to Los Lagos, mainland only ---
# Region names are matched ignoring accents and case. The Región Metropolitana
# lies between Valparaíso and O'Higgins, so it is part of the study area.
study_patterns <- c("valparaiso", "metropolitana", "higgins", "maule", "nuble",
                    "biobio", "araucania", "los rios", "los lagos")

in_region <- grepl(paste(study_patterns, collapse = "|"), norm(pa$region))

# The mainland box excludes Valparaíso's islands (Juan Fernández, Rapa Nui)
mainland <- st_as_sfc(st_bbox(c(xmin = -76, xmax = -67, ymin = -48, ymax = -27),
                              crs = st_crs(4326)))
in_box <- lengths(st_intersects(pa, mainland)) > 0

study <- pa[in_region & in_box, ]
message("\nProtected areas in the study area, by type and region:")
print(table(study[[type_field]], study$region))

st_write(study, file.path(out_dir, "protected_areas_study.gpkg"),
         delete_dsn = TRUE, quiet = TRUE)

# ---- 5. Checks ---------------------------------------------------------------
# Recently created units should be present (created 2018 and 2012)
for (p in c("pumalin", "alerce costero")) {
  message("Contains '", p, "': ", any(grepl(p, norm(study$nombre_ap))))
}

# Is one protected area stored as several features (e.g. one per region)?
# If so, per-unit results must be aggregated by cod_rnap.
dup <- unique(study$cod_rnap[duplicated(study$cod_rnap)])
message("\nUnits stored as more than one feature: ", length(dup))
if (length(dup) > 0) {
  print(st_drop_geometry(study[study$cod_rnap %in% dup,
                               c("cod_rnap", "nombre_ap", "region", type_field)]))
}

# Overlaps: designations can cover the same land (e.g. a santuario inside a
# parque, or a biosphere reserve around several parks). Summing areas across
# types then double counts, so totals across types need a union.
# Done in a planar equal-area projection: the spherical engine rejects some
# polygons in this layer (repeated vertices), the planar one does not.
overlap <- tryCatch({
  sp      <- st_make_valid(st_transform(study, crs_area))
  a_sum   <- sum(st_area(sp))
  a_union <- st_area(st_union(sp))
  100 * (1 - as.numeric(a_union / a_sum))
}, error = function(e) { message("Overlap check failed: ", conditionMessage(e)); NA })
message(sprintf("\nOverlap between units: %.1f%% of the summed area", overlap))
