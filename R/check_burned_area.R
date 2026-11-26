# check_burned_area.R
# Quality checks on the burned-area layers built by 01_prep.R:
#   1. Per-tile table: valid cells and burned share for each MODIS tile
#      (flags tiles that are empty or have no burns at all)
#   2. Edge table: valid and burned share in narrow strips on both sides of
#      every shared tile edge (a sharp jump suggests a seam)
#   3. Map of the 500 m mosaic with tile outlines and the study area
#   4. Latitude profile of burning within the study area (1 km layer)
#
# Needs data/processed/burned_500m.tif. Add this line to 01_prep.R right after
# the mosaic is built:
#   writeRaster(burned_500m, file.path(path_proc, "burned_500m.tif"),
#               overwrite = TRUE, datatype = "INT1U")
#
# Outputs: outputs/figures/check_burned_500m.png
#          outputs/tables/check_burned_tiles.csv
#          outputs/tables/check_burned_edges.csv
#          outputs/tables/check_burned_latitude.csv
#
# Run from the repository root:  source("R/check_burned_area.R")

source("R/00_config.R")
library(terra)

burn_dir    <- file.path(path_raw, "mcd64a1")             # MODIS .hdf files
mosaic_file <- file.path(path_proc, "burned_500m.tif")
frac_file   <- file.path(path_proc, "burn_fraction_1km.tif")
study_file  <- file.path(path_raw, "boundaries", "study_area.gpkg")
strip_cells <- 20                                         # strip width: 20 cells = 10 km

dir.create(file.path(path_out, "figures"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(path_out, "tables"),  recursive = TRUE, showWarnings = FALSE)

if (!file.exists(mosaic_file)) {
  stop("Missing ", mosaic_file, ". Add the writeRaster line shown at the top ",
       "of this script to 01_prep.R and rerun it.", call. = FALSE)
}
b <- rast(mosaic_file)

# ---- Tile extents, read from one file per tile (metadata only, fast) -------
files   <- list.files(burn_dir, pattern = "\\.hdf$", full.names = TRUE)
tile_of <- sub(".*\\.(h\\d{2}v\\d{2})\\..*", "\\1", basename(files))
first   <- files[!duplicated(tile_of)]
tiles   <- tile_of[!duplicated(tile_of)]
tile_ext <- setNames(lapply(first, function(f) ext(rast(describe(f, sds = TRUE)$name[1]))),
                     tiles)
message("Tiles found: ", length(tiles), " (", paste(sort(tiles), collapse = ", "), ")")

# ---- 1. Per-tile table -------------------------------------------------------
strip_stats <- function(e) {
  r     <- crop(b, e)
  valid <- global(r, "notNA")[1, 1]
  burn  <- if (valid > 0) global(r, "sum", na.rm = TRUE)[1, 1] else 0
  c(cells = ncell(r), valid = valid, burned = burn)
}

per_tile <- do.call(rbind, lapply(tiles, function(t) {
  s <- strip_stats(tile_ext[[t]])
  data.frame(tile = t, cells = s[["cells"]], valid_cells = s[["valid"]],
             valid_share  = s[["valid"]] / s[["cells"]],
             burned_cells = s[["burned"]],
             burned_share = if (s[["valid"]] > 0) s[["burned"]] / s[["valid"]] else NA)
}))
per_tile$flag <- ifelse(per_tile$valid_cells == 0, "EMPTY: no valid data",
                 ifelse(per_tile$burned_cells == 0, "no burns at all", ""))

message("\n1. Per tile (burned_share = burned cells / valid cells):")
print(per_tile, digits = 3)
write.csv(per_tile, file.path(path_out, "tables", "check_burned_tiles.csv"), row.names = FALSE)

# ---- 2. Edge (seam) table ----------------------------------------------------
# For tiles that share an edge, compare thin strips on either side of it.
# Burned share can differ naturally across 10 km, but a jump in valid share
# over land, or the same sharp jump at every edge, points to a processing seam.
hv <- data.frame(tile = tiles,
                 h = as.integer(substr(tiles, 2, 3)),
                 v = as.integer(substr(tiles, 5, 6)))
w <- strip_cells * res(b)[1]

edges <- list()
for (i in seq_len(nrow(hv))) for (j in seq_len(nrow(hv))) {
  a <- hv[i, ]; n <- hv[j, ]
  e1 <- tile_ext[[a$tile]]; e2 <- tile_ext[[n$tile]]
  if (n$v == a$v && n$h == a$h + 1) {                 # neighbour to the east
    x0 <- xmax(e1)
    y  <- c(max(ymin(e1), ymin(e2)), min(ymax(e1), ymax(e2)))
    sa <- ext(x0 - w, x0, y[1], y[2]); sb <- ext(x0, x0 + w, y[1], y[2])
    side <- "east"
  } else if (n$h == a$h && n$v == a$v + 1) {          # neighbour to the south
    y0 <- ymin(e1)
    x  <- c(max(xmin(e1), xmin(e2)), min(xmax(e1), xmax(e2)))
    sa <- ext(x[1], x[2], y0, y0 + w); sb <- ext(x[1], x[2], y0 - w, y0)
    side <- "south"
  } else next
  A <- strip_stats(sa); B <- strip_stats(sb)
  edges[[length(edges) + 1]] <- data.frame(
    tile_a = a$tile, tile_b = n$tile, neighbour = side,
    valid_share_a  = A[["valid"]] / A[["cells"]],
    valid_share_b  = B[["valid"]] / B[["cells"]],
    burned_share_a = if (A[["valid"]] > 0) A[["burned"]] / A[["valid"]] else NA,
    burned_share_b = if (B[["valid"]] > 0) B[["burned"]] / B[["valid"]] else NA
  )
}
edges <- do.call(rbind, edges)

message("\n2. Strips of ", strip_cells, " cells on each side of shared tile edges:")
print(edges, digits = 3)
write.csv(edges, file.path(path_out, "tables", "check_burned_edges.csv"), row.names = FALSE)

# ---- 3. Map ------------------------------------------------------------------
png(file.path(path_out, "figures", "check_burned_500m.png"),
    width = 1800, height = 2200, res = 200)
plot(b, type = "classes", col = c("grey85", "firebrick"),
     plg = list(legend = c("not burned", "burned")),
     main = paste0("Burned at least once, ", min(fire_years), "-", max(fire_years),
                   " (MCD64A1, 500 m)"))
for (t in tiles) {
  e <- tile_ext[[t]]
  lines(as.polygons(e, crs = crs(b)), col = "blue", lty = 2)
  text(mean(c(xmin(e), xmax(e))), ymax(e) - 0.04 * (ymax(e) - ymin(e)), t,
       col = "blue", cex = 0.8)
}
if (file.exists(study_file)) {
  lines(project(vect(study_file), crs(b)), col = "black", lwd = 1.5)
}
dev.off()
message("\n3. Map written to outputs/figures/check_burned_500m.png ",
        "(the sinusoidal projection makes it look skewed; that's normal)")

# ---- 4. Latitude profile within the study area -------------------------------
if (file.exists(frac_file)) {
  bf <- rast(frac_file)
  if (file.exists(study_file)) bf <- mask(crop(bf, vect(study_file)), vect(study_file))
  lat_band <- floor(init(bf, "y"))
  prof <- zonal(c(bf, bf > 0.5), lat_band, fun = "mean", na.rm = TRUE)
  names(prof) <- c("lat_band", "mean_burn_fraction", "share_majority_burned")
  prof <- prof[order(prof$lat_band, decreasing = TRUE), ]

  message("\n4. Burning by 1-degree latitude band, north to south",
          if (file.exists(study_file)) " (study area only)" else " (whole box)", ":")
  print(prof, digits = 3, row.names = FALSE)
  write.csv(prof, file.path(path_out, "tables", "check_burned_latitude.csv"), row.names = FALSE)
} else {
  message("\n4. Skipped: ", frac_file, " not found (needs the CHELSA template step in 01_prep.R).")
}
