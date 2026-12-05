# 00_setup.R -------------------------------------------------------------------
# Packages, paths and raw-data download.
# Raw data: Balboni, Bandiera, Burgess, Ghatak & Heil (2022) replication files,
# Harvard Dataverse, doi:10.7910/DVN/PPMEIR (file PovertyTraps_replication_data).

pkgs <- c("haven", "dplyr", "tidyr", "fixest", "modelsummary", "ggplot2",
          "patchwork", "scales")
missing <- pkgs[!pkgs %in% rownames(installed.packages())]
if (length(missing)) install.packages(missing, repos = "https://cloud.r-project.org")
invisible(lapply(pkgs, function(p) suppressPackageStartupMessages(library(p, character.only = TRUE))))

dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)
dir.create("data/derived", recursive = TRUE, showWarnings = FALSE)
dir.create("output", showWarnings = FALSE)

RAW_FILE <- "data/raw/PovertyTraps_replication_data.dta"
# Dataverse file id 5375876; format=original returns the Stata .dta (~38 MB)
RAW_URL  <- "https://dataverse.harvard.edu/api/access/datafile/5375876?format=original"

if (!file.exists(RAW_FILE)) {
  message("Downloading raw data from Harvard Dataverse (~38 MB) ...")
  options(timeout = max(600, getOption("timeout")))
  download.file(RAW_URL, RAW_FILE, mode = "wb")
}

# Exchange rate used by Balboni et al. to express BDT in USD PPP (2007)
BDT_PER_USD_PPP <- 18.46
