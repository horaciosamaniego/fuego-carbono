# Climate change shifts fire risk toward the irrecoverable carbon of Chile's temperate forests

**Status:** analysis complete; manuscript in preparation (first draft in `manuscript/paper_new.md`).
Code and outputs will be archived on Zenodo at submission [TODO: DOI].

## Research question

How much of the irrecoverable carbon of central and southern Chile (Valparaíso to Los Lagos, 32–44°S)
is exposed to fire, where is it, and how might this exposure change by 2041–2070? Expected losses are
reported by region, comuna, ecosystem class and protected area (unit and designation).

## Methods in brief

1. **Response.** MODIS MCD64A1 (Collection 6.1) burned area, 2001–2025, aggregated to the ~1 km CHELSA
   grid. A cell is "burned" if more than half of it burned at least once (majority rule, main analysis)
   or if any part burned (any rule, sensitivity).
2. **Predictors.** The 19 CHELSA V2.1 bioclimatic variables (1981–2010) and the Global Human
   Modification index (gHM v3, 2020). Collinearity is handled by fitting three predictor sets:
   - `full`: all 20 candidates;
   - `reduced`: one per correlated cluster, all pairs |r| < 0.8 (bio1, bio2, bio3, bio4, bio6, bio12, bio15, gHM);
   - `final`: five predictors, all pairs |r| < 0.7 (bio5, bio4, bio6, bio14, gHM).

   **Note:** the `reduced` set is called `reduced_alt` in the code and file names.
3. **Model.** Bernoulli boosted regression trees (`dismo::gbm.step`), tuned over tree complexity and
   learning rate, evaluated with 10 spatial (k-means) folds: AUC, TSS, Brier skill, calibration by latitude.
4. **Probabilities.** Prior correction for the case-control sample, giving P(burn at least once in 25 yr).
5. **Projections.** Five CMIP6 GCMs (GFDL-ESM4, IPSL-CM6A-LR, MPI-ESM1-2-HR, MRI-ESM2-0, UKESM1-0-LL)
   × SSP1-2.6, SSP3-7.0 and SSP5-8.5, 2041–2070; gHM held at 2020 (climate-only scenario). Each GCM is corrected
   before averaging. Extrapolation is checked with MESS.
6. **Carbon at risk.** Expected loss L = P × C × A on the ~300 m grid of the irrecoverable-carbon layer
   (Noon et al.), summed by region, comuna, ecosystem class and protected area. An upper bound: it
   assumes fire removes the irrecoverable carbon it reaches.

## Data sources

Raw data are not committed. Download scripts (`R/00_get_*.R`) crop each source to the box 76–67°W,
48–27°S and record URLs, access dates and checksums in manifest files.

| Dataset | Source | Version | Access date | Script | Local path |
|---|---|---|---|---|---|
| Burned area | MODIS MCD64A1, NASA LP DAAC; tiles h11v11, h11v12, h12v11, h12v12, h12v13, h13v13 | Collection 6.1 (061), 2001–2025 | 2026-10-26 | manual download (1,800 HDF files) | `data/raw/mcd64a1/` |
| Climate, present | CHELSA | V2.1, 1981–2010 | 2026-10-27 | `00_get_chelsa.R` | `data/raw/chelsa/` |
| Climate, future | CHELSA CMIP6 | V2.1, 2041–2070, 5 GCMs × 2 SSPs | 2026-10-27 | `00_get_chelsa.R` (manifest `data/raw/chelsa_manifest.csv`) | `data/raw/chelsa/` |
| Human modification | Theobald et al. (2025), Zenodo 10.5281/zenodo.16907328 | v3, 2020, all threats | 2026-10-27 | `00_get_ghm.R` | `data/raw/ghm/` |
| Irrecoverable carbon, ecosystem classes | Noon et al. (2022), updated release, Zenodo 10.5281/zenodo.17645053 | dataset v2; 2024 layer; ecosystem layer v1a | TODO | `00_get_carbon.R` | `data/raw/noon2022/` |
| Ecosystem legend | Official legend from the dataset authors (M. Noon, 2026) | 86 codes + 34-class aggregation | 2026-11-09 | — (tracked in git) | `data/raw/noon2022/ecosystem_legend.csv`, `Irrecoverable_Carbon_Ecosystem_Legend.xlsx` |
| Protected areas | Ministerio del Medio Ambiente, "Líneas de Base Públicas" | TODO: release | TODO | `00_get_snaspe.R` | `data/raw/snaspe/` |
| Administrative boundaries | Biblioteca del Congreso Nacional (comunas) | TODO: release | TODO | `00_get_boundaries.R` | `data/raw/boundaries/` |

Licences: gHM CC BY 4.0; irrecoverable carbon CC BY-NC 4.0; others TODO (see manuscript Table S1).

## Reproducing the analysis

Run every script **from the project root** (the folder containing `R/`); relative paths assume it.

```bash
# 0. setup and downloads (once)
Rscript R/00_setup.R
Rscript R/00_get_chelsa.R; Rscript R/00_get_ghm.R; Rscript R/00_get_carbon.R
Rscript R/00_get_snaspe.R; Rscript R/00_get_boundaries.R
#    MODIS MCD64A1: download the six tiles for 2001–2025 into data/raw/mcd64a1/

# 1. response, predictors, training table
Rscript R/01_prep.R

# 2–3. models and projections: once per predictor set.
#      Set active_set in R/00_config.R to "full", "reduced_alt" and "final" in turn.
Rscript R/02_brt.R
Rscript R/03_project.R

# 4. carbon at risk (all sets; long run, resumes per table)
Rscript R/check_pipeline.R          # pre-flight check of inputs
Rscript R/04_carbon.R

# 5. figures, diagnostics, appendix, numbers for the text
Rscript R/05_figures.R              # main-text Figures 2–7 (files fig1_* … fig6_*)
Rscript R/05_figures.R any 2 3 4 5  # Figure S7 (any rule; files *_any)
Rscript R/05b_fig_collinearity.R    # Figure S2
Rscript R/05c_collinearity_check.R  # collinearity numbers (Methods 2.4)
Rscript R/05d_diagnostics.R         # Brier skill, GCM spread
Rscript R/05e_extrapolation.R       # MESS (SI S1.9)
Rscript R/05f_attribution.R         # one-predictor-at-a-time attribution (SI S1.7)
Rscript R/05g_figures_si.R          # Figures S3, S4, S5, S6
Rscript R/check_burned_area.R       # Figure S1, burned-area quality check
python3 R/fig_workflow.py           # Figure 1 (workflow); move output to outputs/figures/
Rscript R/06_appendix.R             # SI tables -> manuscript/appendix_tables.md, outputs/appendix/*.xlsx
Rscript R/07_results_numbers.R      # numbers quoted in the Results -> outputs/tables/results_numbers.txt

# 6. manuscript
bash manuscript/build.sh            # paper_new.pdf and paper_new.docx (pandoc; PDF needs xelatex)
```

Software: R 4.5.2; terra 1.9.50, sf 1.1.3, gbm 2.3.1, dismo 1.3.16, readr 2.2.0, ggplot2, tidyterra,
patchwork, writexl; Python 3 with matplotlib for Figure 1; pandoc ≥ 2.11.
Package versions are pinned with `renv` [TODO: commit `renv.lock`]; restore with `renv::restore()`.

## Figure numbering

| Paper | File |
|---|---|
| Figure 1 | `outputs/figures/fig_workflow.png` |
| Figures 2–7 | `fig1_observed_fire` … `fig6_ecosystems_protected_areas` (file number + 1) |
| Figures S1–S7 | `figS1_*` … `figS6_*`; S7 = `fig2_*_any` … `fig5_*_any` |

## Repository layout

```
R/                 scripts: 00 config, helpers and downloads; 01–04 analysis; 05* figures and diagnostics;
                   06 appendix; 07 numbers for the text; check_* quality checks
data/raw/          downloaded inputs (not committed, except the ecosystem legend)
data/processed/    intermediate outputs (not committed)
outputs/figures/   figures used in the manuscript
outputs/tables/    tables and summaries behind the text
outputs/appendix/  appendix workbook (all sets, both rules)
manuscript/        paper_new.md (pandoc Markdown), Biblio.bib, build.sh
```


## Contact

Horacio Samaniego (corresponding author), Instituto de Conservación, Biodiversidad y Territorio,
Universidad Austral de Chile, Valdivia — horacio@ecoinformatica.cl
