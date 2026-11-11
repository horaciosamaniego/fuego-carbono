# 05b_fig_collinearity.R — predictor correlations and the four predictor sets
#
# (a) Spearman correlation among the 20 candidate predictors, ordered by
#     complete-linkage clustering on 1 - |r|; boxes mark the 8 clusters at |r| = 0.8.
# (b) Which predictors enter each of the four sets (rows aligned with a).
#
# Input:  data/processed/collinearity_sample.csv (default; run 05c first) or train_table.csv (argument 'training')
# Output: outputs/figures/figS3_predictor_selection.{pdf,png}
#         outputs/tables/predictor_clusters.csv
# Run:    Rscript R/05b_fig_collinearity.R

source("R/00_config.R")
suppressPackageStartupMessages({ library(ggplot2); library(patchwork); library(dplyr) })

fig_dir <- file.path(path_out, "figures"); dir.create(fig_dir, FALSE, TRUE)
tab_dir <- file.path(path_out, "tables");  dir.create(tab_dir, FALSE, TRUE)

vars <- c(paste0("bio", 1:19), "gHM")
# Sample: the 50,000 random study-area cells from 05c by default (as in Methods 2.4);
#         Rscript R/05b_fig_collinearity.R training  -> the 20,000 training cells
use_random <- !("training" %in% commandArgs(trailingOnly = TRUE))
smp_f <- file.path(path_proc, if (use_random) "collinearity_sample.csv" else "train_table.csv")
train <- readr::read_csv(smp_f, show_col_types = FALSE)
stopifnot(all(vars %in% names(train)))

# Short labels (CHELSA bioclim definitions)
lab <- c(bio1 = "Annual mean temp.", bio2 = "Mean diurnal range", bio3 = "Isothermality",
         bio4 = "Temp. seasonality", bio5 = "Max temp. warmest month",
         bio6 = "Min temp. coldest month", bio7 = "Annual temp. range",
         bio8 = "Mean temp. wettest qtr", bio9 = "Mean temp. driest qtr",
         bio10 = "Mean temp. warmest qtr", bio11 = "Mean temp. coldest qtr",
         bio12 = "Annual precip.", bio13 = "Precip. wettest month",
         bio14 = "Precip. driest month", bio15 = "Precip. seasonality",
         bio16 = "Precip. wettest qtr", bio17 = "Precip. driest qtr",
         bio18 = "Precip. warmest qtr", bio19 = "Precip. coldest qtr",
         gHM = "Human modification")
ylab <- paste0(names(lab), "  ", lab); names(ylab) <- names(lab)

# Correlation and clustering
r  <- cor(as.matrix(train[, vars]), method = "spearman", use = "pairwise.complete.obs")
hc <- hclust(as.dist(1 - abs(r)), method = "complete")
cl <- cutree(hc, h = 1 - 0.8)
ord <- hc$labels[hc$order]
# renumber clusters in plotting order
cl <- setNames(match(cl, unique(cl[ord])), names(cl))
readr::write_csv(tibble(variable = ord, label = lab[ord], cluster = cl[ord]),
                 file.path(tab_dir, "predictor_clusters.csv"))
message(length(unique(cl)), " clusters at |r| = 0.8")

# (a) heatmap, lower triangle
df <- expand.grid(x = ord, y = ord, stringsAsFactors = FALSE) |>
  mutate(r = r[cbind(x, y)], xi = match(x, ord), yi = match(y, ord)) |>
  filter(xi <= yi)

# cluster boxes along the diagonal
runs <- rle(cl[ord]); ends <- cumsum(runs$lengths); starts <- ends - runs$lengths + 1
boxes <- tibble(xmin = starts - 0.5, xmax = ends + 0.5)

pa <- ggplot(df, aes(xi, yi, fill = r)) +
  geom_tile(colour = "white", linewidth = 0.3) +
  geom_text(data = filter(df, xi != yi, abs(r) >= 0.7),
            aes(label = sub("^(-?)0", "\\1", sprintf("%.2f", r))), size = 2.1) +
  geom_rect(data = boxes, aes(xmin = xmin, xmax = xmax, ymin = xmin, ymax = xmax),
            inherit.aes = FALSE, fill = NA, colour = "grey15", linewidth = 0.6) +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       limits = c(-1, 1), name = "Spearman r") +
  scale_x_continuous(breaks = seq_along(ord), labels = ord, expand = c(0, 0)) +
  scale_y_continuous(breaks = seq_along(ord), labels = ylab[ord], expand = c(0, 0)) +
  coord_fixed() +
  labs(x = NULL, y = NULL, title = "a  Correlation among candidate predictors",
       subtitle = "Boxes: clusters at |r| = 0.8 (complete linkage on 1 − |r|); values shown for |r| ≥ 0.7") +
  theme_minimal(base_size = 9) +
  theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust = 1),
        panel.grid = element_blank(), legend.position = "bottom",
        plot.title = element_text(face = "bold"))

# (b) set membership
sets <- list(                                   # the three sets reported in the paper
  full    = vars,
  reduced = c("bio1", "bio2", "bio3", "bio4", "bio6", "bio12", "bio15", "gHM"),   # reduced_alt in code
  final   = c("bio5", "bio4", "bio6", "bio14", "gHM"))

mem <- expand.grid(variable = ord, set = names(sets), stringsAsFactors = FALSE) |>
  mutate(yi = match(variable, ord),
         set = factor(set, levels = names(sets)),
         used = mapply(function(v, s) v %in% sets[[s]], variable, as.character(set)))

pb <- ggplot(mem, aes(set, yi)) +
  geom_tile(fill = "grey96", colour = "white") +
  geom_point(data = filter(mem, used), colour = "#6e2810", size = 2.6) +
  geom_hline(yintercept = ends[-length(ends)] + 0.5, colour = "grey60", linewidth = 0.3) +
  scale_y_continuous(breaks = NULL, expand = c(0, 0), limits = c(0.5, length(ord) + 0.5)) +
  scale_x_discrete(labels = function(s) paste0(s, "\n(", lengths(sets[s]), ")")) +
  coord_fixed() +
  labs(x = NULL, y = NULL, title = "b  Predictor sets") +
  theme_minimal(base_size = 9) +
  theme(panel.grid = element_blank(), plot.title = element_text(face = "bold"))

p <- pa + pb + plot_layout(widths = c(length(ord), length(sets)))
ggsave(file.path(fig_dir, paste0("figS3_predictor_selection", if (use_random) "" else "_training", ".pdf")), p, width = 10, height = 7, device = cairo_pdf)
ggsave(file.path(fig_dir, paste0("figS3_predictor_selection", if (use_random) "" else "_training", ".png")), p, width = 10, height = 7, dpi = 300, bg = "white")
message("Wrote figS3_predictor_selection.{pdf,png}")
