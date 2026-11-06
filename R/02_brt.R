# 02_brt.R
# Fit boosted regression trees (BRT) for each burn rule:
#   majority (> 0.5 of the 1 km cell burned) = main model
#   any      (> 0)                           = sensitivity model
#
# For each rule:
#   1. Tune: try each combination in 'grid' with dismo::gbm.step, using the
#      spatial folds from 01_prep.R. Keep the one with the lowest CV deviance
#      among those reaching at least 1000 trees. gbm.step picks the number of trees.
#   2. Evaluate: refit on 9 folds, predict the held-out fold, for each of the
#      10 spatial folds. Report AUC and TSS per fold (mean +- SD in the paper).
#      TSS uses the threshold that maximises TSS on the training folds, so it
#      is not tuned on the held-out data.
#   3. Save the final model (all data), relative influence, and tables.
#
# The predictor set is chosen in 00_config.R ('active_set'); every output
# carries the set's name, so models with different sets don't overwrite each other.
#
# Inputs:  data/processed/train_table.csv  (from 01_prep.R)
# Outputs: outputs/brt_<rule>_<set>.rds                    final models (used by 03_project.R)
#          outputs/tables/brt_tuning_<rule>_<set>.csv      CV deviance per grid combination
#          outputs/tables/cv_metrics_<rule>_<set>.csv      AUC and TSS per fold
#          outputs/tables/relative_influence_<rule>_<set>.csv
#          outputs/tables/sample_share.csv           share of burned cells in the
#                                                    training table, per rule (for
#                                                    the prior correction in 03)
#
# Runtime: several gbm.step fits per rule on 20,000 rows. Expect minutes to
# an hour depending on the machine; best run on natri.
#
# Run from the repository root:  source("R/02_brt.R")

source("R/00_config.R")
library(gbm)
library(dismo)

# Tuning grid. Small learning rates need more trees; aim for > 1000 trees.
grid <- expand.grid(tree.complexity = c(3, 5),
                    learning.rate   = c(0.01, 0.005, 0.0025))   # 0.0025: small sets need it to reach 1000 trees

rules      <- names(burn_rules)
predictors <- predictor_sets[[active_set]]          # defined in 00_config.R
message("Predictor set '", active_set, "': ", paste(predictors, collapse = ", "))
tab_dir    <- file.path(path_out, "tables")
dir.create(tab_dir, recursive = TRUE, showWarnings = FALSE)

train <- readr::read_csv(file.path(path_proc, "train_table.csv"), show_col_types = FALSE)
train <- as.data.frame(train)
need  <- c(predictors, paste0("burned_", rules), "fold")
stopifnot("train_table.csv is missing columns" = all(need %in% names(train)))
n_folds <- length(unique(train$fold))

# ---- Helpers --------------------------------------------------------------------
auc <- function(obs, p) {                   # rank-based AUC (Mann-Whitney)
  r  <- rank(p); n1 <- sum(obs == 1); n0 <- sum(obs == 0)
  (sum(r[obs == 1]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}
tss_at <- function(obs, p, t) {
  sens <- mean(p[obs == 1] >= t); spec <- mean(p[obs == 0] < t)
  sens + spec - 1
}
best_threshold <- function(obs, p) {
  ts <- unique(quantile(p, seq(0.01, 0.99, 0.01)))
  ts[which.max(sapply(ts, function(t) tss_at(obs, p, t)))]
}

# ---- Share of burned cells in the training table, per rule ------------------
sample_share <- sapply(rules, function(rule) mean(train[[paste0("burned_", rule)]]))
readr::write_csv(data.frame(rule = rules, sample_share = sample_share),
                 file.path(tab_dir, "sample_share.csv"))
message("Share of burned cells in the training table:")
print(round(sample_share, 3))

# ---- Fit, per rule ----------------------------------------------------------------
for (rule in rules) {
  resp <- paste0("burned_", rule)
  message("\n==== Rule '", rule, "' ====")
  
  # 1. Tune
  fits <- vector("list", nrow(grid))
  for (g in seq_len(nrow(grid))) {
    tc <- grid$tree.complexity[g]; lr <- grid$learning.rate[g]
    message(sprintf("Tuning: tree.complexity = %d, learning.rate = %.3f", tc, lr))
    set.seed(brt_settings$seed)
    fits[[g]] <- gbm.step(
      data = train, gbm.x = predictors, gbm.y = resp,
      family = brt_settings$family,
      tree.complexity = tc, learning.rate = lr,
      bag.fraction = brt_settings$bag.fraction,
      fold.vector = train$fold, n.folds = n_folds,
      max.trees = 20000, plot.main = FALSE, silent = TRUE
    )
  }
  tuning <- cbind(grid,
                  n_trees  = sapply(fits, function(m) if (is.null(m)) NA else m$gbm.call$best.trees),
                  cv_deviance = sapply(fits, function(m) if (is.null(m)) NA else m$cv.statistics$deviance.mean))
  print(tuning)
  readr::write_csv(tuning, file.path(tab_dir, paste0("brt_tuning_", rule, "_", active_set, ".csv")))
  
  if (all(is.na(tuning$cv_deviance))) stop("All tuning fits failed for rule ", rule, call. = FALSE)
  # Lowest CV deviance among settings with at least 1000 trees (Elith et al. 2008);
  # fall back to the overall lowest only if no setting reaches 1000 trees
  ok <- which(!is.na(tuning$cv_deviance) & tuning$n_trees >= 1000)
  if (length(ok) > 0) {
    best <- ok[which.min(tuning$cv_deviance[ok])]
  } else {
    best <- which.min(tuning$cv_deviance)
    warning("No setting for '", rule, "' reaches 1000 trees; ",
            "add a smaller learning rate to the grid.")
  }
  model <- fits[[best]]
  message(sprintf("Selected: tree.complexity = %d, learning.rate = %.3f, %d trees",
                  tuning$tree.complexity[best], tuning$learning.rate[best], tuning$n_trees[best]))
  
  # 2. Evaluate on the spatial folds
  fml <- as.formula(paste(resp, "~", paste(predictors, collapse = " + ")))
  cv <- do.call(rbind, lapply(sort(unique(train$fold)), function(k) {
    tr <- train[train$fold != k, ]; te <- train[train$fold == k, ]
    set.seed(brt_settings$seed)
    m <- gbm(fml, data = tr, distribution = "bernoulli",
             n.trees = tuning$n_trees[best],
             interaction.depth = tuning$tree.complexity[best],
             shrinkage = tuning$learning.rate[best],
             bag.fraction = brt_settings$bag.fraction, verbose = FALSE)
    p_tr <- predict(m, tr, n.trees = tuning$n_trees[best], type = "response")
    p_te <- predict(m, te, n.trees = tuning$n_trees[best], type = "response")
    t    <- best_threshold(tr[[resp]], p_tr)
    data.frame(fold = k, n = nrow(te), n_burned = sum(te[[resp]]),
               auc = auc(te[[resp]], p_te), tss = tss_at(te[[resp]], p_te, t),
               threshold = t)
  }))
  print(cv, digits = 3)
  message(sprintf("AUC %.3f +- %.3f | TSS %.3f +- %.3f (mean +- SD across folds)",
                  mean(cv$auc), sd(cv$auc), mean(cv$tss), sd(cv$tss)))
  readr::write_csv(cv, file.path(tab_dir, paste0("cv_metrics_", rule, "_", active_set, ".csv")))
  
  # 3. Save the final model and relative influence
  ri <- summary(model, plotit = FALSE)
  names(ri) <- c("variable", "relative_influence")
  readr::write_csv(ri, file.path(tab_dir, paste0("relative_influence_", rule, "_", active_set, ".csv")))
  message("Top predictors:"); print(head(ri, 6), row.names = FALSE)
  
  saveRDS(model, file.path(path_out, paste0("brt_", rule, "_", active_set, ".rds")))
}
