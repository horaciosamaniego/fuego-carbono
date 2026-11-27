# 05_figures.R
# Main-text figures 2-7 of the paper (Figure 1, the workflow, comes from R/fig_workflow.py).
# File and selector numbers below are the original 1-6: file figN_* is paper Figure N+1.
#   Fig 1  Observed fire: burned fraction map + burned share by latitude
#   Fig 2  Present-day exposure: fire probability, irrecoverable carbon, expected loss, calibration
#   Fig 3  Drivers: relative influence by climate dimension (4 sets) + partial dependence
#   Fig 4  Projected change in fire: maps (SSP3-7.0, SSP5-8.5), agreement among sets, heatmap by band
#   Fig 5  Projected change in carbon at risk: change in expected loss + carbon- vs area-weighted change
#   Fig 6  Ecosystems and protected areas: expected loss with ranges across sets
# Figures 5-6 need the outputs of 04_carbon.R and are skipped (with a message) until then;
# Figure 2 needs the cropped carbon layer (00_get_carbon.R) for panels b-c.
#
# Maps use the reduced_alt set (best Brier skill) and the majority rule.
# Writes PDF and PNG to outputs/figures/, plus the tables behind Fig 2a and 4e.
#
# Run from the repository root:  source("R/05_figures.R")   (all figures)
#   only some:  figs <- c(3, 4); source("R/05_figures.R")   or   Rscript R/05_figures.R 3 4
#   any rule (SI): Rscript R/05_figures.R any 2 3 4 5   or   fig_rule <- "any"; source(...)
#                  -> files get the suffix _any (e.g. fig2_present_exposure_any.png)
# Needs: terra, sf, ggplot2, tidyterra, patchwork, gbm, readr

source("R/00_config.R")
source("R/00_pa_helpers.R")
suppressPackageStartupMessages({
  library(terra); library(sf); library(ggplot2); library(tidyterra)
  library(patchwork); library(gbm)
})

fig_dir <- file.path(path_out, "figures")
tab_dir <- file.path(path_out, "tables")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)

# Predictor sets reported in the paper (the earlier "reduced" set, bio5/bio14, is no longer used).
# Code names stay as the files are named; set_label gives the names used in the paper.
sets      <- c("full", "reduced_alt", "final")
set_label <- c(full = "full", reduced_alt = "reduced", final = "final")
lab       <- function(s) unname(set_label[as.character(s)])
n_sets_w  <- c("one", "two", "three", "four", "five")[length(sets)]
map_set  <- "reduced_alt"
args_all <- commandArgs(trailingOnly = TRUE)
rule     <- if (exists("fig_rule")) fig_rule else if ("any" %in% args_all) "any" else "majority"
sfx      <- if (rule == "majority") "" else paste0("_", rule)
ssps     <- c("ssp126", "ssp370", "ssp585")
ssp_lab  <- c(ssp126 = "SSP1-2.6", ssp370 = "SSP3-7.0", ssp585 = "SSP5-8.5")
proj_dir <- function(s) file.path(path_proc, "projections", s)

# ---- Palettes (validated categorical order; one-hue sequential ramps; blue-red diverging) ----
set_cols   <- c(full = "#2a78d6", reduced = "#eb6834", reduced_alt = "#1baf7a", final = "#eda100")
set_shapes <- c(full = 16, reduced = 17, reduced_alt = 15, final = 18)   # secondary encoding
ramp_fire   <- c("#fdf0e8", "#f7c3a6", "#eb6834", "#b8461b", "#6e2810")
ramp_carbon <- c("#cde2fb", "#86b6ef", "#3987e5", "#1c5cab", "#0d366b")
ramp_loss   <- c("#ece9fa", "#b9b0ef", "#6250d6", "#45369e", "#261c5e")
ramp_div    <- c("#104281", "#5598e7", "#f0efec", "#e66767", "#8f1d1d")   # blue = decrease, red = increase

theme_fuego <- theme_minimal(base_size = 8) +
  theme(panel.grid       = element_line(colour = "grey92", linewidth = 0.2),
        plot.title       = element_text(face = "bold", size = 9),
        plot.tag         = element_text(face = "bold", size = 9),
        legend.position  = "bottom",
        legend.key.height = unit(0.25, "cm"),
        legend.title     = element_text(size = 7),
        axis.title       = element_text(size = 7))
theme_map <- theme_fuego + theme(axis.title = element_blank(),
                                 axis.text  = element_text(size = 6))
theme_set(theme_fuego)

save_fig <- function(p, name, w, h) {
  name <- paste0(name, sfx)
  ggsave(file.path(fig_dir, paste0(name, ".pdf")), p, width = w, height = h, device = cairo_pdf)
  ggsave(file.path(fig_dir, paste0(name, ".png")), p, width = w, height = h, dpi = 300, bg = "white")
  message("Saved ", name)
}
need <- function(f) { if (!file.exists(f)) stop("Missing ", f, call. = FALSE); f }

# ---- Which figures to build -----------------------------------------------------------------
# From the R console:  figs <- c(3, 4); source("R/05_figures.R")
# From a terminal:     Rscript R/05_figures.R 3 4
# With nothing set, all six figures are built.
if (!exists("figs") || is.null(figs)) {
  args <- setdiff(args_all, c("any", "majority"))
  figs <- if (length(args) > 0) as.integer(args) else 1:6
}
want <- function(n) n %in% figs
message("Building figures: ", paste(figs, collapse = ", "), " (", rule, " rule)")

# ---- Shared layers ---------------------------------------------------------------------------
sa      <- st_read(need(file.path(path_raw, "boundaries", "study_area.gpkg")), quiet = TRUE)
regions <- st_read(need(file.path(path_raw, "boundaries", "regions_study.gpkg")), quiet = TRUE)
pa      <- st_read(need(file.path(path_raw, "snaspe", "protected_areas_study.gpkg")), quiet = TRUE)
snaspe  <- pa[pa$snaspe, ]
sa_v    <- vect(sa)
clip    <- function(r) mask(crop(r, sa_v), sa_v)

prev  <- readr::read_csv(need(file.path(path_proc, "prevalence.csv")), show_col_types = FALSE)
share <- readr::read_csv(need(file.path(tab_dir, "sample_share.csv")), show_col_types = FALSE)
prior_correct <- function(p, prevalence, sample_share) {
  r <- (prevalence / (1 - prevalence)) / (sample_share / (1 - sample_share))
  p * r / (p * r + (1 - p))
}

# Probability rasters
p_rast <- function(s, what = "present", r = rule) {
  clip(rast(need(file.path(proj_dir(s), paste0("prob_", r, "_", what, ".tif")))))
}

# Mean of a raster by 1-degree latitude band (bands named by range, e.g. "38-39°S")
band_means <- function(x) {
  b <- floor(init(x[[1]], "y"))
  z <- zonal(x, b, fun = "mean", na.rm = TRUE)
  n <- zonal(!is.na(x[[1]]), b, fun = "sum")
  names(z)[1] <- "lat_band"
  z$n_cells <- n[[2]]
  z$band <- sprintf("%d–%d°S", -(z$lat_band + 1), -z$lat_band)   # -39 -> "38-39°S"
  z[z$n_cells >= 1000, ]                    # drop the 96-cell sliver at 44-45°S
}

# A tall map panel
map_panel <- function(r, scale, title, fill_title, outlines = TRUE, discrete = FALSE) {
  p <- ggplot() + geom_spatraster(data = r) + scale +
    geom_sf(data = regions, fill = NA, colour = "grey35", linewidth = 0.12)
  if (outlines) p <- p + geom_sf(data = snaspe, fill = NA, colour = "black", linewidth = 0.15)
  guide <- if (discrete) guide_legend(title.position = "top", ncol = 1)
           else guide_colourbar(title.position = "top", barwidth = unit(2.4, "cm"))
  p + coord_sf(expand = FALSE) + labs(title = title, fill = fill_title) + theme_map +
    guides(fill = guide)
}
seq_scale <- function(cols, limits = NULL) {
  scale_fill_gradientn(colours = cols, limits = limits, oob = scales::squish, na.value = "transparent")
}
div_scale <- function(lim) {
  scale_fill_gradientn(colours = ramp_div, limits = c(-lim, lim), oob = scales::squish,
                       na.value = "transparent")
}
sym_lim <- function(...) {
  v <- unlist(lapply(list(...), function(x) abs(values(x, na.rm = TRUE))))
  signif(quantile(v, 0.98), 2)
}

# Used by Figures 3-6
if (any(c(2, 4, 5) %in% figs)) p_now <- p_rast(map_set)

# Irrecoverable carbon on the 1 km fire grid (Mg C/ha), used by Figures 2 and 5
carbon_f    <- list.files(file.path(path_raw, "noon2022"), pattern = "Irrecoverable.*Total.*_chile\\.tif$",
                          full.names = TRUE)
have_carbon <- length(carbon_f) == 1
if (have_carbon && any(c(2, 5) %in% figs)) {
  c1 <- clip(resample(rast(carbon_f), p_now, method = "average"))
  c1 <- mask(ifel(is.na(c1), 0, c1), p_now)
}
reg_f <- function(s) file.path(tab_dir, paste0("appendix_regions_", rule, "_", s, ".csv"))

# =============================================================================================
# Figure 1. Observed fire, 2001-2025
# =============================================================================================
if (want(1)) {
  bf  <- clip(rast(need(file.path(path_proc, "burn_fraction_1km.tif"))))
  obs <- clip(rast(need(file.path(path_proc, paste0("burn_response_", rule, ".tif")))))

  f1a <- map_panel(bf, seq_scale(ramp_fire, c(0, 1)), "Observed burned area",
                   "Fraction of 1 km cell burned\nat least once, 2001–2025")
  ob <- band_means(obs)
  names(ob)[2] <- "burned"
  f1b <- ggplot(ob, aes(x = 100 * burned, y = lat_band + 0.5)) +
    geom_col(orientation = "y", width = 0.8, fill = ramp_fire[3]) +
    geom_text(aes(label = sprintf("%.1f", 100 * burned)), hjust = -0.2, size = 2.2, colour = "grey20") +
    scale_y_continuous(limits = c(st_bbox(sa)$ymin, st_bbox(sa)$ymax), expand = c(0, 0),
                       labels = function(y) paste0(abs(y), "°S")) +
    scale_x_continuous(expand = expansion(mult = c(0, 0.25))) +
    labs(title = "By latitude", x = "Cells burned (%), majority rule", y = NULL)
  # Locator: small globe centred on South America with the study area in red.
  # Needs rnaturalearth + rnaturalearthdata (country outlines ship with the package; no download).
  # Falls back to a flat South America map if the globe projection fails, and is
  # skipped (with a message) if the packages are missing.
  make_locator <- function() {
    if (!requireNamespace("rnaturalearth", quietly = TRUE) ||
        !requireNamespace("rnaturalearthdata", quietly = TRUE)) {
      message("Figure 1 locator skipped: install.packages(c('rnaturalearth', 'rnaturalearthdata'))")
      return(NULL)
    }
    world <- st_make_valid(rnaturalearth::ne_countries(scale = "small", returnclass = "sf"))
    sa_ll <- st_transform(sa, 4326)
    hl    <- list(fill = ramp_fire[4], colour = ramp_fire[5])

    globe <- tryCatch({
      lon0 <- -65; lat0 <- -25
      ortho <- sprintf("+proj=ortho +lat_0=%d +lon_0=%d +x_0=0 +y_0=0 +a=6371000 +b=6371000 +units=m",
                       lat0, lon0)
      old <- sf_use_s2(TRUE); on.exit(sf_use_s2(old), add = TRUE)
      # Visible hemisphere (slightly less than 90 degrees from the centre), cut on the sphere
      cap <- st_buffer(st_sfc(st_point(c(lon0, lat0)), crs = 4326), 0.97 * pi / 2 * 6371000)
      vis <- suppressWarnings(suppressMessages(st_intersection(world, cap)))
      vis <- vis[!st_is_empty(vis), ]
      ocean <- st_buffer(st_sfc(st_point(c(0, 0)), crs = ortho), 6371000)
      ggplot() +
        geom_sf(data = ocean, fill = "#eef3f8", colour = "grey60", linewidth = 0.2) +
        geom_sf(data = st_transform(vis, ortho), fill = "grey85", colour = "grey60", linewidth = 0.08) +
        geom_sf(data = st_transform(sa_ll, ortho), fill = hl$fill, colour = hl$colour, linewidth = 0.2) +
        coord_sf(crs = ortho, expand = FALSE, datum = NA) +
        theme_void()
    }, error = function(e) {
      message("Globe locator failed (", conditionMessage(e), "); using a flat South America map.")
      NULL
    })
    if (!is.null(globe)) return(globe)

    ggplot() +
      geom_sf(data = world, fill = "grey85", colour = "grey60", linewidth = 0.08) +
      geom_sf(data = sa_ll, fill = hl$fill, colour = hl$colour, linewidth = 0.2) +
      coord_sf(xlim = c(-85, -30), ylim = c(-57, 13), expand = FALSE, datum = NA) +
      theme_void() +
      theme(panel.background = element_rect(fill = "#eef3f8", colour = "grey60", linewidth = 0.3))
  }

  locator <- make_locator()
  if (!is.null(locator)) {
    # Top-right of panel b, over the short bars of the northernmost bands
    f1b <- f1b + inset_element(locator, left = 0.50, bottom = 0.80, right = 1, top = 1,
                               align_to = "panel", ignore_tag = TRUE)
  }

  fig1 <- (f1a | f1b) + plot_layout(widths = c(1.3, 1)) + plot_annotation(tag_levels = "a")
  save_fig(fig1, "fig1_observed_fire", 4.5, 7)
}

# =============================================================================================
# Figure 2. Present-day exposure: fire probability, irrecoverable carbon, expected loss
# =============================================================================================
if (want(2)) {
  lim_p <- signif(quantile(values(p_now, na.rm = TRUE), 0.99), 2)
  f2a <- map_panel(p_now, seq_scale(ramp_fire, c(0, lim_p)), "Present-day fire probability",
                   "P (burn at least once in 25 yr)")

  # Panel shape of the maps (coord_sf, expand = FALSE): height / width of the raster extent,
  # stretched by 1 / cos(mid-latitude) for lon/lat data, as coord_sf draws it.
  # Panel d gets the same aspect ratio and y limits, so all four panels are the same size
  # and its latitudes line up with the maps.
  map_ext <- as.list(ext(p_now))
  map_asp <- (map_ext$ymax - map_ext$ymin) / (map_ext$xmax - map_ext$xmin)
  if (is.lonlat(p_now)) map_asp <- map_asp / cos(mean(c(map_ext$ymin, map_ext$ymax)) * pi / 180)

  cal <- do.call(rbind, lapply(sets, function(s) {
    x <- readr::read_csv(need(file.path(tab_dir, paste0("calibration_latitude_", rule, "_", s, ".csv"))),
                         show_col_types = FALSE)
    x$set <- s; x
  }))
  cal <- cal[cal$n_cells >= 1000, ]
  cal <- cal[order(cal$set, cal$lat_band), ]                 # geom_path joins points in data order
  cal$set <- factor(cal$set, levels = sets)
  obs_c <- unique(cal[, c("lat_band", "observed")])
  obs_c <- obs_c[order(obs_c$lat_band), ]

  # Observed and the predicted series in one legend: observed first, in black
  cal_long <- rbind(
    data.frame(series = "Observed", lat_band = obs_c$lat_band, share = obs_c$observed),
    data.frame(series = as.character(cal$set), lat_band = cal$lat_band, share = cal$predicted))
  series_lv  <- c("Observed", sets)
  cal_long$series <- factor(cal_long$series, levels = series_lv)
  cal_long   <- cal_long[order(cal_long$series, cal_long$lat_band), ]
  cal_cols   <- c(Observed = "black", set_cols)
  cal_shapes <- c(Observed = 1, set_shapes)              # open circle for observed
  cal_width  <- c(Observed = 0.8, setNames(rep(0.5, length(sets)), sets))

  f2d <- ggplot(cal_long, aes(x = share, y = lat_band + 0.5, colour = series, shape = series,
                              linewidth = series, group = series)) +
    geom_path() +
    geom_point(size = 1.6) +
    scale_colour_manual(values = cal_cols, name = NULL, labels = c(Observed = "Observed", set_label)) +
    scale_shape_manual(values = cal_shapes, name = NULL, labels = c(Observed = "Observed", set_label)) +
    scale_linewidth_manual(values = cal_width, name = NULL, labels = c(Observed = "Observed", set_label)) +
    scale_y_continuous(limits = c(map_ext$ymin, map_ext$ymax), expand = c(0, 0),
                       labels = function(y) paste0(abs(y), "°S")) +
    labs(title = "Calibration by latitude", x = "Share of cells burned, 2001–2025", y = NULL) +
    guides(colour = guide_legend(ncol = 2), shape = guide_legend(ncol = 2),
           linewidth = guide_legend(ncol = 2)) +
    theme(aspect.ratio = map_asp)          # same panel shape as the maps
  if (have_carbon) {
    loss_now <- p_now * c1                                    # expected loss density over ~25 yr
    f2b <- map_panel(c1, seq_scale(ramp_carbon, c(0, signif(quantile(values(c1, na.rm = TRUE), 0.99), 2))),
                     "Irrecoverable carbon", "Mg C ha\u207b\u00b9")
    f2c <- map_panel(loss_now, seq_scale(ramp_loss, c(0, signif(quantile(values(loss_now, na.rm = TRUE), 0.99), 2))),
                     "Expected loss", "Mg C ha\u207b\u00b9 (25 yr)")
    # Lock every map to exactly the raster extent, so the outlines (regions, SNASPE) cannot
    # widen a panel; with panel d's aspect.ratio = map_asp, all four panels are then identical.
    lock <- function(p) suppressMessages(
      p + coord_sf(xlim = c(map_ext$xmin, map_ext$xmax), ylim = c(map_ext$ymin, map_ext$ymax),
                   expand = FALSE))
    f2a <- lock(f2a); f2b <- lock(f2b); f2c <- lock(f2c)
    fig2 <- (f2a | f2b | f2c | f2d) + plot_layout(widths = c(1, 1, 1, 1)) +
      plot_annotation(tag_levels = "a")
    save_fig(fig2, "fig2_present_exposure", 7.5, 7)
  } else {
    message("Figure 2: carbon layer not found, so panels b-c are left out (run 00_get_carbon.R).")
    fig2 <- (f2a | f2d) + plot_layout(widths = c(1, 1)) + plot_annotation(tag_levels = "a")
    save_fig(fig2, "fig2_present_exposure", 5, 7)
  }
}

# =============================================================================================
# Figure 3. Drivers of fire occurrence
# =============================================================================================
if (want(3)) {
  dimension <- c(
    bio1 = "Warm-season heat", bio3 = "Warm-season heat", bio5 = "Warm-season heat",
    bio9 = "Warm-season heat", bio10 = "Warm-season heat",
    bio4 = "Temperature seasonality", bio7 = "Temperature seasonality",
    bio6 = "Winter temperature", bio8 = "Winter temperature", bio11 = "Winter temperature",
    bio2 = "Diurnal range",
    bio12 = "Total precipitation", bio13 = "Total precipitation",
    bio16 = "Total precipitation", bio19 = "Total precipitation",
    bio14 = "Dry-season moisture", bio15 = "Dry-season moisture",
    bio17 = "Dry-season moisture", bio18 = "Dry-season moisture",
    gHM = "Human modification")

  ri <- do.call(rbind, lapply(sets, function(s) {
    x <- readr::read_csv(need(file.path(tab_dir, paste0("relative_influence_", rule, "_", s, ".csv"))),
                         show_col_types = FALSE)
    x$set <- s; x
  }))
  ri$dimension <- dimension[ri$variable]
  by_dim <- aggregate(relative_influence ~ set + dimension, ri, sum)
  readr::write_csv(by_dim, file.path(tab_dir, paste0("influence_by_dimension_", rule, ".csv")))
  ord <- names(sort(tapply(by_dim$relative_influence, by_dim$dimension, mean)))
  by_dim$dimension <- factor(by_dim$dimension, levels = ord)
  by_dim$set <- factor(by_dim$set, levels = sets)

  f3a <- ggplot(by_dim, aes(x = relative_influence, y = dimension, fill = set)) +
    geom_col(position = position_dodge(width = 0.8), width = 0.75) +
    scale_fill_manual(values = set_cols, name = "Predictor set", labels = set_label) +
    labs(title = "Relative influence by climate dimension", x = "Relative influence (%)", y = NULL) +
    guides(fill = guide_legend(nrow = 1))

  # Partial dependence (map set), on the corrected-probability scale,
  # with present and SSP5-8.5 (GCM mean) distributions of each predictor
  var_label <- c(
    bio1 = "Annual mean temperature (°C)", bio2 = "Mean diurnal range (°C)",
    bio3 = "Isothermality", bio4 = "Temperature seasonality",
    bio5 = "Max. temp. warmest month (°C)", bio6 = "Min. temp. coldest month (°C)",
    bio12 = "Annual precipitation (mm)", bio14 = "Precip. driest month (mm)",
    bio15 = "Precipitation seasonality (CV)", gHM = "Human modification (0–1)")

  model <- readRDS(need(file.path(path_out, paste0("brt_", rule, "_", map_set, ".rds"))))
  n_tr  <- if (!is.null(model$gbm.call$best.trees)) model$gbm.call$best.trees else model$n.trees
  pv    <- prev$prevalence[prev$rule == rule]
  ss    <- share$sample_share[share$rule == rule]
  ri_m  <- ri[ri$set == map_set, ]
  top   <- head(ri_m$variable[order(-ri_m$relative_influence)], 6)

  present <- clip(rast(need(file.path(path_proc, "predictors_present.tif"))))
  man <- readr::read_csv(need(file.path(path_raw, "chelsa_manifest.csv")), show_col_types = FALSE)
  future_mean <- function(v, ssp = "ssp585") {
    if (v == "gHM") return(present[["gHM"]])                    # held fixed
    id <- sprintf("bio%02d", as.integer(sub("bio", "", v)))
    f  <- man$file[man$var == id & man$period == "2041-2070" & tolower(man$ssp) == ssp]
    resample(mean(rast(f)), present[[1]], method = "bilinear")
  }

  set.seed(2026)
  pd_panels <- lapply(top, function(v) {
    g <- plot.gbm(model, i.var = v, n.trees = n_tr, type = "response", return.grid = TRUE)
    names(g) <- c("x", "p")
    g$p <- prior_correct(g$p, pv, ss)
    x0 <- spatSample(present[[v]], 20000, na.rm = TRUE)[[1]]
    x1 <- spatSample(future_mean(v), 20000, na.rm = TRUE)[[1]]
    dens <- rbind(
      data.frame(period = "Present", with(density(x0, n = 256), data.frame(x = x, d = y))),
      data.frame(period = "SSP5-8.5 (2041–2070)", with(density(x1, n = 256), data.frame(x = x, d = y))))
    dens <- dens[dens$x >= min(g$x) & dens$x <= max(g$x), ]
    dens$d <- dens$d / max(dens$d) * 0.35 * max(g$p)          # shading only; no density axis
    ggplot() +
      geom_area(data = dens, aes(x = x, y = d, fill = period), alpha = 0.35, position = "identity") +
      geom_line(data = g, aes(x = x, y = p), linewidth = 0.6, colour = "grey10") +
      scale_fill_manual(values = c("Present" = "grey55", "SSP5-8.5 (2041–2070)" = "#e34948"),
                        name = NULL) +
      labs(x = var_label[[v]], y = "P (burn, 25 yr)", title = NULL) +
      theme(legend.position = "none")
  })
  f3b <- wrap_plots(pd_panels, ncol = 3) + plot_layout(guides = "collect") &
    theme(legend.position = "bottom")
  fig3 <- (f3a / f3b) + plot_layout(heights = c(1, 1.6)) + plot_annotation(tag_levels = "a")
  save_fig(fig3, "fig3_drivers", 7, 7)
}

# =============================================================================================
# Figure 4. Projected change, 2041-2070
# =============================================================================================
if (want(4)) {
  chg <- lapply(ssps, function(s) (p_rast(map_set, paste0(s, "_mean")) - p_now) * 100)   # percentage points
  names(chg) <- ssps
  lim_c <- do.call(sym_lim, unname(chg))
  f4_maps <- lapply(ssps, function(s)
    map_panel(chg[[s]], div_scale(lim_c), ssp_lab[[s]], "Change in P\n(percentage points)", FALSE))

  # Agreement among the sets: number of sets projecting an increase (0 = all decrease ... n = all increase)
  n_s <- length(sets)
  agree <- lapply(ssps, function(s) {
    inc <- lapply(sets, function(k) (p_rast(k, paste0(s, "_mean")) - p_rast(k)) > 0)
    as.factor(sum(rast(inc)))                         # discrete classes 0 ... n_s
  })
  names(agree) <- ssps
  agree_lv  <- as.character(0:n_s)
  agree_lab <- paste(agree_lv, "of", n_s)
  agree_lab[1] <- paste0(agree_lab[1], " (all decrease)"); agree_lab[n_s + 1] <- paste0(agree_lab[n_s + 1], " (all increase)")
  agree_col <- if (n_s == 3) ramp_div[c(1, 2, 4, 5)] else colorRampPalette(ramp_div)(n_s + 1)
  agree_scale <- scale_fill_manual(values = setNames(agree_col, agree_lv), limits = agree_lv,
                                   labels = agree_lab, drop = FALSE, na.translate = FALSE)
  f4_agree <- lapply(ssps, function(s)
    map_panel(agree[[s]], agree_scale, paste0("Agreement, ", ssp_lab[[s]]),
              "Predictor sets projecting\nan increase", FALSE, discrete = TRUE))

  # Heatmap: change by latitude band and predictor set
  hm <- do.call(rbind, lapply(sets, function(k) do.call(rbind, lapply(ssps, function(s) {
    z <- band_means(c(p_rast(k), p_rast(k, paste0(s, "_mean"))))
    data.frame(set = k, ssp = ssp_lab[[s]], lat_band = z$lat_band, band = z$band,
               pp = 100 * (z[[3]] - z[[2]]), pct = 100 * (z[[3]] / z[[2]] - 1))
  }))))
  readr::write_csv(hm, file.path(tab_dir, paste0("change_by_band_", rule, ".csv")))
  hm$set  <- factor(hm$set, levels = sets)
  hm$band <- factor(hm$band, levels = unique(hm$band[order(hm$lat_band)]))
  lim_h <- max(abs(hm$pp))
  f4e <- ggplot(hm, aes(x = set, y = band, fill = pp)) +
    geom_tile(colour = "white", linewidth = 0.6) +
    geom_text(aes(label = sprintf("%+.0f%%", pct)), size = 2) +
    facet_wrap(~ ssp) +
    scale_fill_gradientn(colours = ramp_div, limits = c(-lim_h, lim_h), name = "Change in P (pp)") +
    scale_x_discrete(labels = set_label) +
    labs(title = "Change by latitude band (cells: % change)", x = "Predictor set", y = NULL) +
    theme(panel.grid = element_blank())
  fig4 <- (wrap_plots(c(f4_maps, f4_agree), nrow = 2) / f4e) +
    plot_layout(heights = c(4, 1.3)) + plot_annotation(tag_levels = "a")
  save_fig(fig4, "fig4_projected_change", 7.5, 12)
}

# =============================================================================================
# Figure 5. Projected change in irrecoverable carbon at risk (needs 04_carbon.R)
# =============================================================================================
if (want(5)) {
  if (have_carbon && all(file.exists(sapply(sets, reg_f)))) {
    dloss <- lapply(ssps, function(s) (p_rast(map_set, paste0(s, "_mean")) - p_now) * c1)
    names(dloss) <- ssps
    lim_l <- do.call(sym_lim, unname(dloss))

    f5cd <- lapply(ssps, function(s)
      map_panel(dloss[[s]], div_scale(lim_l), paste0("Change in loss, ", ssp_lab[[s]]),
                "Mg C ha⁻¹ (25 yr)", FALSE))

    # Study-area change: expected carbon loss vs mean fire probability
    sc <- do.call(rbind, lapply(sets, function(k) {
      r <- readr::read_csv(reg_f(k), show_col_types = FALSE)
      r <- r[r$name == "Study area", ]
      do.call(rbind, lapply(ssps, function(s) data.frame(
        set = k, ssp = ssp_lab[[s]],
        dP = 100 * (r[[paste0("p25_", s)]] / r$p25_present - 1),
        dL = 100 * (r[[paste0("loss_", s, "_MgC")]] / r$loss_present_MgC - 1))))
    }))
    sc$set <- factor(sc$set, levels = sets)
    sc$ssp <- factor(sc$ssp, levels = unname(ssp_lab))
    rng <- range(c(sc$dP, sc$dL, 0))
    f5e <- ggplot(sc, aes(x = dP, y = dL)) +
      geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "grey50") +
      geom_hline(yintercept = 0, colour = "grey80") + geom_vline(xintercept = 0, colour = "grey80") +
      geom_path(aes(colour = set, group = set), linewidth = 0.4, alpha = 0.6) +
      geom_point(aes(colour = set, shape = ssp), size = 2.4) +
      scale_colour_manual(values = set_cols, name = "Predictor set", labels = set_label) +
      scale_shape_manual(values = setNames(c(16, 17, 15, 18)[seq_along(ssp_lab)], unname(ssp_lab)), name = "Scenario") +
      coord_equal(xlim = rng, ylim = rng) +
      labs(title = "Carbon-weighted vs area-weighted change",
           x = "Change in mean fire probability (%)", y = "Change in expected carbon loss (%)")

    fig5 <- ((wrap_plots(f5cd, nrow = 1) + plot_layout(guides = "collect") & theme(legend.position = "bottom")) / f5e) +
      plot_layout(heights = c(1.6, 1)) +
      plot_annotation(tag_levels = "a")
    save_fig(fig5, "fig5_carbon_change", 7.5, 10)
  } else {
    message("Figure 5 skipped: run 04_carbon.R first (needs the carbon layer and appendix_regions_* tables).")
  }
}

# =============================================================================================
# Figure 6. Ecosystems and protected areas (needs 04_carbon.R)
# =============================================================================================
if (want(6)) {
  app <- function(level, s) file.path(tab_dir, paste0("appendix_", level, "_", rule, "_", s, ".csv"))
  if (all(file.exists(c(sapply(sets, function(s) app("ecosystems", s)),
                        sapply(sets, function(s) app("pa_units", s)))))) {

    read_all <- function(level) do.call(rbind, lapply(sets, function(s) {
      x <- readr::read_csv(app(level, s), show_col_types = FALSE); x$set <- s; x }))
    # Value for the map set, with the range across all sets
    with_range <- function(x, id, value) {
      agg <- aggregate(x[[value]], list(id = x[[id]]), function(v) c(lo = min(v), hi = max(v)))
      agg <- data.frame(id = agg$id, lo = agg$x[, "lo"], hi = agg$x[, "hi"])
      m <- x[x$set == map_set, c(id, value)]; names(m) <- c("id", "value")
      merge(m, agg, by = "id")
    }

    # (a) Ecosystems (labels: TODO, codes until the legend is joined)
    eco <- with_range(read_all("ecosystems"), "ecosystem_code", "loss_present_MgC")
    eco <- head(eco[order(-eco$value), ], 12)
    eco$id <- factor(eco_name(eco$id), levels = rev(eco_name(eco$id)))
    f6a <- ggplot(eco, aes(y = id)) +
      geom_col(aes(x = value / 1e6), fill = ramp_loss[3], width = 0.7) +
      geom_errorbar(aes(xmin = lo / 1e6, xmax = hi / 1e6), orientation = "y", width = 0.3, linewidth = 0.3) +
      labs(title = "Ecosystems", x = "Expected loss, present (Tg C, 25 yr)", y = NULL)

    # (b) Ten most exposed protected-area units, total and per ha
    pu_all <- read_all("pa_units")
    pu_all <- do.call(rbind, lapply(split(pu_all, pu_all$set), rank_units))   # D10
    pu_tot <- with_range(pu_all, "nombre_ap", "loss_present_MgC")
    pu_ha  <- with_range(pu_all, "nombre_ap", "loss_present_MgC_ha")
    top10  <- head(pu_tot[order(-pu_tot$value), ], 10)
    top10$id <- factor(top10$id, levels = rev(top10$id))
    f6b <- ggplot(top10, aes(y = id)) +
      geom_col(aes(x = value / 1e6), fill = ramp_loss[3], width = 0.7) +
      geom_errorbar(aes(xmin = lo / 1e6, xmax = hi / 1e6), orientation = "y", width = 0.3, linewidth = 0.3) +
      labs(title = "Protected areas: total (excl. biosphere reserves)", x = "Expected loss (Tg C, 25 yr)", y = NULL)
    top10h <- head(pu_ha[order(-pu_ha$value), ], 10)
    top10h$id <- factor(top10h$id, levels = rev(top10h$id))
    f6c <- ggplot(top10h, aes(y = id)) +
      geom_col(aes(x = value), fill = ramp_loss[4], width = 0.7) +
      geom_errorbar(aes(xmin = lo, xmax = hi), orientation = "y", width = 0.3, linewidth = 0.3) +
      labs(title = "Protected areas: per hectare (excl. biosphere reserves)", x = "Expected loss (Mg C ha⁻¹, 25 yr)", y = NULL)

    # (d) Inside vs outside protected areas: loss per ha, present and both SSPs
    io <- do.call(rbind, lapply(sets, function(s) {
      r <- readr::read_csv(reg_f(s), show_col_types = FALSE)
      r <- r[grepl("^(Inside|Outside)", r$name), ]
      do.call(rbind, lapply(c("present", ssps), function(p) data.frame(
        set = s, where = sub(" .*", "", r$name),
        period = if (p == "present") "Present" else ssp_lab[[p]],
        loss_ha = r[[paste0("loss_", p, "_MgC")]] / r$area_ha)))
    }))
    io_m <- io[io$set == map_set, ]
    io_r <- aggregate(loss_ha ~ where + period, io, function(v) c(lo = min(v), hi = max(v)))
    io_m <- merge(io_m, data.frame(io_r[, 1:2], lo = io_r$loss_ha[, "lo"], hi = io_r$loss_ha[, "hi"]))
    io_m$period <- factor(io_m$period, levels = c("Present", ssp_lab))
    f6d <- ggplot(io_m, aes(x = where, y = loss_ha, fill = period)) +
      geom_col(position = position_dodge(width = 0.8), width = 0.75) +
      geom_errorbar(aes(ymin = lo, ymax = hi), position = position_dodge(width = 0.8), width = 0.25,
                    linewidth = 0.3) +
      scale_fill_manual(values = colorRampPalette(ramp_loss[c(2, 5)])(length(ssps) + 1), name = NULL) +
      labs(title = "Inside vs outside protected areas\n(excl. biosphere reserves)", x = NULL,
           y = "Expected loss (Mg C ha⁻¹, 25 yr)")

    fig6 <- ((f6a | f6d) / (f6b | f6c)) + plot_annotation(tag_levels = "a",
      caption = paste0("Bars: ", lab(map_set), " set; whiskers: range across the ", n_sets_w, " predictor sets."))
    save_fig(fig6, "fig6_ecosystems_protected_areas", 7.5, 7)
  } else {
    message("Figure 6 skipped: run 04_carbon.R first (needs appendix_ecosystems_* and appendix_pa_units_*).")
  }
}

rm(figs)   # so the next source() builds all figures unless figs is set again
