# Roadmap: rebuilding the fire and irrecoverable-carbon analysis

Status keys: `[x]` done · `[~]` in progress · `[ ]` to do · **D#** = decision needed (see list at the end)

Run order once everything works: `00_get_*` → `01_prep` → `02_brt` → `03_project` → `04_carbon` → `05_figures`

## Objective (guides every decision below)

Identify the areas most likely to burn and the irrecoverable carbon they put at risk; interpret how climate (and human modification) relate to fire; assess the impact on ecosystems and protected areas.

- **Core result:** present-day fire probability × irrecoverable carbon, by ecosystem, protected-area type and unit, and region
- **Interpretation:** a reduced, non-redundant predictor set, so partial dependence can be read; discuss the temperature–gHM overlap openly
- **Future:** a climate-only scenario (land use held fixed), with the space-for-time caveat; not the headline
- **Caveats:** weak calibration in the south, where carbon is densest; P is a ~25-year probability

---

## Phase 0 — Environment

- [x] Run R from the system install, outside conda
- [ ] Confirm the PROJ fix: `~/.Renviron` points PROJ/GDAL data to `/usr/share/...`, and no Miniconda warnings appear when writing rasters
- [ ] Install all packages: terra, sf, gbm, dismo, readr, ggplot2, tidyterra, curl, jsonlite, digest (+ blockCV if used, see D6)
- [ ] Move the study box to `00_config.R` (`box <- terra::ext(-76, -67, -48, -27)`) and remove the copies in the `00_get_*` scripts
- [ ] `renv::init()` once the package set is stable

## Phase 1 — Data acquisition (`00_get_*` scripts)

**Burned area — MODIS MCD64A1 v061**
- [x] Downloaded 1800 files: 6 tiles × 300 months, 2001–2025
- [x] `checksums.sha256` written
- [ ] Add the download step to the repository (script or documented command), so it can be reproduced. Currently it lives only in your shell history
- [ ] Record collection, tiles, period, and access date in the README table

**Climate — CHELSA V2.1**
- [x] Present day 1981–2010, bio1–bio19, cropped
- [ ] Run `00_get_chelsa.R` for the CMIP6 projections and confirm 19 files in each of the 5 GCMs × 2 SSPs (190 files)
- [ ] Copy the manifest details into the README

**Human modification — gHM v3 (Theobald et al. 2025)**
- [x] 2020 all-threats layer cropped (done interactively)
- [ ] Run `00_get_ghm.R` to create the manifest and make the step reproducible

**Irrecoverable carbon — Noon et al., 2024 update**
- [~] Zenodo downloads running
- [ ] Run `00_get_carbon.R`: verify checksums, crop all layers
- [ ] Inspect what the uncertainty archive contains (bounds? standard error?). This shapes Phase 5
- [ ] Read the 2025 update summary PDF and note what changed since the 2022 paper

**Protected areas — missing**
- [x] Source chosen: MMA open-data layer (BCN layer rejected as outdated)
- [~] `00_get_snaspe.R`: keeps all designations, flags SNASPE, subsets to the study regions (mainland)
- [ ] Choose `exclude_types` (marine areas; decide on biosphere reserves and Ramsar sites, **D10**)
- [ ] Check region labels for units spanning two regions

**Boundaries — BCN comunas**
- [x] `00_get_boundaries.R`: 279 mainland comunas in 9 regions, study area 213,412 km² (field and region names hard-coded)
- [ ] Use `study_area.gpkg` to mask all rasters in `01_prep.R` (removes Argentina and the sea)
- [ ] Optional: results by comuna and region, for the administrative implications in the Discussion

## Phase 2 — Preprocessing (`01_prep.R`)

**Re-check the burned-area layer**
- [ ] Verify the CRS of `burn_fraction_1km.tif` and both response rasters (EPSG:4326). Regenerate them if the PROJ problem affected them
- [ ] Visual check of the 500 m mosaic (`burned_500m`): all six MODIS tiles present, no straight jumps along tile edges, no tile entirely empty or entirely unburned; burns concentrated in central-south Chile. Also tabulate valid cells and burned share per tile. Script: `R/check_burned_area.R` (needs `burned_500m.tif` saved by `01_prep.R`)
- [ ] Decide whether to filter by the MCD64A1 QA layer (**D3**). Currently only Burn Date > 0 is used
- [ ] Sanity check: annual burned area within the study area vs CONAF fire statistics, to confirm the order of magnitude
- [ ] Check the distribution of `burn_frac` and the number of cells under each rule (majority > 0.5, any > 0)

**Predictors and masking**
- [ ] gHM resampled with `method = "average"` (300 m → 1 km)
- [ ] All layers on one grid: same extent, resolution, CRS
- [x] Mask to the study area (**D1**): 316,834 valid 1 km cells
- [ ] Report correlations among predictors (**D4**: keep all 19 vs prune)

**Training table**
- [ ] Move `n_per_class` to `00_config.R`
- [x] Build the table: 20,000 rows, 10,000 per class (majority rule)
- [x] Spatial folds: every fold has ≥ 159 burned cells; prevalence varies 9–79% across folds (**D6** decided)
- [ ] Record the true prevalence in the study area for each burn rule (needed for the prior correction in Phase 4)
- [ ] Fix the script header (it still mentions `fold_map.tif`) and remove the skeleton message

## Phase 3 — Model (`02_brt.R`)

- [x] Fit `burned_majority` (main) and `burned_any` (sensitivity)
- [x] Tune with `gbm.step` on the spatial folds: both rules select tree complexity 5 (majority: lr 0.01, 1250 trees; any: lr 0.005, 2800 trees)
- [x] Performance per fold: majority AUC 0.706 ± 0.088, TSS 0.197 ± 0.159; any AUC 0.717 ± 0.083, TSS 0.209 ± 0.173
- [x] Diagnose the weak folds: folds 1 and 2 are the southern ones (40.7°S and 42.8°S, ~9% burned); discrimination is poor within the south
- [x] Calibration by latitude band: good at 34–38°S (ratio 0.76–1.0); south 40–44°S off by up to ×2–3 (40°S overpredicted ×3.1); `any` model better calibrated in the south. Report southern park totals with this caveat
- [ ] Projected mean fire probability falls 44–58% by 2041–2070 (larger under SSP5-8.5)
  - [x] Data check (MPI-ESM1-2-HR, SSP5-8.5): units and variable matching correct (bio1 +1.5 °C, bio5 +2.4 °C, bio12 −8%, bio14 −20%, gHM unchanged); ≤ 2.6% of future cells above the training maximum for any variable
  - [x] Attribution (one variable at a time): driven by temperature, mainly bio1 (−0.031 of the −0.042 drop), then bio9, bio10, bio4, bio11; precipitation contributes ~0
  - [x] Partial dependence: bio9 (summer mean temperature) has a cliff at ~20 °C; the warm hump of cells shifts from ~18.5 to ~20.5 °C
  - [x] Diagnosis: cells above 20 °C (33–36°S) burn 1–4% vs 15–30% for cooler cells in the same bands → temperature is a proxy for the Central Valley floor (farmland, little wildland fuel). The ~46,000 cells crossing 20 °C are today's fire core (35–38°S). The projected decrease is an artefact; do not report it as a climate signal
  - [x] Comparison with the previous analysis (reconstructed from the student's repository; no code was ever committed): it also projected a decline (mean 0.204 → 0.077–0.114, −44 to −62%), concentrated at 34–38°S. Differences are methodological: caret importance scaled to top = 100 (gHM ≈ 15% as a share, not dominant); likely overfitted settings (11,000 trees, depth 10, lr 0.1); accuracy on a random holdout. Collinearity was never assessed. The early manuscript draft's claim of central-Chile increases is wrong and must not be reused
  - [x] Collinearity: 8 clusters at |Spearman r| > 0.8 (temperature mean/summer; diurnal range; isothermality; seasonality; winter temperature; total precipitation; dry-season precipitation; gHM). gHM correlates 0.72–0.75 with mean/summer/winter temperature: temperature and gHM share the "valley floor" signal, which explains gHM's low importance
  - [x] Refit with the reduced set (bio5, bio2, bio3, bio4, bio6, bio12, bio14, gHM): majority AUC 0.689 ± 0.091, TSS 0.235 ± 0.156; any AUC 0.709 ± 0.074, TSS 0.243 ± 0.160. Performance ≈ full model. Top predictors bio5, bio3, bio4; gHM 7.5% (majority). Fold 3 (~39°S) weaker (AUC 0.54)
  - [x] Pairwise check of the reduced set: bio5–bio3 0.84, bio12–bio14 0.88 (above 0.8); bio2 0.71–0.73 with bio5, bio3, bio4
  - [ ] Final set under the |r| > 0.7 rule (Dormann et al. 2013): bio5, bio4, bio6, bio14, gHM (max |r| 0.68). Refit (02) and project (03) with `active_set <- "final"`
  - [x] Projections, reduced set: majority 0.077 → 0.071 (−7%, SSP3-7.0) / 0.059 (−23%, SSP5-8.5); any 0.153 → 0.134 (−13%) / 0.112 (−27%). Full set: −44 to −58%. Present-day mean unchanged across sets (0.076–0.077) → present results robust; projections highly sensitive to the predictor set (collinearity was a large part of the artefact)
  - [x] Final set (bio5, bio4, bio6, bio14, gHM): AUC 0.685 / 0.690, TSS 0.220 / 0.253 (majority / any). Importance bio5 ~50%, bio4 ~22%, bio14 ~15%, gHM ~9%, bio6 2–6%. Projections: majority +6% / +3%, any −10% / −14% (SSP3-7.0 / SSP5-8.5). The projected decline shrinks towards zero as collinearity is removed
  - [ ] Final set: calibration worse at the extremes (33°S ×3.4; 40–44°S ×4–5.4); southern carbon losses may be overstated. Report all sets; add an empirical cross-check (irrecoverable carbon in cells that burned 2001–2025)
  - [x] Final set: learning rate 0.0025 added to the grid, but selection by lowest deviance still chose < 1000 trees (deviance differences ≤ 0.002)
  - [x] Selection rule fixed in 02 (lowest deviance among settings with ≥ 1000 trees). `final` refitted: majority 1300 trees (lr 0.0025), any 1200 (lr 0.005); AUC 0.684 / 0.692; projections majority +7% / +5%, any −5% / −8%
  - [ ] Recompute for the refitted `final`: Brier score, change by latitude band, and rerun 04_carbon.R
  - [ ] At the final full run, refit all four sets with the same grid and rule so Methods 2.6 holds for every set
  - [ ] Change maps by region/latitude for the final set: does a near-zero mean hide shifts between centre and south?
  - [x] `reduced_alt` models (bio1, bio15 instead of bio5, bio14): AUC 0.704 / 0.716, TSS 0.201 / 0.232. Without bio5, bio3 takes its role (36%); bio15 replaces bio14. Interpret importance by climate dimension, not individual variable
  - [x] `reduced_alt` projections: majority −50% / −62%, any −44% / −57% (SSP3-7.0 / SSP5-8.5); present 0.0769. Best calibration of the reduced sets
  - [x] Interpretation across four sets: the projected decline depends on WHICH temperature variable represents the heat cluster (bio1 → −50 to −62%; bio5 only → +6 to −27%), not on the number of variables. Present-day fit and maps are near-identical. Climate-only projections are structurally uncertain (range +6% to −62%)
  - [x] Change by latitude band (SSP5-8.5, majority), all four sets: decrease at 33–38°S in every set (−13 to −84%); mixed at 39°S; increase at 40–41°S and 44°S in every set (+9 to +281%), 42–43°S in 3 of 4. Robust result: southward shift; sets differ in magnitude. Southern baselines are low (1–5%): report absolute changes too
  - [ ] Key test in 04_carbon: does carbon-weighted risk (expected loss) rise while area-weighted risk falls, because risk shifts toward carbon-dense southern forests?
  - [x] Methods 2.4 revised: no single main set (**D13**)
  - [x] Brier skill score (majority / any): full 0.25 / 0.28, reduced_alt 0.24 / 0.28, reduced 0.22 / 0.27, final 0.14 / 0.21. reduced_alt chosen for main-text maps (ties for best; parsimony). Note: the most accurate sets include bio1 and project the large central decline; present-day accuracy does not validate projections
  - [ ] Report projections as a range across predictor sets (full, reduced, final), not a single number
  - [ ] Optional: alternative representatives (bio1, bio15) to test sensitivity to the choice
  - [ ] Fix (**D12**, on hold): add land cover (and possibly slope) as predictors, held fixed in the future, then refit and reproject
- [ ] Understand why gHM ranks low (~5%): partial dependence, correlation with climate predictors; the old "human-dominated" framing is not supported as it stands
- [ ] Optional: random-split CV for comparison, to show how much spatial CV lowers the scores
- [ ] Relative influence table and partial-dependence plots for the top predictors
- [ ] Refit with `burned_any`; compare performance and variable importance
- [ ] Save models (`.rds`) and metrics (`outputs/tables/`)

## Phase 4 — Projections (`03_project.R`)

- [ ] Present-day fire-probability map
- [ ] Future predictor stacks per GCM × SSP, with layer names `bio1`–`bio19`, gHM held at 2020
- [ ] Prior correction: convert predictions from the 50/50 training sample to true probabilities, p_true = p·r / (p·r + 1 − p), with r = prevalence / (1 − prevalence). Use p_true for carbon loss; label uncorrected maps as relative suitability
- [ ] Predict 10 maps (5 GCMs × 2 SSPs); ensemble mean and between-GCM spread per SSP
- [ ] Change maps (future − present)
- [ ] Extrapolation check: MESS or similar, to flag novel climates where the BRT extrapolates
- [ ] Repeat for the `any` model

## Phase 5 — Carbon loss (`04_carbon.R`)

- [ ] Align carbon layers to the 1 km grid (`average`, keeping Mg/ha)
- [ ] Expected loss per cell: L = P(fire) × C_irr (Mg/ha); totals use true cell area (`terra::cellSize`), since lat/lon cells shrink southward
- [ ] Settle the interpretation (**D7**): the time window P refers to, and whether a fire removes all irrecoverable carbon
- [ ] Propagate uncertainty using the layer structure found in Phase 1
- [ ] Present and both SSPs, ensemble mean and spread
- [ ] Aggregate by protected-area unit: total (Mg C) and per hectare (Mg C/ha), ranked; SNASPE units highlighted
- [ ] Aggregate by protected-area type (`designacio`): projected burned area, expected carbon loss, per-hectare values. Use the union of each type's units, and a union across types for any overall total, because designations overlap
- [ ] Inside vs outside protected areas, comparable in density (role of protected areas, objective iv)
- [ ] Aggregate by ecosystem, using the ecosystem layer from the same carbon dataset (`17_Ecosystem_v1a_300m.zip`, resampled with `mode`)
- [ ] Present-day results first (core); future scenario second
- [ ] Carbon results are main-text results (Results 3.4–3.6; Tables 4–5; Figures 5–6). Appendix holds only the complete lists. Build Tables 4–5 from the appendix CSVs
- [ ] Appendix tables (`04_carbon.R`): stock, density, mean P (25-year and annual), expected loss, loss/ha, share at risk, uncertainty, and SSP means with GCM ranges, by comuna, PA unit, PA type, ecosystem and region (+ study area, inside/outside PAs). Computed on the 300 m carbon grid with fractional cell weights
- [ ] Ecosystem labels: find the legend for the ecosystem codes and join it to the ecosystem table
- [ ] Uncertainty columns: confirm what the uncertainty layer represents before quoting them

## Phase 6 — Figures and tables (`05_figures.R`)

- [ ] Study area with observed burns
- [ ] Predictor maps (gHM, carbon) for the SI
- [ ] Spatial folds (SI)
- [ ] Variable importance + partial dependence
- [ ] Fire probability: present, SSP3-7.0, SSP5-8.5
- [ ] Expected carbon loss maps + uncertainty
- [ ] SNASPE rankings (total and per ha)
- [ ] Majority vs any comparison (SI)
- [ ] One theme and palette for all figures

## Phase 6b — Supplementary Information (`06_appendix.R`, `manuscript/appendix.md`)

- [~] Appendix text drafted: supplementary methods (S1.1–S1.9), supplementary results, carbon data dictionary, figure captions S1–S10
- [ ] Run `06_appendix.R` after `04_carbon.R`: short tables → `manuscript/appendix_tables.md`; full tables → `outputs/appendix/appendix_tables.xlsx`
- [ ] Code for supplementary figures S1, S3–S10 (S2 comes from `check_burned_area.R`)
- [ ] Fill provenance dates, licences and release dates (Table S1); ecosystem names (Table S8); extrapolation check (S1.9)

## Phase 7 — Manuscript

- [ ] Methods: MCD64A1 061 (2001–2025), CHELSA V2.1, CMIP6 only, gHM v3, carbon 2024 update, final sampling/CV/thresholds
- [ ] Results rebuilt from the new outputs only; remove every number from the old draft
- [ ] Verify every reference against its source (several in the draft were written from memory)
- [ ] Author block and correspondence details; author contributions, including the student's original pipeline
- [ ] Contact the student in writing; keep the record
- [ ] Data availability: sources, versions, licences (carbon data is CC BY-NC)
- [ ] Choose the target journal and adapt the format

## Phase 8 — Release

- [ ] Fresh clone, full run from raw data to figures without manual steps
- [ ] `renv::snapshot()`; README complete (data table, run order)
- [ ] Push to GitHub; archive a release on Zenodo for a code DOI

---

## Decisions needed

| # | Decision | Options | Suggestion |
|---|---|---|---|
| D1 | Study-area definition | Latitude band 32–44°S vs regions Valparaíso–Los Lagos; both masked to Chile | Decided ✔: regions Valparaíso–Los Lagos (incl. Metropolitana), mainland, masked to Chile |
| D2 | Protected-area source | Official national layer vs WDPA | Decided ✔: MMA open-data layer; WDPA optional cross-check |
| D3 | MCD64A1 QA filtering | Burn Date only vs also QA flags | Read the QA definitions in the user guide, then decide |
| D4 | Predictor set | All 19 bio variables vs pruned for collinearity | Final set (|r| < 0.7): bio5, bio4, bio6, bio14, gHM, chosen within correlated pairs by fire mechanism. Full and reduced sets reported as comparisons |
| D5 | Validation | Spatial CV only vs CV + held-out test set | Spatial CV only, mean ± SD across folds |
| D6 | Fold construction | k-means on coordinates vs blockCV spatial blocks | Decided ✔: k-means folds (all folds ≥ 159 burned cells); evaluate with AUC and TSS, not accuracy or kappa |
| D7 | Meaning of "expected loss" | Full loss of irrecoverable C if burned vs a combustion fraction; time window of P | State as an upper bound over the ~25-year window the model was trained on, unless a defensible loss fraction is available |
| D8 | Response threshold | Majority (> 0.5) main, any (> 0) sensitivity | Decided ✔ |
| D9 | Reference years | gHM 2020, carbon 2024 | Decided ✔ |
| D11 | Weak model performance in the south | A: one model, report openly + calibration check; B: separate southern model; C: add land-cover/fuel predictors | Decided ✔: A (one model, as in the original paper); report per-fold results by latitude; mention C as future work |
| D12 | Temperature acts as a proxy for land use (valley farmland) | A: add land cover (+ slope), held fixed; B: prune temperature variables; C: monotonic constraints; D: report with caveats | A |
| D13 | Main predictor set | final (|r| < 0.7, bio5; worst calibration) vs reduced_alt (bio1; best calibration) vs no single main set | Decided ✔: no single main set; report ranges across the four sets. Where a single set is needed, use the one with the lowest Brier score (present day, per rule) |
| D10 | Which designations to report | All types vs excluding international designations (biosphere reserves, Ramsar) and marine areas | Exclude marine areas; report biosphere reserves and Ramsar separately, since they're very large and overlap the parks |