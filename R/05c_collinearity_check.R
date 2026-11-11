# 05c_collinearity_check.R — collinearity numbers for Methods 2.4
#
# Computes Spearman correlations among the 20 candidate predictors in two samples:
#   training : the 20,000 training cells (half burned), i.e. the data the models are fitted to.
#              This is the basis for the predictor screen reported in Methods 2.4.
#   random   : 50,000 random cells of the study area, to show how collinearity differs between
#              the fitting data and the landscape as a whole (relevant to projection).
# For each sample it clusters the candidates (complete linkage on 1 - |r|, cut at |r| = 0.8)
# and reports the most correlated pair within each predictor set.
#
# Inputs:  data/processed/train_table.csv, data/processed/predictors_present.tif
# Outputs: data/processed/collinearity_sample.csv   (the random sample)
#          outputs/tables/collinearity_spearman_<sample>.csv
#          outputs/tables/collinearity_summary.txt
# Run:     Rscript R/05c_collinearity_check.R

source("R/00_config.R")
suppressPackageStartupMessages(library(terra))

vars    <- c(paste0("bio", 1:19), "gHM")
tab_dir <- file.path(path_out, "tables"); dir.create(tab_dir, FALSE, TRUE)
out <- character(0); say <- function(...) { cat(..., "\n", sep = ""); out <<- c(out, paste0(...)) }

sets <- list(
  full    = vars,
  reduced = c("bio1", "bio2", "bio3", "bio4", "bio6", "bio12", "bio15", "gHM"),   # reduced_alt in code
  final   = c("bio5", "bio4", "bio6", "bio14", "gHM"),
  dropped = c("bio5", "bio2", "bio3", "bio4", "bio6", "bio12", "bio14", "gHM"))  # earlier 'reduced'

# ---- Samples ----------------------------------------------------------------------------------
train <- readr::read_csv(file.path(path_proc, "train_table.csv"), show_col_types = FALSE)
train <- train[complete.cases(train[, vars]), vars]

pred <- rast(file.path(path_proc, "predictors_present.tif"))
stopifnot("predictor layers missing" = all(vars %in% names(pred)))
# predictors_present.tif covers the whole download box (incl. Argentina): mask to the study area,
# exactly as 03_project.R does, before sampling
sa   <- vect(file.path(path_raw, "boundaries", "study_area.gpkg"))
pred <- mask(crop(pred[[vars]], sa), sa)
n_valid <- global(!is.na(pred[["bio1"]]), "sum", na.rm = TRUE)[[1]]
set.seed(2026)
rnd <- spatSample(pred[[vars]], 50000, method = "random", na.rm = TRUE, as.df = TRUE)
rnd <- rnd[complete.cases(rnd), ]
readr::write_csv(rnd, file.path(path_proc, "collinearity_sample.csv"))

say("Valid cells after masking to the study area: ", format(n_valid, big.mark = ","),
    "  (expected about 316,834)")

# ---- Analysis ---------------------------------------------------------------------------------
analyse <- function(d, label) {
  r <- cor(as.matrix(d[, vars]), method = "spearman")
  readr::write_csv(data.frame(variable = vars, round(r, 3), check.names = FALSE),
                   file.path(tab_dir, paste0("collinearity_spearman_", label, ".csv")))
  say(""); say("== ", label, " sample: ", format(nrow(d), big.mark = ","), " cells ==")
  hc <- hclust(as.dist(1 - abs(r)), method = "complete")
  cl <- cutree(hc, h = 1 - 0.8)
  say("Clusters at |r| = 0.8: ", length(unique(cl)))
  for (k in unique(cl[hc$order])) say("  ", paste(names(cl)[cl == k], collapse = ", "))
  say("Most correlated pair within each set (|Spearman r|):")
  for (s in names(sets)) {
    v <- sets[[s]]; m <- abs(r[v, v]); diag(m) <- 0
    i <- which(m == max(m), arr.ind = TRUE)[1, ]
    say(sprintf("  %-8s %.2f (%s–%s)", s, max(m), v[i[1]], v[i[2]]))
  }
  say("Pairs quoted in Methods 2.4:")
  for (p in list(c("bio12", "bio14"), c("bio5", "bio3"), c("bio12", "bio15"), c("bio1", "bio6")))
    say(sprintf("  %s–%s: r = %.2f", p[1], p[2], r[p[1], p[2]]))
  say(sprintf("  gHM with bio1, bio5, bio6: r = %.2f, %.2f, %.2f", r["gHM", "bio1"], r["gHM", "bio5"], r["gHM", "bio6"]))
}
analyse(train, "training")
analyse(rnd, "random")

writeLines(out, file.path(tab_dir, "collinearity_summary.txt"))
message("Saved outputs/tables/collinearity_summary.txt")
