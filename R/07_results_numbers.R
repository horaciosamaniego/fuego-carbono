# 07_results_numbers.R
# Print (and save) the numbers that fill the [X] placeholders in Results 3.4-3.6,
# plus the empirical cross-check: irrecoverable carbon in cells observed to burn.
#
# Inputs: appendix_* tables from 04_carbon.R; burn responses and the carbon layer.
# Output: outputs/tables/results_numbers.txt (same text as printed)
#
# Run from the repository root:  source("R/07_results_numbers.R")

source("R/00_config.R")
source("R/00_pa_helpers.R")
suppressPackageStartupMessages({ library(terra); library(sf) })

# Predictor sets reported in the paper (the earlier "reduced" set, bio5/bio14, is no longer used).
# Code names stay as the files are named; set_label gives the names used in the paper.
sets      <- c("full", "reduced_alt", "final")
set_label <- c(full = "full", reduced_alt = "reduced", final = "final")
lab       <- function(s) unname(set_label[as.character(s)])
n_sets_w  <- c("one", "two", "three", "four", "five")[length(sets)]
map_set <- "reduced_alt"
rule    <- "majority"
ssps    <- c(ssp126 = "SSP1-2.6", ssp370 = "SSP3-7.0", ssp585 = "SSP5-8.5")
tab_dir <- file.path(path_out, "tables")

out <- character(0)
say <- function(...) { line <- paste0(...); out <<- c(out, line); cat(line, "\n") }
tg  <- function(x) sprintf("%.2f Tg C", x / 1e6)
pct <- function(x) sprintf("%.1f%%", 100 * x)
rng <- function(v, f = identity, fmt = "%.2f") sprintf(paste0(fmt, "–", fmt), min(f(v)), max(f(v)))

read_set <- function(level, s, r = rule) {
  f <- file.path(tab_dir, paste0("appendix_", level, "_", r, "_", s, ".csv"))
  if (!file.exists(f)) stop("Missing ", f, ". Run 04_carbon.R first.", call. = FALSE)
  readr::read_csv(f, show_col_types = FALSE)
}
reg <- lapply(setNames(sets, sets), function(s) read_set("regions", s))
row <- function(s, name) reg[[s]][reg[[s]]$name == name, ]
SA  <- "Study area"; IN <- "Inside protected areas (excl. biosphere reserves)"; OUT <- "Outside protected areas"

# ---- 3.4 Present-day carbon at risk -----------------------------------------------------------
say("== 3.4 Present-day irrecoverable carbon at risk (", rule, " rule; main value: ", lab(map_set),
    ", range across the ", n_sets_w, " sets in brackets) ==")
m <- row(map_set, SA)
say("Stock, study area: ", tg(m$stock_MgC), "; mean density ", sprintf("%.1f", m$density_MgC_ha), " Mg C/ha")
say("Share of stock inside protected areas: ", pct(row(map_set, IN)$stock_MgC / m$stock_MgC))
loss_all <- sapply(sets, function(s) row(s, SA)$loss_present_MgC)
share_all <- sapply(sets, function(s) row(s, SA)$share_at_risk_present)
say("Expected loss over ~25 yr: ", tg(m$loss_present_MgC), " [", rng(loss_all / 1e6), " Tg C]; ",
    "share of stock at risk ", pct(m$share_at_risk_present), " [", rng(100 * share_all, fmt = "%.1f"), "%]")

r9 <- reg[[map_set]][!reg[[map_set]]$name %in% c(SA, IN, OUT), ]
r9$share_of_loss <- r9$loss_present_MgC / sum(r9$loss_present_MgC)
r9 <- r9[order(-r9$share_of_loss), ]
say("Share of expected loss by region:")
for (i in seq_len(nrow(r9))) say(sprintf("  %-45s %5.1f%%  (stock %s, P %.3f)", r9$name[i],
                                         100 * r9$share_of_loss[i], tg(r9$stock_MgC[i]), r9$p25_present[i]))
for (w in c(IN, OUT)) {
  x <- row(map_set, w)
  say(w, ": expected loss ", tg(x$loss_present_MgC), " (", pct(x$share_at_risk_present), " of its stock; ",
      sprintf("%.2f", x$loss_present_MgC_ha), " Mg C/ha)")
}

# Empirical cross-check: irrecoverable carbon in cells that burned in 2001-2025
carbon_f <- list.files(file.path(path_raw, "noon2022"), pattern = "Irrecoverable.*Total.*_chile\\.tif$",
                       full.names = TRUE)
if (length(carbon_f) == 1) {
  sa  <- vect(file.path(path_raw, "boundaries", "study_area.gpkg"))
  for (r in names(burn_rules)) {
    b  <- rast(file.path(path_proc, paste0("burn_response_", r, ".tif")))
    b  <- mask(crop(b, sa), sa)
    c1 <- resample(rast(carbon_f), b, method = "average")
    c1 <- ifel(is.na(c1), 0, c1)
    a  <- cellSize(b, unit = "ha")
    burned_c <- global(c1 * a * (b == 1), "sum", na.rm = TRUE)[1, 1]
    say("Cross-check (", r, " rule): irrecoverable carbon in cells observed to burn in ",
        min(fire_years), "-", max(fire_years), ": ", tg(burned_c),
        if (r == rule) paste0(" (modelled present-day expected loss: ", tg(m$loss_present_MgC), ")") else "")
  }
} else say("Cross-check skipped: carbon layer not found.")

# ---- 3.5 Projected change in carbon at risk ---------------------------------------------------
say("")
say("== 3.5 Projected change, 2041-2070 (study area) ==")
for (s in sets) {
  x <- row(s, SA)
  say(sprintf("  %-12s  P: %+.0f%% / %+.0f%% / %+.0f%%   expected loss: %+.0f%% / %+.0f%% / %+.0f%%   (SSP1-2.6 / SSP3-7.0 / SSP5-8.5)", lab(s),
              100 * (x$p25_ssp126 / x$p25_present - 1), 100 * (x$p25_ssp370 / x$p25_present - 1),
              100 * (x$p25_ssp585 / x$p25_present - 1),
              x$change_ssp126_pct, x$change_ssp370_pct, x$change_ssp585_pct))
}
south <- grepl("Los R|Los Lagos|Araucan", r9$name)
for (p in c("present", names(ssps))) {
  col <- if (p == "present") "loss_present_MgC" else paste0("loss_", p, "_MgC")
  r_all <- reg[[map_set]][!reg[[map_set]]$name %in% c(SA, IN, OUT), ]
  sh <- sum(r_all[[col]][grepl("Los R|Los Lagos|Araucan", r_all$name)]) / sum(r_all[[col]])
  say("Share of expected loss in La Araucanía, Los Ríos and Los Lagos, ",
      if (p == "present") "present" else ssps[[p]], ": ", pct(sh))
}
for (w in c(IN, OUT)) {
  x <- row(map_set, w)
  say(w, ": change in expected loss ", sprintf("%+.0f%% / %+.0f%% / %+.0f%%", x$change_ssp126_pct,
      x$change_ssp370_pct, x$change_ssp585_pct), " (SSP1-2.6 / SSP3-7.0 / SSP5-8.5)")
}

# ---- 3.6 Ecosystems and protected areas ---------------------------------------------------------
say("")
say("== 3.6 Ecosystems and protected areas (", lab(map_set), ", ", rule, ") ==")
eco <- read_set("ecosystems", map_set)
eco <- eco[order(-eco$loss_present_MgC), ]
eco$share <- eco$loss_present_MgC / sum(eco$loss_present_MgC)
say("Top ecosystems by expected loss (code: share of total loss; share of own stock at risk):")
for (i in seq_len(min(5, nrow(eco)))) say(sprintf("  %s (%s): %.1f%%; %.1f%%", eco_name(eco$ecosystem_code[i]), eco$ecosystem_code[i],
                                                  100 * eco$share[i], 100 * eco$share_at_risk_present[i]))
pt <- read_set("pa_types", map_set)
pt <- pt[order(-pt$loss_present_MgC), ]
br <- pt[is_biosphere(pt$designacio), ]
if (nrow(br)) say("Biosphere reserves (reported separately): stock ", tg(br$stock_MgC), ", expected loss ",
                  tg(br$loss_present_MgC), " (", pct(br$share_at_risk_present), " of stock)")
say("Expected loss by designation:")
for (i in seq_len(nrow(pt))) say(sprintf("  %-40s %s (%.2f Mg C/ha; SSP5-8.5 %+.0f%%)", pt$designacio[i],
                                         tg(pt$loss_present_MgC[i]), pt$loss_present_MgC_ha[i], pt$change_ssp585_pct[i]))

pu_all <- do.call(rbind, lapply(sets, function(s) cbind(set = s, read_set("pa_units", s))))
pu <- rank_units(pu_all[pu_all$set == map_set, ])      # no biosphere reserves; duplicates merged
top <- head(pu[order(-pu$loss_present_MgC), ], 10)
say("Table 5 (ten units with the largest expected loss, excluding biosphere reserves; range across sets in brackets):")
for (i in seq_len(nrow(top))) {
  v <- pu_all$loss_present_MgC[pu_all$cod_rnap == top$cod_rnap[i]]
  say(sprintf("  %2d. %s | %s | %s | %.0f ha | stock %s | loss %s [%s] | %.2f Mg C/ha | SSP5-8.5 %+.0f%%",
              i, top$nombre_ap[i], top$designacio[i], top$region[i], top$area_ha[i], tg(top$stock_MgC[i]),
              tg(top$loss_present_MgC[i]), rng(v / 1e6), top$loss_present_MgC_ha[i], top$change_ssp585_pct[i]))
}
toph <- head(pu[order(-pu$loss_present_MgC_ha), ], 10)
say("Ten units with the largest expected loss per hectare:")
for (i in seq_len(nrow(toph))) say(sprintf("  %2d. %s (%s): %.2f Mg C/ha", i, toph$nombre_ap[i],
                                           toph$designacio[i], toph$loss_present_MgC_ha[i]))

writeLines(out, file.path(tab_dir, "results_numbers.txt"))
message("\nSaved outputs/tables/results_numbers.txt")
