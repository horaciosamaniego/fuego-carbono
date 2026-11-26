# 00_config.R
# Central configuration. Every other script sources this file.
# Edit paths and versions here only.

# ---- Study extent ---------------------------------------------------------
study_lat_range <- c(-44, -32)          # Valparaíso (~32°S) to Los Lagos (~44°S)
box <- terra::ext(-76, -67, -48, -27)   # lon -76 to -67, lat -48 to -27 (same box as MODIS and CHELSA)
# Study regions, matched ignoring accents, case and punctuation
study_patterns   <- c("Valparaíso", "Metropolitana", "O'Higgins", "Maule", "Ñuble", "Biobío",
                     "La Araucanía", "Los Ríos", "Los Lagos") 
norm <- function(x) {
  x <- chartr("áéíóúüñÁÉÍÓÚÜÑ", "aeiouunAEIOUUN", enc2utf8(x))
  gsub("[^a-z ]", "", tolower(x))
}

# Equal-area projection centred on the study area (areas, unions)
crs_area <- "+proj=laea +lat_0=-38 +lon_0=-72 +datum=WGS84 +units=m +no_defs"





# ---- Time windows ---------------------------------------------------------
fire_years      <- 2001:2025          
future_periods  <- list(
  SSP126 = list(model = "CMIP6", period = "2041-2070", ssp = "ssp126"),
  SSP370 = list(model = "CMIP6", period = "2041-2070", ssp = "ssp370"),
  SSP585 = list(model = "CMIP6", period = "2041-2070", ssp = "ssp585")
)

# ---- Data versions (fill in at download; log in README) -------------------
versions <- list(
  mcd64a1   = "061",   # e.g. "061"
  chelsa    = "2.1",   # e.g. "2.1"
  ghm       = "v3",   # e.g. Theobald 2025 release
  noon_cu   = "v2025"    # irrecoverable carbon layer release
)

# ---- Paths ----------------------------------------------------------------
path_raw  <- "data/raw"
path_proc <- "data/processed"
path_out  <- "outputs"


# ---- Predictor sets (choose with active_set) -------------------------------
predictor_sets <- list(
  full    = c(paste0("bio", 1:19), "gHM"),
  reduced = c("bio5", "bio2", "bio3", "bio4", "bio6", "bio12", "bio14", "gHM"),
  reduced_alt = c("bio1", "bio2", "bio3", "bio4", "bio6", "bio12", "bio15", "gHM"),
  final = c("bio5", "bio4", "bio6", "bio14", "gHM")
)

if (!exists("active_set")) active_set <- "final"

# ---- Model settings (draft values from earlier analysis; re-tune) ---------
brt_settings <- list(
  family          = "bernoulli",
  tree.complexity = 5,        # TODO: earlier draft reported 10; check
  learning.rate   = 0.01,     # TODO: re-tune with gbm.step
  bag.fraction    = 0.75,
  n.folds         = 10,
  n_spatial_folds = 10,
  seed            = 2026
)

# ---- Future GCMs (CMIP6 only, as agreed) ----------------------------------
gcms_cmip6 <- c("GFDL-ESM4", "IPSL-CM6A-LR", "MPI-ESM1-2-HR",
                "MRI-ESM2-0", "UKESM1-0-LL")

# ---- Burn rules for reproducibility ---------------------------------------------
# These are the rules used to determine whether a fire is considered "burned" in the
# analysis. They are based on the MCD64A1 burned area product and are applied
# to the raw data before any analysis. 
burn_rules <- c(majority = 0.5, any = 0)   # main case first

n_per_class <- 10000 