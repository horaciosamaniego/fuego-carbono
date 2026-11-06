# Wildfire occurrence and irrecoverable carbon loss in Chilean protected areas

**Status:** Analysis being rebuilt. Scripts are skeletons until data are downloaded and the TODOs are filled in.

## Research question

How do current and projected fire probabilities in central and southern Chile (32–44°S) translate into expected loss of irrecoverable carbon, and which SNASPE protected areas are most exposed?

## Methods in brief

1. Binomial boosted regression trees (BRT) trained on MODIS MCD64A1 burned/unburned pixels, 2001–present.
2. Predictors: 19 CHELSA bioclimatic variables and the Global Human Modification index (gHM), held fixed under future scenarios.
3. Spatially structured cross-validation using k-means blocks.
4. Projection onto five CMIP6 GCMs under SSP3-7.0 and SSP5-8.5 (2041–2070). CMIP5 is not used.
5. Expected irrecoverable-carbon loss per pixel: L = P(fire) × C_irr, using the layer of Noon et al. (2022). Uncertainty propagated in parallel.
6. Aggregation to SNASPE units as totals (Mg C) and per hectare (Mg C/ha).

## Data sources and versions

Record every download here. Fill in the version, access date, and SHA-256 checksum when you download each file.

| Dataset                     | Source                       | Version | Access date | SHA-256 | Local path              |
| --------------------------- | ---------------------------- | ------- | ----------- | ------- | ----------------------- |
| Burned area                 | MODIS MCD64A1 (NASA LP DAAC) | TODO    | 2026/10/26  | TODO    | data/raw/mcd64a1/       |
| Bioclimatic (present)       | CHELSA                       | TODO    | 2026/10/27  | TODO    | data/raw/chelsa/        |
| Bioclimatic (future, CMIP6) | CHELSA                       | TODO    | 2026/10/27  | TODO    | data/raw/chelsa_future/ |
| Global Human Modification   | Theobald et al. (2025)       | v3      | 2026/10/27  | TODO    | data/raw/ghm/           |
| Irrecoverable carbon        | Noon et al. (2022)           | TODO    | TODO        | TODO    | data/raw/noon2022/      |
| SNASPE boundaries           | CONAF / SNASPE               | TODO    | TODO        | TODO    | data/raw/snaspe/        |

Raw data are not committed to the repository. Keep the download notes above current so anyone can reproduce the inputs.

## Reproducing the analysis

```r
# one-time setup
source("R/00_setup.R")

# run in order
source("R/01_prep.R")
source("R/02_brt.R")
source("R/03_project.R")
source("R/04_carbon.R")
source("R/05_figures.R")
```

Package versions are pinned with `renv` (`renv.lock`). Restore with `renv::restore()`.

## Repository layout

```
R/           numbered scripts (00 config and setup, 01–05 analysis and figures)
data/raw/    downloaded inputs (not committed)
data/processed/  intermediate outputs (not committed)
outputs/     figures and tables used in the manuscript
manuscript/  LaTeX source
```

## Authorship and attribution

The original analysis pipeline was developed by a student (GitHub: Vakkhus) in an earlier repository (PN-Incendios). Parts of that work are reused or re-derived here. The author contributions statement in the manuscript will describe each contribution. TODO: confirm reuse permission and citation wording before submission.

## Contact

Horacio Samaniego (corresponding author), Universidad Austral de Chile. TODO: confirm contact details for the manuscript.
