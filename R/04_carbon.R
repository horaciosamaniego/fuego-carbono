# 04_carbon.R
# Irrecoverable carbon stock and expected loss to fire, summarised by
# comuna, protected-area unit, protected-area type, ecosystem and region.
# Produces the appendix tables.
#
# Definitions (per 300 m cell i, scenario s):
#   stock_i   = C_i x area_i                  irrecoverable carbon (Mg C)
#   loss_i,s  = P_i,s x stock_i               expected loss (Mg C)
# where C is irrecoverable carbon density (Mg C/ha, Noon et al.) and P the
# corrected probability of burning at least once in ~25 years (03_project.R).
# Expected loss assumes a fire removes the irrecoverable carbon it reaches
# (D7), so it is an upper bound.
#
# Everything is computed on the 300 m carbon grid so that small protected
# areas are represented; P (1 km) is carried down unchanged (nearest
# neighbour). Polygon edges are weighted by the fraction of each cell covered.
#
# Inputs:  carbon, uncertainty and ecosystem layers (00_get_carbon.R)
#          fire probabilities, data/processed/projections/<set>/ (03_project.R)
#          comunas, regions, study area (00_get_boundaries.R)
#          protected areas (00_get_snaspe.R)
# Runs every predictor set that has projections (e.g. full and reduced).
#
# Outputs: outputs/tables/appendix_<level>_<rule>_<set>.csv
#          level = comunas, pa_units, pa_types, ecosystems, regions
#          outputs/tables/appendix_predictor_set_comparison.csv
#          (performance, top predictors and study-area totals per set and rule)
#
# Run from the repository root:  source("R/04_carbon.R")

source("R/00_config.R")
source("R/00_pa_helpers.R")
library(terra)
library(sf)

rules    <- names(burn_rules)
ssps     <- c("ssp126", "ssp370", "ssp585")
n_years  <- length(fire_years)            # P refers to this window (~25 years)
tab_dir  <- file.path(path_out, "tables")

# Every predictor set that has projections (run 02_brt.R and 03_project.R for each)
sets_to_run <- names(predictor_sets)[
  dir.exists(file.path(path_proc, "projections", names(predictor_sets)))]
# Keep only sets with projections for every scenario (skips sets dropped from the paper)
has_all <- function(s) all(file.exists(file.path(path_proc, "projections", s,
  paste0("prob_", rep(rules, each = length(ssps)), "_", ssps, "_mean.tif"))))
skipped <- sets_to_run[!vapply(sets_to_run, has_all, logical(1))]
if (length(skipped)) message("Skipping sets without projections for every scenario: ",
                             paste(skipped, collapse = ", "))
sets_to_run <- setdiff(sets_to_run, skipped)
if (length(sets_to_run) == 0) {
  stop("No projections found. Run 02_brt.R and 03_project.R first.", call. = FALSE)
}
message("Predictor sets with projections: ", paste(sets_to_run, collapse = ", "))
crs_area <- "+proj=laea +lat_0=-38 +lon_0=-72 +datum=WGS84 +units=m +no_defs"
dir.create(tab_dir, recursive = TRUE, showWarnings = FALSE)

# ---- Input layers ----------------------------------------------------------------
# File names come from 00_get_carbon.R ("<original name>_chile.tif").
# Each pattern must match exactly one file; adjust if the archives differ.
find1 <- function(pattern, dir = file.path(path_raw, "noon2022")) {
  f <- list.files(dir, pattern = pattern, full.names = TRUE, ignore.case = TRUE)
  if (length(f) != 1) {
    message("Files in ", dir, ":"); print(basename(list.files(dir, pattern = "_chile\\.tif$")))
    stop("Pattern '", pattern, "' matched ", length(f), " files; it must match exactly one.",
         call. = FALSE)
  }
  f
}
carbon_file <- find1("Irrecoverable.*Total.*_chile\\.tif$")
unc_file    <- find1("Uncertainty.*Irrecoverable.*_chile\\.tif$")   # TODO: confirm meaning
eco_file    <- find1("Ecosystem.*_chile\\.tif$")
message("Carbon:      ", basename(carbon_file))
message("Uncertainty: ", basename(unc_file))
message("Ecosystems:  ", basename(eco_file))

sa <- vect(file.path(path_raw, "boundaries", "study_area.gpkg"))

c_dens <- mask(crop(rast(carbon_file), sa), sa)
# No irrecoverable carbon is mapped for water, ice, bare and urban land: count it as 0
c_dens <- mask(ifel(is.na(c_dens), 0, c_dens), sa)
c_unc  <- resample(rast(unc_file), c_dens, method = "bilinear")
c_unc  <- mask(ifel(is.na(c_unc), 0, c_unc), sa)
eco    <- mask(resample(rast(eco_file), c_dens, method = "near"), sa)

area      <- mask(cellSize(c_dens, unit = "ha"), sa)
stock     <- c_dens * area
stock_unc <- c_unc * area

# terra evaluates raster arithmetic lazily: without writing results to disk, every
# extract() would recompute the whole chain from the source files, polygon by polygon.
# Compute the carbon base layers once and cache them (delete the file if inputs change).
base_f <- file.path(path_proc, "carbon_base_300m.tif")
if (!file.exists(base_f)) {
  message("Computing carbon base layers (once) ...")
  base <- c(area, stock, stock_unc, eco)
  names(base) <- c("area", "stock", "stock_unc", "eco")
  writeRaster(base, base_f, overwrite = TRUE, gdal = c("COMPRESS=DEFLATE", "BIGTIFF=IF_SAFER"))
}
base      <- rast(base_f)
area      <- base[["area"]]
stock     <- base[["stock"]]
stock_unc <- base[["stock_unc"]]
eco       <- base[["eco"]]

if (!exists("force")) force <- FALSE   # TRUE = recompute every set x rule, even if its tables already exist

# Fire probability on the 300 m grid (nearest neighbour keeps the 1 km values)
p_on_grid <- function(f) {
  if (!file.exists(f)) stop("Missing ", f, ". Run 03_project.R for set '", set, "'.",
                            call. = FALSE)
  resample(rast(f), c_dens, method = "near")
}

# ---- Polygons -----------------------------------------------------------------------
comunas <- vect(file.path(path_raw, "boundaries", "comunas_study.gpkg"))
regions <- vect(file.path(path_raw, "boundaries", "regions_study.gpkg"))

pa_sf <- st_read(file.path(path_raw, "snaspe", "protected_areas_study.gpkg"), quiet = TRUE)
pa_sf <- st_make_valid(st_transform(pa_sf, crs_area))     # planar: avoids s2 vertex errors

# Units: merge features of the same protected area (e.g. split by region)
pa_units <- do.call(rbind, lapply(split(pa_sf, pa_sf$cod_rnap), function(x) {
  st_sf(cod_rnap = x$cod_rnap[1], nombre_ap = x$nombre_ap[1],
        designacio = x$designacio[1], snaspe = x$snaspe[1],
        region = paste(sort(unique(x$region)), collapse = "; "),
        geometry = st_union(x))
}))
# Types: union within each designation, so overlapping units aren't counted twice
pa_types <- do.call(rbind, lapply(split(pa_sf, pa_sf$designacio), function(x) {
  st_sf(designacio = x$designacio[1], snaspe = x$snaspe[1], n_units = length(unique(x$cod_rnap)),
        geometry = st_union(x))
}))
# Inside vs outside any protected area (union of all designations)
# Inside vs outside protected areas: all designations except biosphere reserves (D10)
pa_all  <- st_union(pa_sf[!is_biosphere(pa_sf$designacio), ])
sa_sf   <- st_transform(st_as_sf(sa), crs_area)
outside <- st_difference(st_union(sa_sf), pa_all)
summary_polys <- st_sf(
  name = c("Study area", "Inside protected areas (excl. biosphere reserves)", "Outside protected areas"),
  geometry = c(st_union(sa_sf), pa_all, outside))

to_vect <- function(x) vect(st_transform(x, 4326))

# ---- Summaries -----------------------------------------------------------------------
# Sum each layer within each polygon, weighting cells by the covered fraction
poly_sums <- function(stack, polys) {
  e <- extract(stack, polys, exact = TRUE)
  w <- e[, names(stack), drop = FALSE] * e$fraction
  w[is.na(w)] <- 0
  s <- rowsum(w, e$ID)
  out <- as.data.frame(matrix(0, nrow(polys), ncol(s), dimnames = list(NULL, colnames(s))))
  out[as.integer(rownames(s)), ] <- s
  out
}
# Ecosystems are a raster: sum each layer by class
eco_sums <- function(stack) {
  z <- zonal(stack, eco, fun = "sum", na.rm = TRUE)
  names(z) <- c("ecosystem_code", names(stack))
  z
}

# Turn the sums into the appendix columns
to_table <- function(s) {
  t <- data.frame(
    area_ha            = s$area,
    stock_MgC          = s$stock,
    density_MgC_ha     = s$stock / s$area,
    stock_unc_MgC      = s$stock_unc,
    p25_present        = s$pa_present / s$area,          # area-weighted mean
    p1_present         = s$pa1_present / s$area,         # annual equivalent
    loss_present_MgC   = s$loss_present,
    loss_present_MgC_ha = s$loss_present / s$area,
    share_at_risk_present = s$loss_present / s$stock,
    loss_unc_present_MgC = s$lossunc_present
  )
  for (ssp in ssps) {
    gcm_cols <- paste0("loss_", ssp, "_", gcms_cmip6)
    t[[paste0("p25_", ssp)]]           <- s[[paste0("pa_", ssp)]] / s$area
    t[[paste0("loss_", ssp, "_MgC")]]  <- s[[paste0("loss_", ssp)]]
    t[[paste0("loss_", ssp, "_min")]]  <- apply(s[, gcm_cols], 1, min)
    t[[paste0("loss_", ssp, "_max")]]  <- apply(s[, gcm_cols], 1, max)
    t[[paste0("change_", ssp, "_pct")]] <- 100 * (s[[paste0("loss_", ssp)]] / s$loss_present - 1)
  }
  t
}

# ---- Run, per predictor set and burn rule ------------------------------------------------
# ---- Zone rasters for the large polygons (computed once, cached) ------------------------
# Regions and the inside/outside-protected-area split cover millions of 300 m cells.
# Polygon extraction with exact cell fractions is very slow for them, so they are
# summarised as raster zones instead (cell-centre assignment; at 300 m the edge effect
# on regional totals is negligible). Smaller polygons keep exact fractions.
zones_f <- file.path(path_proc, "zones_300m_v2.tif")   # v2: inside/outside excludes biosphere reserves
if (!file.exists(zones_f)) {
  message("Rasterising regions and protected areas (once) ...")
  regions$rid <- seq_len(nrow(regions))
  reg_r <- rasterize(regions, area, field = "rid")
  pa_r  <- rasterize(to_vect(st_sf(geometry = pa_all)), area, field = 1, background = 0)
  zones <- mask(c(reg_r, pa_r), area)
  names(zones) <- c("region_id", "in_pa")
  writeRaster(zones, zones_f, overwrite = TRUE, datatype = "INT2S", gdal = "COMPRESS=DEFLATE")
}
zones <- rast(zones_f)

# One 0/1 layer per designation (designations overlap, so they can't share one zone layer)
types_f <- file.path(path_proc, "pa_types_300m.tif")
if (!file.exists(types_f)) {
  message("Rasterising protected-area designations (once) ...")
  tv <- to_vect(pa_types)
  tm <- rast(lapply(seq_len(nrow(tv)), function(i)
    rasterize(tv[i], area, field = 1, background = 0)))
  tm <- mask(tm, area)
  names(tm) <- paste0("type_", seq_len(nrow(tv)))
  writeRaster(tm, types_f, overwrite = TRUE, datatype = "INT1U", gdal = "COMPRESS=DEFLATE")
}
type_masks <- rast(types_f)

levels_out <- c("comunas", "pa_units", "pa_types", "ecosystems", "regions")
for (set in sets_to_run) for (rule in rules) {
  proj_dir <- file.path(path_proc, "projections", set)
  out_f <- function(level) file.path(tab_dir, paste0("appendix_", level, "_", rule, "_", set, ".csv"))
  todo  <- function(level) force || !file.exists(out_f(level))
  if (!any(vapply(levels_out, todo, logical(1)))) {
    message("\n==== '", set, "', rule '", rule, "': tables already exist, skipping (set force <- TRUE to redo)")
    next
  }
  t_start <- Sys.time()
  message("\n==== Predictor set '", set, "', rule '", rule, "' ====")

  p_now <- p_on_grid(file.path(proj_dir, paste0("prob_", rule, "_present.tif")))
  layers <- list(
    area            = area,
    stock           = stock,
    stock_unc       = stock_unc,
    pa_present      = p_now * area,
    pa1_present     = (1 - (1 - p_now)^(1 / n_years)) * area,
    loss_present    = p_now * stock,
    lossunc_present = p_now * stock_unc
  )
  for (ssp in ssps) {
    p_mean <- p_on_grid(file.path(proj_dir, paste0("prob_", rule, "_", ssp, "_mean.tif")))
    layers[[paste0("pa_", ssp)]]   <- p_mean * area
    layers[[paste0("loss_", ssp)]] <- p_mean * stock
    for (gcm in gcms_cmip6) {
      p_g <- p_on_grid(file.path(proj_dir, paste0("prob_", rule, "_", ssp, "_", gcm, ".tif")))
      layers[[paste0("loss_", ssp, "_", gcm)]] <- p_g * stock
    }
  }
  stk <- rast(layers)
  names(stk) <- names(layers)

  # Write the stack once, so the extractions below read stored values instead of
  # recomputing every resample and product for each polygon
  stk_f <- file.path(tempdir(), paste0("carbon_stack_", set, "_", rule, ".tif"))
  message("  computing the ", nlyr(stk), "-layer stack ...")
  stk <- writeRaster(stk, stk_f, overwrite = TRUE, gdal = c("COMPRESS=DEFLATE", "BIGTIFF=IF_SAFER"))
  message("  stack ready (", format(round(difftime(Sys.time(), t_start, units = "mins"), 1)), ")")

  write_tab <- function(id, sums, level) {
    t <- cbind(id, to_table(sums))
    num <- vapply(t, is.numeric, logical(1))
    t[num] <- lapply(t[num], function(x) signif(x, 4))
    f <- file.path(tab_dir, paste0("appendix_", level, "_", rule, "_", set, ".csv"))
    readr::write_csv(t, f)
    message("  ", level, ": ", nrow(t), " rows -> ", basename(f), "  (",
            format(round(difftime(Sys.time(), t_start, units = "mins"), 1)), ")")
    invisible(t)
  }

  # Comunas
  if (todo("comunas")) {
    write_tab(as.data.frame(comunas)[, c("cod_comuna", "Comuna", "Provincia", "Region")],
              poly_sums(stk, comunas), "comunas")
  } else message("  comunas: already done")

  # Protected-area units and types
  if (todo("pa_units")) {
    pu <- to_vect(pa_units)
    write_tab(as.data.frame(pu)[, c("cod_rnap", "nombre_ap", "designacio", "snaspe", "region")],
              poly_sums(stk, pu), "pa_units")
  } else message("  pa_units: already done")
  if (todo("pa_types")) {
    # Union of each designation's units, as a raster mask (cell-centre assignment)
    pt_sums <- do.call(rbind, lapply(seq_len(nlyr(type_masks)), function(i) {
      z <- zonal(stk, type_masks[[i]], fun = "sum", na.rm = TRUE)
      names(z) <- c("zone", names(stk))
      v <- z[z$zone == 1, names(stk), drop = FALSE]
      if (nrow(v) == 0) v[1, ] <- 0                 # designation with no cells inside the grid
      v
    }))
    write_tab(st_drop_geometry(pa_types)[, c("designacio", "snaspe", "n_units")],
              pt_sums, "pa_types")
  } else message("  pa_types: already done")

  # Ecosystems (labels: TODO, join from the dataset's legend once inspected)
  if (todo("ecosystems")) {
    z <- eco_sums(stk)
    write_tab(data.frame(ecosystem_code = z$ecosystem_code), z[, -1], "ecosystems")
  } else message("  ecosystems: already done")

  # Regions, plus study area / inside / outside protected areas
  if (todo("regions")) {
    # Regions: zone sums over the region-id raster
    zr <- zonal(stk, zones[["region_id"]], fun = "sum", na.rm = TRUE)
    names(zr) <- c("zone", names(stk))                  # keep layer names exactly (hyphens in GCM names)
    zr <- zr[match(seq_len(nrow(regions)), zr$zone), ]
    reg_rows <- data.frame(name = as.data.frame(regions)$region, zr[, names(stk)],
                           check.names = FALSE)
    # Inside / outside any protected area, and the whole study area
    zp  <- zonal(stk, zones[["in_pa"]], fun = "sum", na.rm = TRUE)
    names(zp) <- c("zone", names(stk))
    tot <- global(stk, "sum", na.rm = TRUE)[, 1]
    m   <- rbind(tot, as.numeric(zp[zp$zone == 1, names(stk)]), as.numeric(zp[zp$zone == 0, names(stk)]))
    colnames(m) <- names(stk)
    sum_rows <- data.frame(
      name = c("Study area", "Inside protected areas (excl. biosphere reserves)", "Outside protected areas"),
      m, check.names = FALSE)
    reg <- rbind(reg_rows, sum_rows)
    write_tab(data.frame(name = reg$name), reg[, -1], "regions")
  } else message("  regions: already done")

  unlink(stk_f)                                   # free the temporary stack (~1 GB)
}

# ---- Comparison of predictor sets (appendix) -----------------------------------------
# One row per set x rule: model performance (02_brt.R) and study-area totals.
read_tab <- function(...) {
  f <- file.path(tab_dir, paste0(..., ".csv"))
  if (file.exists(f)) readr::read_csv(f, show_col_types = FALSE) else NULL
}
cmp <- do.call(rbind, lapply(sets_to_run, function(set) do.call(rbind, lapply(rules, function(rule) {
  cv  <- read_tab("cv_metrics_", rule, "_", set)
  ri  <- read_tab("relative_influence_", rule, "_", set)
  reg <- read_tab("appendix_regions_", rule, "_", set)
  sa_row <- reg[reg$name == "Study area", ]
  data.frame(
    set = set, rule = rule, n_predictors = length(predictor_sets[[set]]),
    auc_mean = mean(cv$auc), auc_sd = sd(cv$auc),
    tss_mean = mean(cv$tss), tss_sd = sd(cv$tss),
    top_predictors = paste(head(ri$variable, 3), collapse = ", "),
    gHM_influence_pct = ri$relative_influence[ri$variable == "gHM"],
    stock_MgC = sa_row$stock_MgC,
    p25_present = sa_row$p25_present,
    loss_present_MgC = sa_row$loss_present_MgC,
    share_at_risk_present = sa_row$share_at_risk_present,
    loss_ssp126_MgC = sa_row$loss_ssp126_MgC, change_ssp126_pct = sa_row$change_ssp126_pct,
    loss_ssp370_MgC = sa_row$loss_ssp370_MgC, change_ssp370_pct = sa_row$change_ssp370_pct,
    loss_ssp585_MgC = sa_row$loss_ssp585_MgC, change_ssp585_pct = sa_row$change_ssp585_pct
  )
}))))
num <- vapply(cmp, is.numeric, logical(1))
cmp[num] <- lapply(cmp[num], function(x) signif(x, 4))
readr::write_csv(cmp, file.path(tab_dir, "appendix_predictor_set_comparison.csv"))
message("\nComparison of predictor sets (study area):")
print(cmp, row.names = FALSE)

message("\nNotes for the appendix:",
        "\n - p25 = probability of burning at least once in ", n_years, " years; p1 = annual equivalent",
        "\n - expected loss is an upper bound: it assumes fire removes the irrecoverable carbon it reaches",
        "\n - future columns: climate-only scenario, land use (gHM) held at 2020",
        "\n - uncertainty columns: confirm what the uncertainty layer represents before quoting them",
        "\n - southern estimates (40-44 S) carry larger error (see calibration tables)")
        