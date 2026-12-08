# run_all.R --------------------------------------------------------------------
# Reproduces every result from the raw replication data.
# Run from the project root:  Rscript run_all.R
# Runtime: about 5-15 minutes (the threshold bootstrap is the slow step;
# set options(boot_reps = 49) first for a quick check).

source("R/00_setup.R")           # packages, folders, raw-data download
source("R/01_clean.R")           # balanced ultra-poor panel, waves 1-3
source("R/02_did.R")             # DiD with household + wave FE
source("R/03_poverty_trap.R")    # asset-threshold estimation + bootstrap
source("R/04_tables_figures.R")  # Table 1, Figure 1 -> output/
source("R/05_confidence_intervals.R")  # Table 2: 90/95/99% CIs -> output/
source("R/06_dashboard_data.R")  # dashboard data -> docs/data.js (GitHub Pages)

writeLines(capture.output(sessionInfo()), "output/sessionInfo.txt")
