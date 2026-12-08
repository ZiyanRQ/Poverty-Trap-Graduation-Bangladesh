<div align="center">

# Poverty-Trap Graduation: Bangladesh

**Did a one-off asset transfer push ultra-poor households past a poverty trap?**

A replication and extension of Balboni et al. (2022), testing whether BRAC's
ultra-poor graduation programme pushes households past a poverty-trap asset
threshold. It turns a three-wave household panel into a reproducible R pipeline
for treatment-effect estimation, asset-dynamics analysis and robustness testing.

[![R](https://img.shields.io/badge/R-4.5-276DC3?logo=r&logoColor=white)](https://www.r-project.org/)
[![fixest](https://img.shields.io/badge/Econometrics-fixest-14243A)](https://lrberge.github.io/fixest/)
[![modelsummary](https://img.shields.io/badge/Tables-modelsummary-1B9E6B)](https://modelsummary.com/)
[![ggplot2](https://img.shields.io/badge/Figures-ggplot2-2F6FB5)](https://ggplot2.tidyverse.org/)
[![renv](https://img.shields.io/badge/Reproducible-renv-8993be)](https://rstudio.github.io/renv/)
[![Data](https://img.shields.io/badge/Data-Harvard%20Dataverse-A51C30)](https://doi.org/10.7910/DVN/PPMEIR)
[![run-analysis](https://github.com/ZiyanRQ/Poverty-Trap-Graduation-Bangladesh/actions/workflows/run-analysis.yml/badge.svg)](https://github.com/ZiyanRQ/Poverty-Trap-Graduation-Bangladesh/actions/workflows/run-analysis.yml)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

### [▶ Open the live results dashboard](https://ziyanrq.github.io/Poverty-Trap-Graduation-Bangladesh/)

<sub>Interactive charts with a 90/95/99% confidence switch, plus Tables 1, 2 and A1.
<br>Rebuilt from the pipeline by <code>Rscript run_all.R</code>; the source is in <a href="docs/">docs/</a>.</sub>

[Analytical approach](#analytical-approach) · [Results](#results) · [Robustness](#robustness) · [Dashboard](#results-dashboard) · [Run locally](#run-locally)

</div>

![Figure 1: asset transition and one-period asset dynamics](output/figure1_asset_threshold.png)

<div align="center">
<sub>Panel A recovers the S-shaped asset transition and the threshold; Panel B tests
whether the divergence persists after the programme, 2009 to 2011.</sub>
</div>

---

## What it does

The question is not simply "did the transfer help?". A one-off asset transfer only breaks a poverty trap if a capital threshold exists, the transfer clears it, and the asset is kept. This project tests each condition directly rather than relying on an average treatment effect.

| Stage | What it provides |
|---|---|
| Data cleaning | Builds a balanced panel of 6,273 ultra-poor households across 40 BRAC branches (2007, 2009, 2011). |
| Treatment effects | Difference-in-differences with household and wave fixed effects, branch-clustered SEs. |
| Threshold test | Kernel regression of 2011 on 2007 assets; finds where the curve crosses the 45° line. |
| Robustness | Bandwidth sensitivity, 499 branch-clustered bootstrap draws, and 2009–2011 dynamics. |
| Confidence levels | 90/95/99% intervals for every key estimate ([Table 2](output/table2_confidence_levels.md)). |

## The programme

BRAC's **Targeting the Ultra-Poor (TUP)** programme gives ultra-poor women a one-off productive asset, usually livestock, together with a consumption stipend and two years of coaching. Treatment was randomised across 40 branches, so the design supports causal inference, with uncertainty assessed at branch level.

## Analytical approach

**1. Average effects (DiD)**

    y_it = α_i + λ_t + β₁(Treat × 2009) + β₂(Treat × 2011) + ε_it

This is estimated with `fixest::feols`, clustered by `branchid`, on productive assets, livestock, consumption, income and savings.

**2. Poverty-trap test**

A trap implies an S-shaped transition with an **unstable** crossing of the 45° line. Households below the crossing run their assets down, and households above it accumulate. The threshold is the point where the kernel-smoothed curve crosses the 45° line from below.

**3. Extensions**

- Bandwidth sensitivity, from 0.04 to 0.25
- A branch-clustered bootstrap (499 draws) of the threshold location
- 2009→2011 dynamics, to test whether divergence persists after the programme

## Results

Full estimates are in [Table 1](output/table1_did.md).

| Outcome (2011) | Effect | Control baseline |
|---|---|---|
| Productive assets | +16,939 BDT*** | 3,871 |
| Livestock value | +11,731 BDT*** | 793 |
| Consumption p.c. | +1,268 BDT*** (~11%) | 11,277 |
| Respondent income | +1,822 BDT*** (~35%) | 5,265 |
| Cash savings | +1,043 BDT*** | 125 |

Consumption is not yet significant in 2009, which suggests that households build assets first and raise consumption later.

**Threshold:** about **9,555 BDT (≈ USD 518 PPP)**, with a 95% CI of 8,679–10,818. 41% of treated households start below it.

## Robustness

| Check | Finding |
|---|---|
| Bandwidth | The threshold exists for bandwidths of 0.04–0.10 and disappears at 0.15 or above. |
| Bootstrap | 14% of draws (72/499) find no threshold. |
| 99% CI | The upper bound widens to 13,850 BDT. |
| 2009→2011 | There is a single stable point (~USD 286), so the dynamics show convergence rather than a trap. |

The S-curve replicates, but it is **fragile**. The evidence is consistent with a threshold without being conclusive, which partly supports Kraay and McKenzie's (2014) scepticism.

## Results dashboard

The **[results dashboard](https://ziyanrq.github.io/Poverty-Trap-Graduation-Bangladesh/)** presents the findings in interactive form. It has:

- Treatment-effect charts with a 90/95/99% confidence switch
- The S-curve with the threshold band
- The bootstrap distribution and the bandwidth sensitivity check
- The 2009→2011 dynamics
- Formatted Tables 1, 2 and A1

The site is static and lives in `docs/`. Its numbers come from `docs/data.js`, which `R/06_dashboard_data.R` writes when you run the pipeline, so rerunning `run_all.R` refreshes the dashboard. It is served by GitHub Pages from the `main` branch's `/docs` folder.

## Run locally

Requires R 4.5. From the project root, run:

    Rscript -e "install.packages('renv'); renv::restore()"
    Rscript run_all.R

`renv::restore()` installs the exact package versions pinned in `renv.lock`; you only need it once. `run_all.R` then runs the full pipeline in about 3 minutes. The raw data is gitignored and is downloaded from Harvard Dataverse on the first run. The bootstrap seed is fixed, so the results reproduce exactly. The GitHub Action above reruns the whole pipeline on every push.

## Project structure

    R/00_setup.R                 Packages, folders, raw-data download
    R/01_clean.R                 Balanced panel construction
    R/02_did.R                   DiD with household + wave FE
    R/03_poverty_trap.R          Kernel threshold + bootstrap
    R/04_tables_figures.R        Table 1, Figure 1
    R/05_confidence_intervals.R  Table 2 (90/95/99% CIs)
    R/06_dashboard_data.R        Exports dashboard data to docs/data.js
    docs/                        GitHub Pages results dashboard
    run_all.R                    Runs everything in order
    renv.lock                    Pinned package versions
    data/                        Raw and derived data (gitignored)
    output/                      Tables (.html/.md/.tex/.csv) and figures

## Data and citation

The data is not redistributed here. It stays under its Dataverse terms of use; see [LICENSE](LICENSE). To cite this repository, use GitHub's "Cite this repository" button, which reads `CITATION.cff`.

Balboni, C., Bandiera, O., Burgess, R., Ghatak, M. and Heil, A. (2021). *Replication data for: "Why do people stay poor?"* Harvard Dataverse. https://doi.org/10.7910/DVN/PPMEIR

Balboni, C., Bandiera, O., Burgess, R., Ghatak, M. and Heil, A. (2022). Why do people stay poor? *Quarterly Journal of Economics*, 137(2), 785–844. https://doi.org/10.1093/qje/qjab045

## Limitations

The panel has only three waves (to 2011), so this tests the medium-term pattern rather than the paper's longer-run findings. Values are nominal BDT. Mean reversion from measurement error may explain part of the 2009–2011 convergence.

## License

The code is MIT-licensed; see [LICENSE](LICENSE). The data remains under the original authors' Dataverse terms.
