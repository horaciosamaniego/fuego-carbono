# 00_pa_helpers.R
# Shared rules for protected areas (decision D10), sourced by 04, 05 and 07.
#
# Biosphere reserves include buffer and transition zones with farms, plantations and
# towns, so they are not counted as "inside protected areas" and are left out of the
# unit rankings. They are reported in their own row of the designations table.

biosphere_types <- c("Reserva de la Biófera", "Reserva de la Biosfera")   # spelling in the MMA layer, and the correct one

is_biosphere <- function(designation) designation %in% biosphere_types

# Units for ranking (Table 5, Figure 6b-c): drop biosphere reserves and merge units that
# are the same polygon under several designations (identical area and stock), keeping
# one row and listing all their designations.
rank_units <- function(pu, id_cols = c("set")) {
  pu <- pu[!is_biosphere(pu$designacio), ]
  key <- paste(round(pu$area_ha), signif(pu$stock_MgC, 6), sep = "_")
  keep <- !duplicated(key)
  desig <- tapply(pu$designacio, key, function(d) paste(sort(unique(d)), collapse = " / "))
  out <- pu[keep, ]
  out$designacio <- desig[key[keep]]
  out
}

# ---- Ecosystem names (decoded from the CI layer-building script; see ecosystem_legend.csv) ----
eco_legend_f <- file.path("data", "raw", "noon2022", "ecosystem_legend.csv")
eco_legend <- NULL
if (file.exists(eco_legend_f) && file.size(eco_legend_f) > 0) {
  eco_legend <- tryCatch(read.csv(eco_legend_f, stringsAsFactors = FALSE), error = function(e) NULL)
}
if (is.null(eco_legend) || !all(c("ecosystem_code", "ecosystem_name") %in% names(eco_legend))) {
  warning("Ecosystem legend missing or unreadable (", eco_legend_f, "): ecosystems shown as codes.",
          call. = FALSE)
  eco_legend <- NULL
}
eco_name <- function(code) {
  if (is.null(eco_legend)) return(as.character(code))
  n <- eco_legend$ecosystem_name[match(code, eco_legend$ecosystem_code)]
  ifelse(is.na(n), paste("Class", code), n)
}

