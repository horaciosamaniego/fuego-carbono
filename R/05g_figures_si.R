# 05g_figures_si.R — supplementary figures S3, S4, S5, S6 (paper numbering)
#   S3  Predictors of the reduced set (present day)                       [selector 3]
#   S4  Spatial cross-validation folds and per-fold AUC by fold latitude  [selector 5]
#   S5  Present-day probability of burning for the three predictor sets   [selector 6]
#   S6  Projected change in fire probability for each GCM (reduced set)   [selector 7]
# Other SI figures: S1 from check_burned_area.R; S2 from 05b_fig_collinearity.R;
#                   S7 (any rule) = Rscript R/05_figures.R any 2 3 4 5
# Main-text Figure 1 (workflow) comes from R/fig_workflow.py.
#
# Run:  Rscript R/05g_figures_si.R            (all four)
#       Rscript R/05g_figures_si.R 5 6        (some)
#       Rscript R/05g_figures_si.R any 6 7    (any rule)

figs <- integer(0)                      # load the shared setup of 05_figures.R without building figures
source("R/05_figures.R")
si <- suppressWarnings(as.integer(setdiff(args_all, c("any", "majority"))))
si <- si[!is.na(si)]; if (!length(si)) si <- c(3, 5, 6, 7)
message("Building SI figures: S", paste(si, collapse = ", S"), " (", rule, " rule)")

# ---- S3. Predictors of the reduced set --------------------------------------------------------
if (3 %in% si) {
  pres <- clip(rast(need(file.path(path_proc, "predictors_present.tif"))))
  vlab <- c(bio1 = "Annual mean temperature (°C)", bio2 = "Mean diurnal range (°C)",
           bio3 = "Isothermality", bio4 = "Temperature seasonality",
           bio6 = "Min. temp. coldest month (°C)", bio12 = "Annual precipitation (mm)",
           bio15 = "Precipitation seasonality (CV)", gHM = "Human modification (0–1)")
  ramp <- c(bio1 = "fire", bio2 = "fire", bio3 = "fire", bio4 = "fire", bio6 = "fire",
            bio12 = "carbon", bio15 = "carbon", gHM = "loss")
  cols <- list(fire = ramp_fire, carbon = ramp_carbon, loss = ramp_loss)
  pl <- lapply(names(vlab), function(k)
    map_panel(pres[[k]], seq_scale(cols[[ramp[[k]]]]), vlab[[k]], NULL, outlines = FALSE))
  save_fig(wrap_plots(pl, nrow = 2) + plot_annotation(tag_levels = "a"), "figS3_predictors_reduced", 7.5, 8.5)
}

# ---- S5. Spatial folds and per-fold AUC -------------------------------------------------------
if (5 %in% si) {
  tr <- readr::read_csv(need(file.path(path_proc, "train_table.csv")), show_col_types = FALSE)
  xcol <- intersect(c("x", "lon", "longitude"), names(tr))[1]
  tr$lon <- tr[[xcol]]; tr$fold <- factor(tr$fold)
  fl <- aggregate(y ~ fold, tr, mean)
  fold_cols <- setNames(hcl.colors(nlevels(tr$fold), "Dark 3"), levels(tr$fold))
  s5a <- ggplot() +
    geom_sf(data = st_transform(sa, 4326), fill = "grey96", colour = "grey60", linewidth = 0.2) +
    geom_point(data = tr, aes(lon, y, colour = fold), size = 0.15, alpha = 0.6) +
    geom_label(data = merge(fl, aggregate(lon ~ fold, tr, mean)), aes(lon, y, label = fold),
               size = 2, label.size = 0.1, label.padding = unit(0.08, "lines")) +
    scale_colour_manual(values = fold_cols, guide = "none") +
    coord_sf(expand = FALSE) + labs(title = "Spatial folds (k-means)", x = NULL, y = NULL) + theme_map
  cv <- do.call(rbind, lapply(sets, function(s) {
    x <- readr::read_csv(need(file.path(tab_dir, paste0("cv_metrics_", rule, "_", s, ".csv"))), show_col_types = FALSE)
    x$set <- s; x }))
  cv$lat <- fl$y[match(as.character(cv$fold), as.character(fl$fold))]
  cv$set <- factor(cv$set, levels = sets)
  s5b <- ggplot(cv, aes(auc, lat, colour = set, shape = set)) +
    geom_vline(xintercept = 0.5, linetype = "dashed", colour = "grey60") +
    geom_point(size = 2) +
    scale_colour_manual(values = set_cols, labels = set_label, name = "Predictor set") +
    scale_shape_manual(values = set_shapes, labels = set_label, name = "Predictor set") +
    scale_y_continuous(labels = function(y) paste0(abs(y), "°S")) +
    labs(title = "AUC of each held-out fold", x = "AUC", y = "Mean fold latitude") +
    theme(legend.position = "bottom")
  save_fig((s5a | s5b) + plot_layout(widths = c(1, 1.2)) + plot_annotation(tag_levels = "a"),
           "figS4_cv_folds", 7, 6.5)
}

# ---- S6. Present-day probability for the three sets ------------------------------------------
if (6 %in% si) {
  ps  <- lapply(sets, p_rast)
  lim <- signif(max(sapply(ps, function(x) quantile(values(x, na.rm = TRUE), 0.99))), 2)
  pl  <- lapply(seq_along(sets), function(i)
    map_panel(ps[[i]], seq_scale(ramp_fire, c(0, lim)), lab(sets[i]), "P (burn at least once in 25 yr)"))
  save_fig(wrap_plots(pl, nrow = 1) + plot_layout(guides = "collect") + plot_annotation(tag_levels = "a") &
             theme(legend.position = "bottom"), "figS5_present_probability_sets", 7, 6)
}

# ---- S7. Change for each GCM (map set) --------------------------------------------------------
if (7 %in% si) {
  p0 <- p_rast(map_set)
  ch <- list()
  for (s in ssps) for (g in gcms_cmip6)
    ch[[paste(s, g)]] <- 100 * (p_rast(map_set, paste0(s, "_", g)) - p0)
  lim <- do.call(sym_lim, unname(ch))
  pl  <- lapply(names(ch), function(k) {
    s <- sub(" .*", "", k); g <- sub("^[^ ]+ ", "", k)
    map_panel(ch[[k]], div_scale(lim), paste0(g, "\n", ssp_lab[[s]]), "Change in P (percentage points)", FALSE)
  })
  save_fig(wrap_plots(pl, nrow = length(ssps)) + plot_layout(guides = "collect") + plot_annotation(tag_levels = "a") &
             scale_x_continuous(breaks = c(-74, -72, -70)) &
             theme(legend.position = "bottom", plot.title = element_text(size = 7)),
           "figS6_change_by_gcm", 8, 12)
}
