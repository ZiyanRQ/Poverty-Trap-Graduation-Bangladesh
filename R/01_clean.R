# 01_clean.R -------------------------------------------------------------------
# Build the analysis panel: targeted ultra-poor (stup == 1), waves 1-3
# (2007 baseline, 2009, 2011), balanced over the three waves.
# Control branches were treated only after the 2011 survey, so waves 1-3 give a
# clean randomised comparison (20 treatment vs 20 control BRAC branches).

raw <- read_dta(RAW_FILE) |> zap_labels()

# Asset stock used for the poverty-trap analysis, following the authors'
# 1.data_creation.do:
#   k  = productive assets in '000 BDT; for treated ultra-poor households the
#        baseline (2007) value adds the asset transfer, valued at the branch
#        median cow price (Pcows_no), i.e. k1 is the post-transfer stock.
#   k_trim drops percentile groups 99-100 (as coded by the authors with
#        xtile, nq(100)) within wealth class (sclass) x wave on the full sample.
raw <- raw |>
  mutate(k = pAssets / 1000 +
           ifelse(survey_wave == 1 & treat == 1 & stup == 1, Pcows_no / 1000, 0)) |>
  group_by(sclass, survey_wave) |>
  mutate(k_trim = ifelse(ntile(k, 100) >= 99, NA, k)) |>
  ungroup()

vars <- c("hhid5", "survey_wave", "branchid", "treat", "pAssets", "k", "k_trim",
          "Pcows_no", "pce_total", "pce_food", "livestock_value",
          "total_income_resp", "savings", "total_hours_work", "resp_age",
          "resp_educ_years", "head_gender", "hhsize_adult_eq",
          "land_own_total_size")

panel <- raw |>
  filter(stup == 1, survey_wave %in% 1:3) |>
  select(all_of(vars)) |>
  group_by(hhid5) |>
  filter(n_distinct(survey_wave) == 3) |>
  ungroup() |>
  mutate(year = c(`1` = 2007, `2` = 2009, `3` = 2011)[as.character(survey_wave)],
         post2009 = as.integer(survey_wave == 2),
         post2011 = as.integer(survey_wave == 3),
         treat_post = treat * as.integer(survey_wave >= 2))

# Flag households with consumption observed in all three waves
panel <- panel |>
  group_by(hhid5) |>
  mutate(cons_balanced = all(!is.na(pce_total))) |>
  ungroup()

stopifnot(!anyDuplicated(panel[c("hhid5", "survey_wave")]))
cat("Balanced panel (w1-3):", n_distinct(panel$hhid5), "households;",
    n_distinct(panel$hhid5[panel$cons_balanced]), "with consumption in all waves\n")
cat("Treatment hh:", n_distinct(panel$hhid5[panel$treat == 1]),
    "| Control hh:", n_distinct(panel$hhid5[panel$treat == 0]),
    "| Branches:", n_distinct(panel$branchid), "\n")

saveRDS(panel, "data/derived/panel_w1to3.rds")
