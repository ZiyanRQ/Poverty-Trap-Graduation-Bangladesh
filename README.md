# Poverty-trap threshold in BRAC's ultra-poor graduation programme, Bangladesh

Replication and extension of Balboni et al. (2022): testing for a poverty-trap asset threshold in BRAC's ultra-poor graduation programme, Bangladesh, using a 3-wave household panel (DiD with household FE + asset-dynamics estimation) in R.

## Data

The analysis uses the public replication data for Balboni, Bandiera, Burgess, Ghatak and Heil (2022). The raw file is **not** committed to this repository: `R/00_setup.R` downloads it from Harvard Dataverse (≈38 MB) on first run and saves it to `data/raw/`.

- **Source file:** `PovertyTraps_replication_data` (Stata format, Dataverse file id 5375876)
- **Sample:** households targeted as ultra-poor (`stup == 1`), survey waves 1–3 (2007 baseline, 2009, 2011), balanced over the three waves: **6,273 households** (3,586 treatment, 2,687 control) in 40 BRAC branches; **5,216** have consumption in all three waves.
- **Design:** treatment was randomised across branches (20 treatment, 20 control). Control branches were treated after the 2011 survey, so waves 1–3 give a clean experimental comparison.

**Please cite the data and paper:**

> Balboni, C., Bandiera, O., Burgess, R., Ghatak, M. and Heil, A. (2021). *Replication Data for: "Why Do People Stay Poor?"* Harvard Dataverse, V1. https://doi.org/10.7910/DVN/PPMEIR

> Balboni, C., Bandiera, O., Burgess, R., Ghatak, M. and Heil, A. (2022). Why Do People Stay Poor? *Quarterly Journal of Economics*, 137(2), 785–844. https://doi.org/10.1093/qje/qjab045

## How to reproduce

You need R ≥ 4.3. From the project root, run:

```
Rscript run_all.R
```

This installs any missing packages, downloads the data, and writes every table and figure to `output/`. It takes about 2–5 minutes; the branch-clustered bootstrap (499 draws) is the slow step. For a quick check, set `options(boot_reps = 49)` first.

| Script | What it does |
|---|---|
| `R/00_setup.R` | Loads packages, creates folders, downloads the raw data |
| `R/01_clean.R` | Builds the balanced ultra-poor panel and the asset stock used in the threshold analysis |
| `R/02_did.R` | Runs the DiD with household and wave FE (SEs clustered by branch) and the baseline balance checks |
| `R/03_poverty_trap.R` | Estimates the asset transition equation and the threshold, with a branch-clustered bootstrap |
| `R/04_tables_figures.R` | Writes Table 1 and Figure 1 |
| `R/05_confidence_intervals.R` | Writes Table 2: DiD and threshold intervals at 90/95/99% |

## Methods

**1. Difference-in-differences.** For each outcome, we estimate

$$y_{it} = \alpha_i + \lambda_t + \beta_{09}\,(T_i \times 2009_t) + \beta_{11}\,(T_i \times 2011_t) + \varepsilon_{it}$$

with household fixed effects α_i and wave fixed effects λ_t. Standard errors are clustered by branch (40 clusters). The outcomes are productive assets, livestock value, per-capita consumption, respondent income and cash savings. Values are nominal BDT per year, winsorised at the 99th percentile within each wave.

**2. Poverty-trap threshold.**

- **(A) Replication of Balboni et al., Fig. 4a.** This is a kernel regression of log assets in 2011 on log post-transfer assets in 2007 (baseline assets plus the transferred cow, valued at the branch median price). It uses treated households, Stata-equivalent Epanechnikov kernel and the authors' bandwidth of 0.062. The threshold is the point where the fitted curve crosses the 45° line from below: households below it lose assets, and households above it accumulate. The asset construction and trimming follow the authors' `1.data_creation.do`.
- **(B) Extension.** This looks at one-period dynamics: the change in log assets from 2009 to 2011 against log assets in 2009. It uses a binned scatter (20 bins) plus a local-linear fit. A threshold would show up as an upward zero crossing.
- **Uncertainty.** We get 95% CIs for the threshold from a 499-draw bootstrap that resamples branches.

## Key results

**Treatment effects (Table 1).** Coefficients are in BDT, with the baseline control mean in brackets.

| Outcome | 2009 | 2011 |
|---|---|---|
| Productive assets [3,871] | +12,003*** | +16,939*** |
| Livestock value [793] | +10,894*** | +11,731*** |
| Consumption p.c. [11,277] | +706 (n.s.) | +1,268*** (+11%) |
| Respondent income [5,265] | +1,292** | +1,822*** (+35%) |
| Cash savings [125] | +1,075*** | +1,043*** |

**Threshold.**

| Specification | Threshold | 95% CI (bootstrap) | Share of treated below |
|---|---|---|---|
| (A) 2007 → 2011 transition | **9,555 BDT ≈ USD 518 PPP** | 8,680 – 10,820 BDT | 41.5% |
| (B) 2009 → 2011 one-period | no upward crossing | — | — |

What the threshold results show:

- **(A) replicates the S-shaped transition and the unstable steady state** of the original paper.
- **The threshold is sensitive to the bandwidth.** It moves little for bandwidths of 0.04–0.10 (9,500–10,200 BDT) but disappears at 0.15 or above (`output/threshold_bandwidth_sensitivity.csv`). About 14% of bootstrap draws find no crossing.
- **(B) shows convergence, not a trap.** Once the transfer is absorbed, asset changes from 2009 to 2011 fall steadily with the starting level, with a single *stable* point at about USD 286 PPP. Mean reversion from measurement error in assets would push in this direction, so (B) is a weak test against a trap rather than evidence against one.
- **Conclusions across confidence levels (Table 2).** Every effect in 2011 excludes zero even at 99%. The 2009 consumption effect is not significant at any level (p = 0.14). The 2009 income effect is significant at 95% but not at 99% (p = 0.026). The threshold interval is 8,760–10,456 BDT at 90%, 8,679–10,818 BDT at 95% and 8,607–13,850 BDT at 99%. In 72 of 499 bootstrap draws (14.4%) no threshold is found at all, and the 2009→2011 specification finds one in only about 5% of draws.
- **Baseline balance is imperfect.** Treated households have younger respondents and more male heads (`output/tableA1_baseline_balance.csv`). The household fixed effects absorb these time-invariant differences.

## Output

- `output/table1_did.{html,tex,md}` contains Table 1, the DiD estimates.
- `output/table2_confidence_levels.{html,tex,md}` contains Table 2, with 90/95/99% CIs and p-values. The raw numbers are in `table2a_*.csv` and `table2b_*.csv`.
- `output/figure1_asset_threshold.{png,pdf}` contains Figure 1, with panel (A) for the transition equation and threshold and panel (B) for one-period dynamics.
- `output/threshold_estimates.csv` and `output/threshold_bandwidth_sensitivity.csv` contain the threshold estimates and the bandwidth checks.
- `output/tableA1_baseline_balance.csv` contains the baseline randomisation balance.

## Repository layout

```
├── R/              analysis scripts (run in order via run_all.R)
├── data/raw/       raw Dataverse file (downloaded, git-ignored)
├── data/derived/   intermediate .rds files (rebuilt, git-ignored)
├── output/         tables and figures
└── run_all.R
```
