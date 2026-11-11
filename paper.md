---
title: "Where fire puts irrecoverable carbon at risk in central and southern Chile"
subtitle: "Working title · draft for co-authors"
author:
  - Horacio Samaniego^1,\*^
  - Robert Padilla^2^
  - Derek Corcoran^3^
  - Pablo A. Marquet^4,5^
date: "Draft, November 2026"
lang: en-GB
bibliography: Biblio.bib
link-citations: true
reference-section-title: References
# csl: global-change-biology.csl   # optional: drop a CSL file next to paper.md (zotero.org/styles)
# --- PDF (xelatex) ---
documentclass: article
fontsize: 11pt
linestretch: 1.4
geometry: "margin=2.5cm"
mainfont: "TeX Gyre Pagella"
colorlinks: true
linkcolor: "Maroon"
citecolor: "Maroon"
urlcolor: "Maroon"
header-includes: |
  \usepackage{float}
  \usepackage{etoolbox}
  \AtBeginEnvironment{longtable}{\footnotesize}
  \setlength{\tabcolsep}{6pt}
  \floatplacement{figure}{H}
  \usepackage{lineno}
  \linenumbers
---

^1^ Instituto de Conservación, Biodiversidad y Territorio, Universidad Austral de Chile, Valdivia, Chile\
^2^ [TODO: affiliation]\
^3^ [TODO: affiliation]\
^4^ [TODO: affiliation, verify] Departamento de Ecología, Pontificia Universidad Católica de Chile, Santiago, Chile\
^5^ [TODO: affiliation, verify]

^\*^ Corresponding author: Horacio Samaniego, [TODO: institutional email]

# Abstract {.unnumbered}

[TODO: 250–300 words. Suggested arc: (1) fire threatens the carbon Chile relies on for Nature-Based Solutions; (2) we model the probability of burning (MODIS 2001–2025, CHELSA V2.1, gHM v3) and combine it with maps of irrecoverable carbon; (3) ~4% of the study area's 436.5 Tg C (18.6 Tg C) is at risk over ~25 years, two thirds in La Araucanía, Biobío and Maule; protected areas lose half the share of their stock but the same per hectare; (4) climate-only projections range from +4% to −62% in fire probability but agree on a southward shift, so carbon at risk falls less than fire or rises, especially in Los Ríos and Los Lagos.]

**Keywords:** wildfire; irrecoverable carbon; protected areas; boosted regression trees; climate change; Chile

# 1. Introduction

Chile has committed to mitigating its emissions and adapting to climate change through Nature-Based Solutions, including reforestation, ecological restoration, the enhancement of soil carbon in agricultural land and forest plantations, among others [@TODO_MMA_NDC_2020]. All these solutions, however, can be undermined, in both their implementation and their effectiveness, by wildfires.

The last decade has been particularly prolific in high-impact fires not seen in the last hundred years [CHECK: source]. Fires are not only environmental disasters, severe enough to cost human lives and destroy villages, as happened in Chile in 2017 [@conaf_incendios_2021], but they also affect the carbon stored in vegetation and soils, releasing CO~2~ to the atmosphere. Much of this carbon is irrecoverable: once lost, it could not be recovered on timescales relevant to climate mitigation [@goldstein_protecting_2020; @noon_mapping_2022]. [CHECK: your notes said "hundreds or thousands of years to recapture"; Goldstein et al. define irrecoverable carbon as carbon that could not be recovered by 2050, so the sentence follows their definition.]

Fire regimes are expected to change, increasing in severity and event size [@TODO_Flannigan_2000; @iglesias_us_2022], as has happened in the past during abrupt climate changes [@TODO_Marlon_2009]. While natural fire dynamics are part of the historical record of many ecosystems worldwide [@chapin_principles_2011; @keeley_fire_2011], they have been largely dominated by climate [@daniau_predictability_2012; @TODO_Garreaud_2017; @holz_variability_2011]. In Chile, paleorecords show a marked increase in fire frequency with human presence after the vegetation expansion that followed the Last Glacial Maximum, roughly 12,000 years ago [@huber_geographical_2004; @ubeda_wildfires_2016], and in parts of northern Patagonia fire increased markedly after European colonisation [@iglesias_fire_2014].

In this context of human-driven transformation of land cover in southern South America [@TODO_Armesto_2010], climate change deeply affects the growth-cycle dynamics of understorey herbs and shrubs, such as *Chusquea* bamboos, which, together with climatic modes such as El Niño and the Southern Annular Mode, have been identified as important triggers of forest fires in pyrophobic communities of the Mediterranean and temperate biomes of Chile [@kitzberger_firevegetation_2016]. Such land-cover transformation presents a profound challenge for the resilience of forest ecosystems under ongoing climate change [@stevens-rumann_evidence_2018], among other processes by removing carbon stocks [@hurteau_carbon_2008].

Fire management is further complicated by human dynamics. The interaction between fire, climate and vegetation succession is deeply affected by direct interventions, ignition and suppression, and by the consequences of human activities such as landscape fragmentation and changes in fuel loads. Comparisons of historical fire dynamics from sedimentary charcoal records and dendrochronology, at millennial and centennial scales, show a sharp increase in fire frequency after Euro-Chilean settlement around 1880 [@conaf_incendios_2021; @gonzalez_fire_2005], and human ignitions have since become by far the main cause of fire in the region [@conaf_incendios_2021; @mcwethy_broad-scale_2021; @ubeda_wildfires_2016]. These human-caused fires threaten the conservation of ecosystems, and changing climatic conditions are expected to aggravate them [@abarzua_changing_2008; @TODO_Garreaud_2017; @gomez-gonzalez_temperature_2019; @holz_fires_2016; @mcwethy_broad-scale_2021; @mundo_fire_2017]. [CHECK: your note "[INCLUDE EFFECT OF ABOVE GROUND C STORAGE DISTRIBUTION]": one or two sentences on where carbon is stored in Chile (dense in the temperate south) would set up the paper's central result.]

The establishment and management of protected areas bring several benefits for the conservation of biota [@watson_performance_2014]. Funding shortfalls, however, have limited their role in buffering threats arising from climate change and human encroachment in Chile [@jorquera-jaramillo_conservacion_2012; @TODO_Marquet_2020]. Since the establishment of the first protected area in 1907 (the Malleco National Reserve), the National System of State Protected Wild Areas (SNASPE) has evolved to include several biological and socio-cultural aspects of biodiversity and its ecosystem services. Despite protecting roughly a fifth of Chile's territory, it leaves out important ecosystems: half of the ecoregions and over three quarters of the ecosystems do not meet the Aichi protection targets [@TODO_Marquet_2020]. Moreover, only 435 full-time park rangers are responsible for protecting the 18.6 million ha of SNASPE, so that each ranger is in charge of roughly 43,000 ha, with a budget of about one US dollar per hectare. [CHECK: update these figures with a current source; consider the Kunming-Montreal 30×30 target alongside Aichi.] The management and protection of SNASPE is currently in charge of the Corporación Nacional Forestal (CONAF), which is also the agency responsible for fire prevention and suppression. [CHECK: SNASPE administration is moving to the Servicio de Biodiversidad y Áreas Protegidas (SBAP, Ley 21.600); update this sentence.]

Whether the carbon that Chile protects, inside and outside its protected areas, will remain exposed to fire depends on where fire is likely, how much irrecoverable carbon lies there, and how both may change. [CHECK: state the gap after a literature search, e.g. drivers of fire have been modelled for south-central Chile and irrecoverable carbon has been mapped globally, but the two have not been combined to estimate the carbon at risk and its distribution among ecosystems and protected areas.] Here we combine twenty-five years of satellite-mapped burned area (2001–2025) with high-resolution climate data, a measure of human modification and maps of irrecoverable carbon across the Mediterranean and temperate biomes of central and southern Chile, from Valparaíso to Los Lagos. We ask (i) which climate and human factors are associated with the likelihood of fire; (ii) where fire is most likely today and how much irrecoverable carbon it puts at risk; (iii) how this exposure is distributed among ecosystems, protected areas and comunas; and (iv) how fire likelihood and the carbon at risk may change by 2041–2070 under two climate scenarios, and how robust these projections are to the choice of climate predictors.

<!-- Original aims paragraph (v2.tex, line 104), for comparison:
We here seek to evaluate the impact of current and future fire trends on the above-ground carbon availability across the
Mediterranean and Temperate biomes in Chile located between 32°S and 43°S latitude (Figure 1). We do so by applying machine
learning techniques to evaluate how current and future climate, as proposed in the latest projections by IPCC, affect fire
probability in the region. We were particularly interested in describing and understanding losses en landscape distribution
of such losses among the set of protected areas in the region and developing a description of such incidence at the
administrative level of municipalities that will be most likely affected by these devastating events under current and
future climate change regimes.
-->

<!-- References still to add to Biblio.bib (introduction):
  TODO_MMA_NDC_2020    Chile's updated Nationally Determined Contribution (Ministerio del Medio Ambiente)
  TODO_Flannigan_2000  Flannigan, Stocks & Wotton, Climate change and forest fires, Sci. Total Environ.
  TODO_Marlon_2009     Marlon et al., Wildfire responses to abrupt climate change in North America, PNAS
  TODO_Garreaud_2017   Garreaud et al., The 2010-2015 megadrought in central Chile, HESS
  TODO_Armesto_2010    Armesto et al., From the Holocene to the Anthropocene: a historical framework for land cover change in southwestern South America, Land Use Policy
  TODO_Marquet_2020    Marquet et al., COP25 scientific committee report on biodiversity and climate change
  (details written from memory: confirm each against the source before adding)
-->

# 2. Methods

Our aim was to identify the areas of central and southern Chile most likely to burn, to estimate the irrecoverable carbon exposed to fire, and to assess how this exposure is distributed among ecosystems, protected areas and administrative units, at present and under projected climate change. We addressed it in four steps (Figure S1). First, we modelled the probability that an area burns at least once over a 25-year period as a function of climate and human modification, using boosted regression trees trained on two decades of satellite-mapped burned area. We chose this method because it captures non-linear responses and interactions without specifying them in advance, and because its fitted responses can be inspected to interpret how climate relates to fire. Second, because bioclimatic variables are strongly intercorrelated, we reduced them to a small set of non-redundant predictors with a direct link to fire, so that the fitted relationships can be interpreted and do not hinge on arbitrary choices among interchangeable variables. Third, we projected the models onto climate scenarios for 2041–2070 with human modification held fixed, to explore how climate change alone may alter the likelihood of fire. Because inferring change over time from spatial patterns has well-known limitations, we treat these projections as scenarios and report their sensitivity to modelling choices. Finally, we combined fire probabilities with maps of irrecoverable carbon, the carbon that once lost could not be recovered by mid-century [@goldstein_protecting_2020], to estimate expected losses and aggregate them by comuna, protected area, protected-area designation and ecosystem. Throughout, we evaluated models with spatially structured cross-validation, which tests them on regions they were not trained on, and we report alternative predictor sets and fire definitions to show how robust the conclusions are.

## 2.1 Study area

The study area covers the mainland territory of nine administrative regions of central and southern Chile, from Valparaíso to Los Lagos (Valparaíso, Metropolitana, Libertador Bernardo O'Higgins, Maule, Ñuble, Biobío, La Araucanía, Los Ríos and Los Lagos; approximately 32°S to 44°S). It spans the Mediterranean and temperate biomes and comprises 279 comunas over 213,412 km². The oceanic islands administered by Valparaíso (Juan Fernández and Isla de Pascua) were excluded. Administrative boundaries were obtained from the Biblioteca del Congreso Nacional (BCN) comuna layer and dissolved to regions and to a single study-area polygon, which was used to mask all raster layers. [TODO: Figure 1, study area with observed burned area.]

## 2.2 Data

| Variable                       | Source                                                               | Version / period                                        | Native resolution  | Use                          |
|------------------------------|--------------------------------------------------------------------|-------------------------------------------------------|------------------|----------------------------|
| Burned area                    | MODIS MCD64A1 [@TODO_Giglio_2018]                                  | Collection 6.1 (061), 2001–2025                         | 500 m, monthly     | Response                     |
| Bioclimatic variables, present | CHELSA [@karger_climatologies_2017; @TODO_Karger_2021]     | V2.1, 1981–2010                                         | 30 arc-sec (~1 km) | Predictors                   |
| Bioclimatic variables, future  | CHELSA CMIP6                                                         | 2041–2070; SSP3-7.0, SSP5-8.5; 5 GCMs                   | 30 arc-sec         | Projections                  |
| Human modification (gHM)       | @TODO_Theobald_2025                                               | v3, 2020 change series, all threats                     | 300 m              | Predictor (held fixed)       |
| Irrecoverable carbon           | @noon_mapping_2022, updated release                                  | 2024 layer, dataset v2 (Zenodo 10.5281/zenodo.17645053) | ~300 m             | Carbon at risk               |
| Ecosystems                     | Same dataset as irrecoverable carbon                                 | v1a                                                     | ~300 m             | Aggregation unit             |
| Protected areas                | Ministerio del Medio Ambiente, open data ("Líneas de Base Públicas") | [TODO: release date]                                    | Polygons           | Aggregation unit             |
| Administrative boundaries      | BCN                                                                  | [TODO: release date]                                    | Polygons           | Study area, aggregation unit |

All layers were cropped to a common box (76–67°W, 48–27°S) at download and then masked to the study area. Download scripts record source URLs, access dates and checksums.

## 2.3 Fire occurrence (response variable)

We used the monthly burn-date layer of MCD64A1 for the six MODIS tiles covering the study area (h11v11, h11v12, h12v11, h12v12, h12v13, h13v13), i.e. 1,800 tile-months for 2001–2025. In each tile-month, pixels with a burn date greater than zero were coded as burned, pixels with a value of zero as unburned, and negative values (fill and water codes) as missing. A 500 m pixel was considered burned if it burned in any month of the period. [TODO, D3: state whether the QA layer was used; currently it is not.]

The 500 m mosaic was projected onto the CHELSA grid by area-weighted averaging, so that each ~1 km cell holds the fraction of its valid 500 m pixels that burned at least once in 2001–2025. Two binary responses were derived from this fraction:

- **Majority rule** (main analysis): a cell is burned if more than half of it burned (fraction > 0.5).
- **Any rule** (sensitivity analysis): a cell is burned if any part of it burned (fraction > 0).

Within the study area, 8.5% of cells were burned under the majority rule and 17.5% under the any rule. The response therefore describes the occurrence of fire at least once over a 25-year window, not annual occurrence.

## 2.4 Predictors and collinearity

Candidate predictors were the 19 CHELSA bioclimatic variables and gHM. gHM (300 m) was aggregated to the CHELSA grid by averaging.

Collinearity was assessed with Spearman correlations computed on 50,000 randomly sampled cells of the study area. Hierarchical clustering (complete linkage, distance 1 − |r|) cut at |r| = 0.8 grouped the 20 candidates into eight clusters: mean and summer temperature (bio1, bio5, bio9, bio10); diurnal range (bio2); isothermality (bio3); temperature seasonality and annual range (bio4, bio7); winter temperature (bio6, bio8, bio11); total and wet-season precipitation (bio12, bio13, bio16, bio19); dry-season precipitation and precipitation seasonality (bio14, bio15, bio17, bio18); and gHM. gHM correlated with mean, summer and winter temperature at r = 0.72–0.75, reflecting the concentration of both human modification and warm conditions in the Central Valley.

Because one representative per cluster still left pairs above |r| = 0.8 (bio5–bio3, r = 0.84; bio12–bio14, r = 0.88), we applied the more conservative threshold of |r| < 0.7 [@TODO_Dormann_2013]. Within each correlated pair we retained the variable with the most direct link to fire activity. This gave a set of five predictors (**final**), with a maximum pairwise |r| of 0.68:

| Predictor | Description                              | Rationale                    |
|---------|----------------------------------------|----------------------------|
| bio5      | Maximum temperature of the warmest month | Fire-season heat             |
| bio4      | Temperature seasonality                  | Continentality               |
| bio6      | Minimum temperature of the coldest month | Winter conditions, elevation |
| bio14     | Precipitation of the driest month        | Fire-season fuel moisture    |
| gHM       | Global human modification                | Ignition pressure, land use  |

The choice among correlated variables cannot be resolved from the present-day data alone: correlated variables describe today's landscape almost equally well but may diverge under climate change. We therefore did not designate a single predictor set. Models were fitted with four sets: the final set; all 20 candidates (**full**); one representative per cluster (**reduced**: bio2, bio3, bio4, bio5, bio6, bio12, bio14, gHM); and the same set with alternative representatives (**reduced_alt**: bio1 and bio15 in place of bio5 and bio14). Results are reported as ranges across the four sets. Where a single estimate is needed (e.g. maps in the main text), we use the set with the best probabilistic accuracy for present-day fire, measured by the Brier score (Section 2.9).

## 2.5 Sampling and spatial cross-validation

Of the 316,834 valid cells in the study area, we sampled 10,000 burned and 10,000 unburned cells under the majority rule. The same 20,000 cells were used for the any-rule model, in which 55.2% of sampled cells are burned.

To account for spatial autocorrelation [@roberts2017cross], cells were assigned to ten spatially contiguous folds by k-means clustering of their coordinates. All folds contained at least 159 burned cells under the majority rule, but prevalence varied strongly among folds (from about 9% in the two southernmost folds, centred at 40.7°S and 42.8°S, to 79% in the central zone), reflecting the geography of fire in the study area.

## 2.6 Boosted regression trees

Fire occurrence was modelled with boosted regression trees [BRT; @Friedman2001-vj; @TODO_Elith_2008] with a Bernoulli error distribution, fitted with `gbm.step` in the R package dismo [@TODO_dismo], which selects the number of trees by cross-validation. We used the spatial folds as the cross-validation folds and a bag fraction of 0.75. Tree complexity (3, 5) and learning rate (0.01, 0.005, 0.0025) were tuned by selecting, among settings that reached at least 1,000 trees [@TODO_Elith_2008], the one with the lowest cross-validated deviance. [TODO: report the selected settings for the final set after the refit.]

Predictive performance was evaluated by spatial cross-validation: for each fold, the model was refitted with the selected settings on the remaining nine folds and evaluated on the held-out fold. We report the area under the ROC curve (AUC) and the true skill statistic [TSS; @TODO_Allouche_2006] as means and standard deviations across folds. The TSS threshold was chosen to maximise TSS on the training folds, so that it is independent of the evaluation data. Accuracy and kappa were not used because they depend on prevalence, which varies strongly among folds. Variable importance was quantified by the relative influence of each predictor [@Friedman2001-vj]. Because correlated variables can substitute for one another, the influence attributed to an individual variable depends on which of its correlates are included; we therefore interpret relative influence at the level of climate dimensions (fire-season heat, temperature seasonality, dry-season moisture, human modification) and compare it across predictor sets.

## 2.7 From model output to probability of burning

Because the models were trained on samples in which burned cells are over-represented relative to the study area, their outputs measure relative fire likelihood. We converted them to probabilities with the prior correction for case-control sampling [@TODO_King_Zeng_2001]:

$$
p^{*} = \frac{p\,r}{p\,r + 1 - p}, \qquad r = \frac{\pi / (1 - \pi)}{s / (1 - s)},
$$

where $p$ is the model output, $\pi$ the prevalence of burned cells in the study area (0.085 for the majority rule, 0.175 for the any rule) and $s$ the share of burned cells in the training sample (0.500 and 0.552). The correction preserves the ranking of cells and changes only absolute values.

The corrected probability $p^{*}$ is the probability that a cell burns at least once over a window of $n = 25$ years. Where an annual figure is reported, it was obtained assuming a constant annual hazard: $p_{1} = 1 - (1 - p^{*})^{1/n}$.

## 2.8 Future projections

Fitted models were projected onto CHELSA CMIP6 bioclimatic variables for 2041–2070 from five general circulation models (GFDL-ESM4, IPSL-CM6A-LR, MPI-ESM1-2-HR, MRI-ESM2-0, UKESM1-0-LL) under SSP3-7.0 and SSP5-8.5. gHM was held at its 2020 value, so projections represent the effect of climate change with human modification and land use unchanged. Each GCM projection was corrected individually (Section 2.7) before computing the ensemble mean and the between-GCM standard deviation for each scenario.

## 2.9 Model diagnostics

**Calibration.** For each model, we compared the mean corrected probability with the observed proportion of burned cells in 1° latitude bands. Overall probabilistic accuracy was summarised by the Brier score, the mean squared difference between the corrected probability and the observed outcome over all cells of the study area, and by the Brier skill score relative to a no-skill reference that predicts the study-area prevalence everywhere (BSS = 1 − Brier / [π(1 − π)]). Sets were compared within each burn rule. The full and reduced_alt sets performed best and almost equally (BSS 0.25 and 0.24 for the majority rule; 0.28 for both under the any rule), followed by reduced (0.22; 0.27) and final ([TODO: recompute after the refit; 0.14 and 0.21 before]). We use reduced_alt where a single set is needed, as it matches the best accuracy with fewer, non-redundant predictors. Present-day accuracy does not validate the projected response to climate change, so projections are reported for all four sets.

**Drivers of projected change.** To identify which predictors drive projected changes, we replaced one predictor at a time with its future value (MPI-ESM1-2-HR, SSP5-8.5), holding the others at present values, and recorded the change in mean probability over the study area.

**Sensitivity to the predictor set.** All results were computed for the final, full, reduced and reduced_alt sets, and are compared in Table S5.

## 2.10 Irrecoverable carbon at risk

Irrecoverable carbon is the ecosystem carbon that is vulnerable to land-use change and could not be recovered by 2050 if lost [@goldstein_protecting_2020; @noon_mapping_2022]. For each cell $i$ and scenario $s$, the expected loss of irrecoverable carbon was computed as

$$
L_{i,s} = p^{*}_{i,s} \, C_{i} \, A_{i},
$$

where $C_{i}$ is irrecoverable carbon density (Mg C ha^−1^) and $A_{i}$ the cell area (ha). Calculations were made on the ~300 m grid of the carbon layer, to represent small protected areas; fire probabilities (~1 km) were transferred to this grid by nearest-neighbour resampling. Cells without mapped irrecoverable carbon (e.g. water, ice, urban land) were assigned zero. Cell areas were computed geodesically. [TODO: describe the uncertainty layer and how it was propagated, once its content is confirmed.]

The expected loss assumes that fire removes the irrecoverable carbon it reaches, and is therefore an upper bound. Because $p^{*}$ refers to a 25-year window, $L$ is the expected loss over roughly 25 years.

Stocks and expected losses were summed by comuna, protected-area unit, protected-area designation, ecosystem and region, as well as for the whole study area and for its parts inside and outside protected areas. Polygon summaries weighted each cell by the fraction of its area inside the polygon. Protected areas stored as several features (e.g. one per region) were merged into a single unit. Because designations overlap (for instance, nature sanctuaries within national parks, or biosphere reserves enclosing several units), totals by designation and for all protected areas were computed on the union of the corresponding polygons, so that no area is counted twice. Marine designations were excluded. [TODO: number of protected-area units and designations in the study area.] [TODO: empirical cross-check against irrecoverable carbon in cells observed to burn in 2001–2025.]

## 2.11 Software and reproducibility

All analyses were carried out in R [TODO: version] with the packages terra, sf, gbm, dismo and readr [TODO: versions from renv.lock]. The complete pipeline, from data download to tables and figures, is available at [TODO: repository URL and Zenodo DOI]. Package versions are recorded with renv.

<!-- Open items (Methods):
- [ ] **D3:** decide on MCD64A1 QA filtering and state it (2.3)
- [ ] Selected BRT settings and number of trees for the final set after the refit (2.6)
- [ ] Uncertainty layer: content and propagation (2.10)
- [ ] Protected-area counts; data release dates for MMA and BCN layers (2.2, 2.10)
- [ ] Empirical cross-check of present-day losses (2.10)
- [ ] Present-day climatology (1981–2010) vs fire record (2001–2025): one sentence justifying the mismatch (2.2 or 2.4)
- [ ] Verify every reference marked [verify]; add the CHELSA V2.1, dismo and gbm citations
- [ ] Software versions from `renv.lock` (2.11)
-->

# 3. Results

## 3.1 Observed fire, 2001–2025

Between 2001 and 2025, 8.5% of the 1 km cells in the study area burned over more than half of their extent at least once (majority rule), and 17.5% had some burned area (any rule). Burning was concentrated in the Mediterranean and transitional zone between 33°S and 39°S, where 9–20% of cells burned under the majority rule, with a maximum of 19.5% between 38°S and 39°S (Figure 1). North of 33°S burning was less frequent (3.1%), and south of 39°S it was rare: fewer than 2% of cells burned in every band between 39°S and 45°S (Figure 1b).

![**Figure 1.** Observed fire in central and southern Chile, 2001–2025. (a) Fraction of each 1 km cell burned at least once (MODIS MCD64A1), with regional boundaries (grey) and SNASPE units (black). (b) Share of cells burned under the majority rule (more than half of the cell burned), by 1° latitude band. Inset: location of the study area (red) in South America.](../outputs/figures/fig1_observed_fire.png){#fig:1 width=100%}

## 3.2 Model performance

All four predictor sets discriminated burned from unburned cells with similar, moderate skill under spatial cross-validation (AUC 0.684–0.717; Table 1). Removing redundant predictors cost little: the five-predictor final set lost at most 0.03 AUC relative to the full set of 20. Probabilistic accuracy differed more: the full and reduced_alt sets were best and nearly equal (Brier skill score 0.24–0.25 under the majority rule), and the final set was clearly lower ([TODO: recompute; 0.14 before the refit]).

**Table 1.** Spatial cross-validation (mean ± SD across ten folds) and Brier skill score (BSS) for the present day. Majority rule / any rule.

| Predictor set | Predictors | AUC | TSS | BSS |
|-------------|----------|-----------------------------|-----------------------------|---------------|
| full | 20 | 0.706 ± 0.088 / 0.717 ± 0.083 | 0.197 ± 0.159 / 0.209 ± 0.173 | 0.25 / 0.28 |
| reduced | 8 | 0.689 ± 0.091 / 0.709 ± 0.074 | 0.235 ± 0.156 / 0.243 ± 0.160 | 0.22 / 0.27 |
| reduced_alt | 8 | 0.704 ± 0.079 / 0.716 ± 0.082 | 0.201 ± 0.146 / 0.232 ± 0.145 | 0.24 / 0.28 |
| final | 5 | 0.684 ± 0.100 / 0.692 ± 0.091 | 0.214 ± 0.150 / 0.250 ± 0.169 | [TODO] / [TODO] |

Performance varied strongly in space. In the central folds, AUC reached 0.77–0.82, whereas in the two southern folds (centred at 40.7°S and 42.8°S), where only about 9% of sampled cells had burned, AUC was 0.55–0.65 and TSS close to zero in every set. The models therefore rank cells well where fire is frequent, but cannot distinguish more from less fire-prone cells within the temperate south.

Calibration followed the same pattern (Figure 2d). For reduced_alt under the majority rule, the ratio of predicted to observed burned share was 0.77–0.99 between 33°S and 38°S and 0.69 between 38°S and 39°S, where burning was underpredicted. At the northern edge (32–33°S) and in the south, observed shares were small and relative errors larger (ratios 0.64–2.86 south of 39°S, 1.65 at 32–33°S), although absolute differences remained below 2.2 percentage points. The final set was least well calibrated in the south (ratios up to 5.6).

![**Figure 2.** Present-day exposure of irrecoverable carbon to fire. (a) Probability of burning at least once in 25 years (reduced_alt predictor set, majority rule). (b) Irrecoverable carbon density [@noon_mapping_2022; 2024 layer], aggregated to 1 km. (c) Expected loss of irrecoverable carbon over ~25 years, the product of (a) and (b). (d) Calibration: observed share of burned cells and mean predicted probability by 1° latitude band, for the four predictor sets. Grey lines: regional boundaries; black outlines: SNASPE units.](../outputs/figures/fig2_present_exposure.png){#fig:2 width=100%}

## 3.3 Climate and human drivers of fire occurrence

The bioclimatic variables formed eight groups of strongly correlated predictors (|Spearman r| > 0.8), and human modification (gHM) was itself correlated with mean, summer and winter temperature (r = 0.72–0.75). The influence attributed to individual variables depended on which correlated variables were included: without bio5, isothermality (bio3, r = 0.84 with bio5) took over its role and became the leading predictor (36% in reduced_alt). Grouped by climate dimension, however, the ranking was consistent across all sets (Table 2; Figure 3a):

- **Warm-season heat** was the dominant dimension in every set (44–52% of relative influence; bio5, bio3 or bio1 depending on the set).
- **Temperature seasonality** (bio4) followed (11–23%).
- **Dry-season moisture** (bio14 or bio15) contributed 8–18%, and total precipitation (bio12) about 10–11% where included.
- **Human modification** (gHM) contributed 5–9%.

**Table 2.** Relative influence (%) by climate dimension, majority rule.

| Dimension | full | reduced | reduced_alt | final |
|------------------------------|-------------------------------------|-----------------|-----------------|------------|
| Warm-season heat | ≥ 44 (bio5 19.7, bio3 18.6, bio1 5.4) | 48.6 (bio5, bio3) | 45.4 (bio3, bio1) | 52.4 (bio5) |
| Temperature seasonality (bio4) | 10.8 | 16.0 | 13.9 | 22.6 |
| Dry-season moisture | 14.1 (bio15) | 7.6 (bio14) | 17.5 (bio15) | 13.7 (bio14) |
| Total precipitation (bio12) | < 5 | 11.4 | 10.2 | — |
| Human modification (gHM) | 5.0 | 7.5 | 5.6 | 9.0 |

[TODO: complete the full-set column from relative_influence_majority_full.csv (variables below the top six).]
[TODO: describe the response shapes from Figure 3b (partial dependence, reduced_alt).]

![**Figure 3.** Climate and human drivers of fire occurrence. (a) Relative influence of the predictors grouped by climate dimension, for the four predictor sets (majority rule). (b) Partial dependence of the probability of burning at least once in 25 years on the six most influential predictors of the reduced_alt set; shading shows the distribution of each predictor across the study area at present (grey) and under SSP5-8.5 in 2041–2070 (red; mean of five GCMs).](../outputs/figures/fig3_drivers.png){#fig:3 width=100%}

## 3.4 Present-day fire probability and irrecoverable carbon at risk

Mapped probabilities of burning at least once in 25 years reproduced the observed concentration of fire between 33°S and 39°S (Figure 2a, reduced_alt). The mean probability over the study area was 0.077 under the majority rule and 0.153 under the any rule, and differed by at most 0.002 and 0.007, respectively, among the four predictor sets. Present-day results were therefore insensitive to the choice of predictors.

The study area holds 436.5 Tg C of irrecoverable carbon, a mean of 20.3 Mg C ha^−1^ (Figure 2b; Table 4). The stock is concentrated in the temperate south: Los Lagos and Los Ríos together store 60% of it (259.7 Tg C), at densities of 35–41 Mg C ha^−1^, against 2–12 Mg C ha^−1^ in the regions from Valparaíso to Ñuble. Fire probability is lowest precisely there (mean probability of burning in 25 years 0.009–0.015, against 0.06–0.16 farther north).

Over ~25 years, the expected fire-driven loss of irrecoverable carbon amounts to 18.6 Tg C (18.6–20.2 Tg C across predictor sets), or 4.3% of the stock (4.3–4.6%; Figure 2c). Three regions account for two thirds of it, La Araucanía (31%), Biobío (23%) and Maule (15%), which combine moderately dense carbon with frequent fire; Los Lagos holds 45% of the stock but only 8% of the expected loss. The modelled total agrees closely with an empirical estimate: the irrecoverable carbon in cells that burned over more than half their extent in 2001–2025 amounts to 19.3 Tg C (41.7 Tg C for cells with any burned area, against [CHECK: 37.9–41.4] Tg C modelled under the any rule). Because the models were fitted to these burns, the agreement confirms that the prior correction yields realistic totals rather than providing independent validation.

Protected areas (all national, private and community designations, excluding biosphere reserves) hold 23.0% of the stock (100.4 Tg C). Their expected loss over ~25 years is 2.39 Tg C, 2.4% of their stock and 12.8% of the total loss, against 16.22 Tg C (4.8% of the stock) outside them. Per hectare, however, the expected loss is the same inside and outside (0.86 and 0.87 Mg C ha^−1^): protected land is far less likely to burn (mean probability 0.033 against 0.085), but holds twice as much carbon per hectare (36.2 against 18.0 Mg C ha^−1^). Biosphere reserves, reported separately because their buffer and transition zones include farmland and settlements, cover a further 42% of the stock (183.6 Tg C) and 5.02 Tg C of expected loss (2.7% of their stock).

**Table 4.** Irrecoverable carbon stock and expected loss over ~25 years by region, inside and outside protected areas, and for the study area (majority rule; reduced_alt set; study-area range across the four predictor sets in brackets). Areas are those of the ~300 m carbon grid (Appendix Table S6).

| Unit | Area (km²) | Stock (Tg C) | Density (Mg C ha^−1^) | Mean P (25 yr) | Expected loss, present (Tg C) | Share of total loss (%) | Share of stock at risk (%) | Change in loss, SSP3-7.0 (%) | Change in loss, SSP5-8.5 (%) |
|-------------------------------------------------|----------|------------|---------------------|--------------|-----------------------------|-----------------------|--------------------------|----------------------------|----------------------------|
| Valparaíso | 15,960 | 4.4 | 2.8 | 0.084 | 0.66 | 3.5 | 14.8 | −73 | −75 |
| Metropolitana de Santiago | 15,390 | 3.1 | 2.0 | 0.059 | 0.42 | 2.3 | 13.5 | −63 | −65 |
| Libertador B. O'Higgins | 16,350 | 5.2 | 3.2 | 0.108 | 0.86 | 4.6 | 16.3 | −69 | −75 |
| Maule | 30,310 | 24.5 | 8.1 | 0.099 | 2.73 | 14.7 | 11.1 | −55 | −68 |
| Ñuble | 13,090 | 16.3 | 12.4 | 0.157 | 1.50 | 8.0 | 9.2 | −51 | −65 |
| Biobío | 23,980 | 50.6 | 21.1 | 0.121 | 4.21 | 22.6 | 8.3 | −45 | −57 |
| La Araucanía | 31,800 | 71.6 | 22.5 | 0.127 | 5.79 | 31.1 | 8.1 | −11 | −27 |
| Los Ríos | 18,220 | 63.4 | 34.8 | 0.015 | 0.87 | 4.7 | 1.4 | +149 | +73 |
| Los Lagos | 48,310 | 196.3 | 40.6 | 0.009 | 1.57 | 8.4 | 0.8 | +21 | +7 |
| Inside protected areas (excl. biosphere reserves) | 27,720 | 100.3 | 36.2 | 0.033 | 2.39 | 12.9 | 2.4 | −13 | −20 |
| Outside protected areas | 187,200 | 336.2 | 18.0 | 0.085 | 16.22 | 87.1 | 4.8 | −26 | −43 |
| Biosphere reserves (overlap the rows above) | 41,030 | 183.6 | 44.7 | 0.039 | 5.02 | — | 2.7 | −16 | −23 |
| **Study area** | 214,900 | 436.5 | 20.3 | 0.078 | 18.61 [18.61–20.22] | 100 | 4.3 [4.3–4.6] | −24 [−24 to +26] | −40 [−40 to +27] |

## 3.5 Projected change in fire probability and carbon at risk

Projected changes in mean fire probability over the study area depended strongly on the predictor set, ranging from a slight increase to a decline of more than half (Table 3). The two sets that represented warm-season heat with annual mean temperature (bio1; full and reduced_alt) projected declines of 44–62%, whereas the sets that used maximum temperature of the warmest month (bio5) projected changes between +7% and −27%. The present-day fit of these sets was nearly identical (Section 3.2).

**Table 3.** Mean probability of burning at least once in 25 years over the study area: present and 2041–2070 ensemble means (change relative to present).

| Predictor set | Rule | Present | SSP3-7.0 | SSP5-8.5 |
|-------------|--------|-------|------------|------------|
| full | majority | 0.076 | 0.041 (−47%) | 0.032 (−58%) |
| reduced | majority | 0.077 | 0.071 (−7%) | 0.059 (−23%) |
| reduced_alt | majority | 0.077 | 0.039 (−50%) | 0.029 (−62%) |
| final | majority | 0.078 | 0.084 (+7%) | 0.082 (+5%) |
| full | any | 0.152 | 0.086 (−44%) | 0.067 (−56%) |
| reduced | any | 0.153 | 0.134 (−13%) | 0.112 (−27%) |
| reduced_alt | any | 0.153 | 0.086 (−44%) | 0.066 (−57%) |
| final | any | 0.159 | 0.151 (−5%) | 0.147 (−8%) |

[TODO: between-GCM spread for each set and scenario.]

Despite these differences in magnitude, the sets agreed on the spatial pattern of change (Figure 4). Under SSP5-8.5, every set projected lower fire probability throughout the Mediterranean zone (32–38°S; −13% to −84%) and higher probability in the temperate south between 39°S and 41°S and between 43°S and 44°S (+9% to +281%; Figure 4e). Between 41°S and 43°S, three of the four sets projected increases, and the band between 38°S and 39°S showed no consistent direction. Because present-day probabilities in the south are low, large relative increases there correspond to small absolute changes. [TODO: recompute the band changes for the refitted final set (the ranges above include its pre-refit values); add absolute changes (percentage points) for the southern bands, and the SSP3-7.0 pattern.]

![**Figure 4.** Projected change in fire probability, 2041–2070. (a, b) Change in the probability of burning at least once in 25 years (percentage points), ensemble mean of five GCMs, reduced_alt set, under SSP3-7.0 and SSP5-8.5. (c, d) Agreement among the four predictor sets: percentage of sets projecting an increase. (e) Change in mean probability by latitude band and predictor set; colour shows the change in percentage points, labels the relative change.](../outputs/figures/fig4_projected_change.png){#fig:4 width=100%}

The projected decline in the Mediterranean zone was driven by temperature rather than precipitation. Replacing one predictor at a time with its future value (full set, MPI-ESM1-2-HR, SSP5-8.5) showed that annual mean temperature (bio1) alone accounted for about three quarters of the decline in mean probability (−0.031 of −0.042), followed by other temperature variables, whereas changes in precipitation variables had almost no effect. In the present-day data, cells with mean temperature of the driest quarter above 20 °C, located on the floor of the Central Valley between 33°S and 36°S, burned far less often (1–4%) than cooler cells at the same latitudes (15–30%). Projected warming moves about 46,000 cells, mostly between 34°S and 38°S and currently among the most fire-prone, across this threshold.

**Carbon at risk.** Expected carbon loss and mean fire probability did not change in parallel. In every predictor set and both scenarios, expected loss fell less, or rose more, than mean fire probability (Figure 5c), by 20–30 percentage points. Under SSP5-8.5, expected loss changed by −31% (against −59% for mean probability) in the full set, 0% (−24%) in reduced, −40% (−62%) in reduced_alt and +27% (+4%) in final; under SSP3-7.0, by −18% (−48%), +13% (−8%), −24% (−51%) and +26% (+6%), respectively. [CHECK: these probability changes are area-weighted on the 300 m carbon grid and differ by ≤ 1 point from Table 3.] The same pattern held under the any rule (Table S5). The difference reflects the southward shift of fire probability toward carbon-dense forests: La Araucanía, Los Ríos and Los Lagos account for 44% of present-day expected loss but for 65% (SSP3-7.0) and 66% (SSP5-8.5) of the projected loss (reduced_alt). Expected loss rises in Los Ríos (+149% and +73%) and Los Lagos (+21% and +7%), the two regions with the densest carbon, while it falls by 45–75% in every region from Valparaíso to Biobío (Table 4). The southern increases are larger under SSP3-7.0 than under SSP5-8.5. Expected loss declined less inside protected areas (−13% and −20%) than outside them (−26% and −43%), so the share of the loss falling within protected areas rises from 13% at present to 15% (SSP3-7.0) and 17% (SSP5-8.5).

![**Figure 5.** Projected change in irrecoverable carbon at risk, 2041–2070. (a, b) Change in the expected loss of irrecoverable carbon (Mg C ha^−1^ over ~25 years), reduced_alt set, under SSP3-7.0 and SSP5-8.5. (c) Relative change in expected carbon loss against relative change in mean fire probability over the study area, for each predictor set and scenario. Points above the dashed 1:1 line indicate that expected carbon loss increases more, or decreases less, than fire probability, because risk shifts toward carbon-dense areas.](../outputs/figures/fig5_carbon_change.png){#fig:5 width=100%}

## 3.6 Exposure of ecosystems and protected areas

Expected loss was concentrated in a few ecosystems (Figure 6a; Table S8). Subtropical dry forest accounted for 51% of the total (9.4 Tg C), with 9.6% of its own stock at risk, followed by subtropical grassland and shrubland (17%; 13.9% of its stock) and temperate oceanic forest (14%; 1.2%). Temperate oceanic forest, the Valdivian forest of the south, holds the largest stock of any ecosystem (210.9 Tg C, 48% of the total, at 42.0 Mg C ha^−1^) and contributes through the size of its stock rather than through high fire probability (0.017); it is also the ecosystem whose expected loss rises most under climate change (+66% and +35%). Because the forest classes of the underlying land-cover map do not distinguish native forest from plantations, the subtropical dry forest class probably includes much of the plantation estate of Maule, Ñuble, Biobío and La Araucanía. [CHECK: ecosystem names decoded from the dataset's construction script; confirm "subtropical dry forest" (code 21) with the dataset authors.]

Among protected-area designations (Table S7), biosphere reserves, reported separately, carried the largest expected loss (5.0 Tg C; 1.2 Mg C ha^−1^), reflecting their large extent and the fire-prone working landscapes in their buffer and transition zones. Among the other designations, national parks (1.1 Tg C), private and community conservation areas (0.7 Tg C) and forest reserves (0.6 Tg C) carried most of the loss; forest reserves had the highest loss per hectare (2.1 Mg C ha^−1^). Under SSP5-8.5, expected loss declined in all designations except the small group of protected national lands (Bienes Nacionales Protegidos, +58%) [CHECK: 0.01 Tg C; negligible in absolute terms].

Excluding biosphere reserves, the units with the largest expected loss (Table 5; Figure 6b) fall into two groups: large southern units with dense carbon and low fire probability, led by Pumalín Douglas Tompkins National Park (0.35 Tg C), the Pumalín sanctuary (0.28 Tg C) and Vicente Pérez Rosales National Park (0.11 Tg C); and smaller units in the Araucanía Andes, such as Villarrica Forest Reserve (0.27 Tg C), Conguillío National Park (0.24 Tg C) and China Muerta Forest Reserve (0.10 Tg C), where fire is frequent. Loss per hectare highlights mostly small units in the Araucanía Andes and the Biobío coastal range, where dense carbon coincides with frequent fire (Figure 6c): La Baita Conguillío (28.7 Mg C ha^−1^), Nonguén National Park (12.9), Pitao y Ciprés Río Lías (12.2), China Muerta Forest Reserve (11.9) and Huillín (11.5). Under SSP5-8.5, expected loss declines in most of these units but increases in the southern ones: Vicente Pérez Rosales (+9%) and, most strongly, Corcovado National Park (+164%, from 0.08 Tg C). Complete lists by comuna, protected-area unit, designation and ecosystem are given in Appendix Tables S6–S10.

![**Figure 6.** Exposure of ecosystems and protected areas. (a) Expected loss of irrecoverable carbon over ~25 years for the twelve ecosystems with the largest loss (ecosystem classes of the irrecoverable-carbon dataset: FAO ecozone × ESA CCI land cover). (b, c) The ten protected-area units with the largest expected loss, in total and per hectare. (d) Expected loss per hectare inside and outside protected areas, at present and in 2041–2070. Bars: reduced_alt set; whiskers: range across the four predictor sets.](../outputs/figures/fig6_ecosystems_protected_areas.png){#fig:6 width=100%}

**Table 5.** The ten protected-area units with the largest expected loss of irrecoverable carbon over ~25 years, excluding biosphere reserves (majority rule; reduced_alt, range across predictor sets in brackets). Units recorded under two designations with identical boundaries are listed once.

| Rank | Unit | Designation | Region | Area (ha) | Stock (Tg C) | Expected loss, present (Tg C) | Loss per ha (Mg C ha^−1^) | Change, SSP5-8.5 (%) |
|----|------------------------|-----------------------------------------------------|------------------------|---------|------------|-----------------------------|-------------------------|--------------------|
| 1 | Pumalín Douglas Tompkins | National park | Los Lagos | 402,100 | 20.3 | 0.35 [0.31–0.36] | 0.87 | −26 |
| 2 | Pumalín | Nature sanctuary / private and community conservation | Los Lagos | 292,200 | 15.1 | 0.28 [0.24–0.30] | 0.97 | −27 |
| 3 | Villarrica | Forest reserve | La Araucanía | 44,390 | 2.9 | 0.27 [0.13–0.27] | 5.98 | −61 |
| 4 | Conguillío | National park | La Araucanía | 58,630 | 1.9 | 0.24 [0.10–0.24] | 4.03 | −47 |
| 5 | Vicente Pérez Rosales | National park | Los Lagos | 252,300 | 16.4 | 0.11 [0.11–0.25] | 0.43 | +9 |
| 6 | Alhué | Conservation landscape | O'Higgins; Metropolitana | 84,350 | 0.7 | 0.11 [0.09–0.12] | 1.27 | −64 |
| 7 | China Muerta | Forest reserve | La Araucanía | 8,529 | 0.5 | 0.10 [0.03–0.10] | 11.88 | −66 |
| 8 | Villarrica | National park | La Araucanía; Los Ríos | 53,280 | 2.2 | 0.10 [0.08–0.13] | 1.86 | −7 |
| 9 | Corcovado | National park | Los Lagos | 318,200 | 13.4 | 0.08 [0.07–0.18] | 0.26 | +164 |
| 10 | Malleco | Forest reserve | Biobío; La Araucanía | 16,100 | 1.1 | 0.08 [0.04–0.08] | 4.95 | −39 |

[CHECK: Pumalín Douglas Tompkins National Park and the Pumalín sanctuary have different boundaries but likely overlap; consider noting this, or merging them in the text.]

## 3.7 Sensitivity to the definition of fire

Models based on the any rule, which counts any burned area within a cell, gave the same ranking of predictors and similar performance (AUC 0.692–0.717) to those based on the majority rule. Projected changes had the same sign and similar magnitude in three of the four predictor sets (Table 3). In the final set, the majority rule gave a small increase (+5% to +7%) and the any rule a small decrease (−5% to −8%); both are close to zero. Conclusions were therefore not sensitive to the threshold used to define a burned cell.

# 4. Discussion

[TODO]

<!-- Suggested structure:
4.1 Carbon at risk today: where fire and carbon overlap (Araucanía Andes, Biobío), plantations in the dry-forest class
4.2 Protected areas: lower share at risk, same loss per hectare; biosphere reserves
4.3 Projections: structural uncertainty from predictor choice; the Central Valley space-for-time artefact; robust southward shift
4.4 Implications for Chile's NDC and protected-area management (SBAP, Ley 21.600)
4.5 Limitations: 25-yr window, upper-bound loss, gHM fixed, weak southern fit, MODIS omission of small fires
-->

# 5. Conclusions

[TODO]

# Acknowledgements {.unnumbered}

[TODO]

# Author contributions {.unnumbered}

[TODO: CRediT statement. H.S.: conceptualisation, methodology, software, formal analysis, writing (original draft). R.P.: initial analysis pipeline (earlier version). D.C., P.A.M.: [TODO].]

# Data and code availability {.unnumbered}

All code, from data download to tables and figures, is available at <https://github.com/horaciosamaniego/fuego-carbono> [TODO: Zenodo DOI on release]. All input data are openly available from the sources in Table S1.

::: {#refs}
:::

\newpage

# Supplementary Information {.unnumbered}

## S1. Supplementary methods

### S1.1 Data sources and provenance

All inputs were downloaded with scripted, re-runnable steps (`R/00_get_*.R`), cropped at download to a common box (76–67°W, 48–27°S) and then masked to the study area. Each script records source URLs, access dates and checksums in a manifest file. Table S1 lists the sources and versions.

**Table S1.** Data sources.

| Dataset | Source | Version / period | Resolution | Licence | Access |
|-----------------------------------|--------------------------------------------------------|----------------------------------------------------------------------------------------------|--------------|--------------|------------|
| Burned area | MODIS MCD64A1 [@TODO_Giglio_2018] | Collection 6.1 (061), 2001–2025; tiles h11v11, h11v12, h12v11, h12v12, h12v13, h13v13 | 500 m, monthly | NASA open data | [TODO: date] |
| Bioclimatic variables, present | CHELSA [@karger_climatologies_2017; @TODO_Karger_2021] | V2.1, 1981–2010 | 30 arc-sec | [TODO] | [TODO] |
| Bioclimatic variables, future | CHELSA CMIP6 | 2041–2070; SSP3-7.0, SSP5-8.5; GFDL-ESM4, IPSL-CM6A-LR, MPI-ESM1-2-HR, MRI-ESM2-0, UKESM1-0-LL | 30 arc-sec | [TODO] | [TODO] |
| Human modification (gHM) | [@TODO_Theobald_2025]; Zenodo 10.5281/zenodo.16907328 | v3, 2020 change series, all threats | 300 m | CC BY 4.0 | [TODO] |
| Irrecoverable carbon and ecosystems | [@noon_mapping_2022]; Zenodo 10.5281/zenodo.17645053 | v2 dataset; 2024 irrecoverable-carbon layer; ecosystem layer v1a | ~300 m | CC BY-NC 4.0 | [TODO] |
| Protected areas | Ministerio del Medio Ambiente, "Líneas de Base Públicas" | [TODO: release] | Polygons | [TODO] | [TODO] |
| Administrative boundaries (comunas) | Biblioteca del Congreso Nacional | [TODO: release] | Polygons | [TODO] | [TODO] |

### S1.2 Burned-area processing and quality checks

Monthly burn-date layers were coded as burned (burn date > 0), unburned (0) or missing (negative fill and water codes). For each tile, a 500 m pixel was considered burned if it burned in any month of 2001–2025; tiles were then mosaicked and projected onto the CHELSA grid by area-weighted averaging, giving the burned fraction of each ~1 km cell. [TODO, D3: state whether the MCD64A1 QA layer was used.] The mosaic was checked for missing tiles and for discontinuities along tile edges (Figure S2): for each tile we tabulated valid and burned cells, and for each shared tile edge we compared 10 km strips on either side. [TODO: summarise the outcome of check_burned_area.R.]

### S1.3 Predictors and collinearity

Table S2 defines the 20 candidate predictors. Collinearity was assessed with Spearman correlations on 50,000 randomly sampled cells and summarised by hierarchical clustering (complete linkage on 1 − |r|; Figure S4). The four predictor sets are defined in the main text (Section 2.4).

<!-- generated by R/06_appendix.R: rerun and replace -->

**Table S2. Candidate predictors and the predictor sets that include them.**

|Variable |Description                                   |Units                               |Sets                              |
|:-------|:--------------------------------------------|:----------------------------------|:--------------------------------|
|bio1     |Annual mean temperature                       |°C                                  |full, reduced_alt                 |
|bio2     |Mean diurnal range                            |°C                                  |full, reduced, reduced_alt        |
|bio3     |Isothermality (bio2/bio7)                     |–                                   |full, reduced, reduced_alt        |
|bio4     |Temperature seasonality                       |SD × 100 [TODO: check CHELSA units] |full, reduced, reduced_alt, final |
|bio5     |Max. temperature of warmest month             |°C                                  |full, reduced, final              |
|bio6     |Min. temperature of coldest month             |°C                                  |full, reduced, reduced_alt, final |
|bio7     |Temperature annual range                      |°C                                  |full                              |
|bio8     |Mean temperature of wettest quarter           |°C                                  |full                              |
|bio9     |Mean temperature of driest quarter            |°C                                  |full                              |
|bio10    |Mean temperature of warmest quarter           |°C                                  |full                              |
|bio11    |Mean temperature of coldest quarter           |°C                                  |full                              |
|bio12    |Annual precipitation                          |mm                                  |full, reduced, reduced_alt        |
|bio13    |Precipitation of wettest month                |mm                                  |full                              |
|bio14    |Precipitation of driest month                 |mm                                  |full, reduced, final              |
|bio15    |Precipitation seasonality (CV)                |%                                   |full, reduced_alt                 |
|bio16    |Precipitation of wettest quarter              |mm                                  |full                              |
|bio17    |Precipitation of driest quarter               |mm                                  |full                              |
|bio18    |Precipitation of warmest quarter              |mm                                  |full                              |
|bio19    |Precipitation of coldest quarter              |mm                                  |full                              |
|gHM      |Global human modification (2020, all threats) |0–1                                 |full, reduced, reduced_alt, final |

### S1.4 Model tuning

For each predictor set and burn rule, tree complexity (3, 5) and learning rate (0.01, 0.005, 0.0025) were tuned with `gbm.step` on the spatial folds, with a bag fraction of 0.75. The selected setting had the lowest cross-validated deviance among those reaching at least 1,000 trees [@TODO_Elith_2008]. Table S3 gives the selected settings; the full tuning grids are in the workbook (sheet S3_tuning_grid).

<!-- generated by R/06_appendix.R: rerun and replace -->

**Table S3. Selected tuning settings and spatial cross-validation performance (mean ± SD across ten folds).**

|Set         |Rule     | Predictors| Tree complexity| Learning rate| Trees|AUC           |TSS           |
|:----------|:-------|---------:|--------------:|------------:|----:|:------------|:------------|
|full        |majority |         20|               5|         0.010|  1250|0.706 ± 0.088 |0.197 ± 0.159 |
|full        |any      |         20|               5|         0.005|  2800|0.717 ± 0.083 |0.209 ± 0.173 |
|reduced     |majority |          8|               5|         0.010|  1100|0.689 ± 0.091 |0.235 ± 0.156 |
|reduced     |any      |          8|               5|         0.010|  1600|0.709 ± 0.074 |0.243 ± 0.160 |
|reduced_alt |majority |          8|               5|         0.010|  1150|0.704 ± 0.079 |0.201 ± 0.146 |
|reduced_alt |any      |          8|               5|         0.010|  1450|0.716 ± 0.082 |0.232 ± 0.145 |
|final       |majority |          5|               5|         0.002|  1300|0.684 ± 0.100 |0.214 ± 0.150 |
|final       |any      |          5|               5|         0.005|  1200|0.692 ± 0.091 |0.250 ± 0.169 |

### S1.5 Spatial cross-validation

Training cells were assigned to ten spatially contiguous folds by k-means clustering of their coordinates (Figure S5). Per-fold AUC and TSS for every predictor set and rule are in the workbook (sheet S4_cv_by_fold). Table S4 summarises the mean latitude, prevalence and range of AUC across sets for each fold.

<!-- generated by R/06_appendix.R: rerun and replace -->

**Table S4. Spatial folds: mean latitude, share of burned training cells, and AUC range across the four predictor sets.**

| Fold|Mean latitude | Burned share (majority)|AUC range across sets (majority) |
|---:|:------------|----------------------:|:-------------------------------|
|    1|40.7°S        |                    0.09|0.55–0.60                        |
|    2|42.8°S        |                    0.10|0.59–0.64                        |
|    3|38.8°S        |                    0.44|0.50–0.65                        |
|    4|35.6°S        |                    0.27|0.73–0.77                        |
|    5|37.0°S        |                    0.45|0.71–0.75                        |
|    6|35.5°S        |                    0.77|0.77–0.81                        |
|    7|33.0°S        |                    0.40|0.63–0.71                        |
|    8|38.3°S        |                    0.72|0.75–0.78                        |
|    9|37.0°S        |                    0.79|0.66–0.70                        |
|   10|34.3°S        |                    0.55|0.79–0.80                        |

### S1.6 Prior correction

Training samples over-represent burned cells (50% under the majority rule and 55.2% under the any rule, against 8.5% and 17.5% of the study area). Under case-control sampling, this shifts the model's log-odds by a constant equal to the log of the ratio between the sample and population odds of burning, without changing the ranking of cells [@TODO_King_Zeng_2001]. Model outputs $p$ were therefore converted to probabilities $p^{*}$ with

$$
p^{*} = \frac{p\,r}{p\,r + 1 - p}, \qquad r = \frac{\pi / (1 - \pi)}{s / (1 - s)},
$$

where $\pi$ is the study-area prevalence and $s$ the share of burned cells in the training sample. Each GCM projection was corrected before ensemble averaging, because the correction is not linear in $p$.

### S1.7 Attribution of projected change

To identify the predictors driving projected change, each predictor in turn was replaced by its projected value (MPI-ESM1-2-HR, SSP5-8.5), with all others held at present values, and the change in mean corrected probability over the study area was recorded (full predictor set, majority rule). Because of interactions among predictors, the individual effects do not add up to the total change; they indicate which predictors the projection is sensitive to. [TODO: repeat for reduced_alt if it is the set shown in the main text.]

### S1.8 Irrecoverable carbon calculations

Expected losses were computed on the ~300 m grid of the carbon layer, with fire probabilities transferred by nearest-neighbour resampling, geodesic cell areas, and polygon summaries weighted by the fraction of each cell inside the polygon. Cells without mapped irrecoverable carbon were assigned zero. Protected areas stored as several features were merged into one unit, and totals by designation and for all protected areas were computed on the union of polygons, so that overlapping designations are not counted twice; marine designations were excluded. [TODO: describe the uncertainty layer and how it was propagated, once its content is confirmed.] [TODO: empirical cross-check against irrecoverable carbon in cells observed to burn in 2001–2025.]

### S1.9 Extrapolation

[TODO: report the share of future cells outside the range of the training data for each predictor (Section 3.5 diagnostics: at most 2.6% for the full set, MPI-ESM1-2-HR, SSP5-8.5), or a multivariate check such as MESS, for each predictor set.]

## S2. Supplementary results

### S2.1 Model performance and calibration

Calibration by 1° latitude band for every predictor set and rule is given in the workbook (sheet calibration_by_latitude), and the relative influence of every predictor in sheet relative_influence.

### S2.2 Sensitivity to the predictor set

Table S5 compares the four predictor sets: cross-validated performance, leading predictors, and study-area totals of irrecoverable carbon at risk at present and under both scenarios.

<!-- generated by R/06_appendix.R: rerun and replace -->

**Table S5. Comparison of predictor sets: performance, leading predictors and irrecoverable carbon at risk over the study area.**

|Set         |Rule     | Predictors|AUC           |Top predictors    | gHM (%)| Stock (Tg C)| Expected loss, present (Tg C)| Share at risk (%)| Change in loss, SSP3-7.0 (%)| Change in loss, SSP5-8.5 (%)|
|:----------|:-------|---------:|:------------|:----------------|------:|-----------:|----------------------------:|----------------:|---------------------------:|---------------------------:|
|full        |majority |         20|0.706 ± 0.088 |bio5, bio3, bio15 |     5.0|        436.5|                         18.71|               4.3|                          -18|                          -31|
|full        |any      |         20|0.717 ± 0.083 |bio3, bio15, bio5 |     3.9|        436.5|                         37.98|               8.7|                          -16|                          -32|
|reduced     |majority |          8|0.689 ± 0.091 |bio5, bio3, bio4  |     7.5|        436.5|                         18.93|               4.3|                           13|                            0|
|reduced     |any      |          8|0.710 ± 0.074 |bio3, bio5, bio4  |     6.6|        436.5|                         38.42|               8.8|                            8|                           -6|
|reduced_alt |majority |          8|0.704 ± 0.079 |bio3, bio15, bio4 |     5.6|        436.5|                         18.61|               4.3|                          -24|                          -40|
|reduced_alt |any      |          8|0.716 ± 0.082 |bio3, bio15, bio4 |     4.7|        436.5|                         37.85|               8.7|                          -17|                          -35|
|final       |majority |          5|0.684 ± 0.100 |bio5, bio4, bio14 |     9.0|        436.5|                         20.22|               4.6|                           26|                           27|
|final       |any      |          5|0.692 ± 0.091 |bio5, bio4, bio14 |     8.7|        436.5|                         41.40|               9.5|                           17|                           18|

### S2.3 Change by latitude band

The change in mean fire probability by latitude band, predictor set and scenario (Figure 4e) is tabulated in the workbook (sheet change_by_band_majority), in percentage points and percent.

## S3. Irrecoverable carbon at risk: full tables

Tables S6–S10 give irrecoverable carbon stocks and expected losses for every region, protected-area designation, ecosystem, protected-area unit and comuna in the study area. The short tables (S6–S8) are shown below for the reduced_alt set and the majority rule; all tables, for all predictor sets and both rules, are in the workbook (sheets S6_regions to S10_comunas).

**Columns** (all tables):

| Column | Meaning | Units |
|-------------------|---------------------------------------------------------------------------------------------------------------------------------|--------------------------|
| Area | Area of the unit inside the study area | ha |
| Stock | Irrecoverable carbon stock | Mg C |
| Density | Stock / Area | Mg C ha^−1^ |
| P (25 yr) | Area-weighted mean probability of burning at least once in ~25 years | 0–1 |
| P (annual) | Annual equivalent, assuming a constant annual hazard | 0–1 |
| Expected loss | Sum over cells of P × irrecoverable carbon; an upper bound, assuming fire removes the irrecoverable carbon it reaches | Mg C over ~25 years |
| Loss per ha | Expected loss / Area | Mg C ha^−1^ over ~25 years |
| Share at risk | Expected loss / Stock | 0–1 |
| SSP3-7.0, SSP5-8.5 | Ensemble-mean expected loss in 2041–2070, its range across the five GCMs, and the change relative to the present | Mg C; % |
| Uncertainty columns | Stock and expected loss computed with the uncertainty layer of Noon et al. [TODO: confirm what it represents before interpreting] | Mg C |

Future columns describe a climate-only scenario: human modification is held at its 2020 value. Estimates south of 39°S carry larger error, because the models are least well calibrated there (Figure 2d).

<!-- generated by R/06_appendix.R: rerun and replace -->

**Table S6. Regions, inside and outside protected areas, and the study area.**

|name                                              | Area (km²)| Stock (Tg C)| Density (Mg C/ha)| P (25 yr)| Expected loss (Tg C)| Share at risk (%)| Δ loss SSP3-7.0 (%)| Δ loss SSP5-8.5 (%)|
|:------------------------------------------------|---------:|-----------:|----------------:|--------:|-------------------:|----------------:|------------------:|------------------:|
|Study area                                        |     214900|       436.50|              20.3|     0.078|               18.610|               4.3|                 -24|                 -40|
|Outside protected areas                           |     187200|       336.20|              18.0|     0.085|               16.220|               4.8|                 -26|                 -43|
|Región de La Araucanía                            |      31800|        71.57|              22.5|     0.127|                5.790|               8.1|                 -11|                 -27|
|Región del Bío-Bío                                |      23980|        50.59|              21.1|     0.121|                4.209|               8.3|                 -45|                 -57|
|Región del Maule                                  |      30310|        24.50|               8.1|     0.099|                2.726|              11.1|                 -55|                 -68|
|Inside protected areas (excl. biosphere reserves) |      27720|       100.30|              36.2|     0.033|                2.394|               2.4|                 -13|                 -20|
|Región de Los Lagos                               |      48310|       196.30|              40.6|     0.009|                1.568|               0.8|                  21|                   7|
|Región de Ñuble                                   |      13090|        16.28|              12.4|     0.157|                1.495|               9.2|                 -51|                 -65|
|Región de Los Ríos                                |      18220|        63.38|              34.8|     0.015|                0.874|               1.4|                 149|                  73|
|Región del Libertador Bernardo O'Higgins          |      16350|         5.24|               3.2|     0.108|                0.856|              16.3|                 -69|                 -75|
|Región de Valparaíso                              |      15960|         4.44|               2.8|     0.084|                0.655|              14.8|                 -73|                 -75|
|Región Metropolitana de Santiago                  |      15390|         3.12|               2.0|     0.059|                0.422|              13.5|                 -63|                 -65|

Reduced_alt set, majority rule. Expected loss over ~25 years, an upper bound; future changes describe a climate-only scenario. All sets and rules: workbook.

<!-- generated by R/06_appendix.R: rerun and replace -->

**Table S7. Protected-area designations (union of each designation's units).**

|designacio                         | n_units| Area (km²)| Stock (Tg C)| Density (Mg C/ha)| P (25 yr)| Expected loss (Tg C)| Share at risk (%)| Δ loss SSP3-7.0 (%)| Δ loss SSP5-8.5 (%)|
|:---------------------------------|------:|---------:|-----------:|----------------:|--------:|-------------------:|----------------:|------------------:|------------------:|
|Reserva de la Biófera              |       4|      41030|       183.60|              44.7|     0.039|                5.022|               2.7|                 -16|                 -23|
|Parque Nacional                    |      20|      15150|        68.66|              45.3|     0.020|                1.118|               1.6|                  -1|                  -7|
|Conservación Privada y Comunitaria |     216|       7758|        30.27|              39.0|     0.039|                0.728|               2.4|                   5|                 -13|
|Reserva Forestal                   |      12|       2977|        11.28|              37.9|     0.057|                0.618|               5.5|                 -55|                 -51|
|Santuario de la Naturaleza         |      69|       5648|        16.40|              29.0|     0.026|                0.328|               2.0|                 -18|                 -28|
|Paisaje de Conservación            |       2|        994|         1.26|              12.7|     0.119|                0.118|               9.4|                 -29|                 -48|
|Reserva Nacional                   |      15|       1156|         2.78|              24.0|     0.032|                0.076|               2.7|                 -17|                 -25|
|Bien Nacional Protegido            |      15|        473|         0.85|              17.9|     0.011|                0.007|               0.8|                  77|                  58|
|Monumento Natural                  |       6|         33|         0.02|               5.0|     0.020|                0.001|               6.6|                 -27|                 -40|

Reduced_alt set, majority rule. Expected loss over ~25 years, an upper bound; future changes describe a climate-only scenario. All sets and rules: workbook.

<!-- generated by R/06_appendix.R: rerun and replace -->

**Table S8. Ecosystems [TODO: names from the dataset's legend].**

| ecosystem_code| Area (km²)| Stock (Tg C)| Density (Mg C/ha)| P (25 yr)| Expected loss (Tg C)| Share at risk (%)| Δ loss SSP3-7.0 (%)| Δ loss SSP5-8.5 (%)|
|-------------:|---------:|-----------:|----------------:|--------:|-------------------:|----------------:|------------------:|------------------:|
|             21|      37650|        98.78|              26.2|     0.156|                9.436|               9.6|                 -35|                 -52|
|             25|      51580|        22.38|               4.3|     0.128|                3.118|              13.9|                 -63|                 -72|
|             12|      50160|       210.90|              42.0|     0.017|                2.545|               1.2|                  66|                  35|
|             24|       7138|        22.95|              32.1|     0.061|                1.445|               6.3|                 -37|                 -40|
|             26|      13530|        17.00|              12.6|     0.034|                1.287|               7.6|                 -43|                 -45|
|             15|       9052|        25.01|              27.6|     0.020|                0.290|               1.2|                  57|                  17|
|              0|      40250|         5.52|               1.4|     0.057|                0.204|               3.7|                 -15|                 -45|
|             14|       4348|        27.28|              62.7|     0.009|                0.198|               0.7|                  20|                  20|
|             16|       1098|         6.19|              56.4|     0.013|                0.057|               0.9|                  26|                  18|
|             27|         15|         0.17|             113.5|     0.163|                0.025|              14.3|                 -75|                 -78|
|             11|         53|         0.33|              62.1|     0.031|                0.010|               3.1|                  31|                   4|
|             17|          1|         0.00|              38.9|     0.019|                0.000|               1.5|                  19|                   8|

Reduced_alt set, majority rule. Expected loss over ~25 years, an upper bound; future changes describe a climate-only scenario. All sets and rules: workbook.

**Table S9.** Protected-area units (workbook, sheet S9_pa_units).

**Table S10.** Comunas (workbook, sheet S10_comunas).

## S4. Supplementary figures

**Figure S1.** Analytical workflow: data (burned area, climate, human modification, irrecoverable carbon, protected areas, boundaries) → boosted regression trees with spatial cross-validation, for four predictor sets and two fire definitions → prior correction → present-day and 2041–2070 projections → expected loss of irrecoverable carbon, aggregated by region, comuna, ecosystem and protected area. [TODO: draw.]

**Figure S2.** Quality check of the burned-area mosaic: 500 m pixels burned at least once in 2001–2025, with the six MODIS tiles outlined and the study area. [From check_burned_area.R.]

**Figure S3.** Predictors of the reduced_alt set and irrecoverable carbon uncertainty across the study area. [TODO: code.]

**Figure S4.** Hierarchical clustering of the 20 candidate predictors (distance 1 − |Spearman r|), with the |r| = 0.8 and 0.7 thresholds. [TODO: code.]

**Figure S5.** Spatial cross-validation folds and per-fold AUC by fold latitude, for the four predictor sets. [TODO: code.]

**Figure S6.** Present-day probability of burning at least once in 25 years for the four predictor sets. [TODO: code.]

**Figure S7.** Projected change in fire probability for each of the five GCMs (reduced_alt set, both scenarios). [TODO: code.]

**Figure S8.** Mechanism of the projected decline in central Chile: partial dependence on annual mean temperature (bio1) and mean temperature of the driest quarter (bio9) with present and future distributions, and burned share of cells above and below 20 °C by latitude band. [TODO: code.]

**Figure S9.** As Figures 2–5, for the any rule. [TODO: code.]

**Figure S10.** Uncertainty of irrecoverable carbon and of expected loss. [TODO: code, once the uncertainty layer is understood.]
