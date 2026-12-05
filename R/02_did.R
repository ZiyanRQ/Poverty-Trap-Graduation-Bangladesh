# 02_did.R ---------------------------------------------------------------------
# Difference-in-differences with household and wave fixed effects:
#   y_it = a_i + l_t + b_09 * (treat x 2009) + b_11 * (treat x 2011) + e_it
# SEs clustered by BRAC branch (the unit of randomisation, 40 clusters).
# Outcomes are winsorised at the 99th percentile within wave to limit the
# influence of extreme values; all money values are nominal BDT per year.

panel <- readRDS("data/derived/panel_w1to3.rds")

winsor99 <- function(x) pmin(x, quantile(x, 0.99, na.rm = TRUE))

outcomes <- c(
  pAssets           = "Productive assets",
  livestock_value   = "Livestock value",
  pce_total         = "Consumption p.c.",
  total_income_resp = "Respondent income",
  savings           = "Cash savings"
)

did_data <- panel |>
  group_by(survey_wave) |>
  mutate(across(all_of(names(outcomes)), winsor99)) |>
  ungroup() |>
  mutate(treat_2009 = treat * post2009,
         treat_2011 = treat * post2011)

fit_did <- function(y) {
  d <- did_data
  if (y %in% c("pce_total")) d <- filter(d, cons_balanced)   # balanced consumption sample
  feols(as.formula(paste(y, "~ treat_2009 + treat_2011 | hhid5 + survey_wave")),
        data = d, cluster = ~branchid)
}

did_models <- setNames(lapply(names(outcomes), fit_did), outcomes)

# Baseline control means (for scaling effects)
base_means <- sapply(names(outcomes), function(y) {
  d <- filter(did_data, survey_wave == 1, treat == 0)
  if (y == "pce_total") d <- filter(d, cons_balanced)
  mean(d[[y]], na.rm = TRUE)
})
names(base_means) <- outcomes

# Pooled single-coefficient DiD (robustness)
did_pooled <- setNames(lapply(names(outcomes), function(y) {
  d <- did_data
  if (y == "pce_total") d <- filter(d, cons_balanced)
  feols(as.formula(paste(y, "~ treat_post | hhid5 + survey_wave")),
        data = d, cluster = ~branchid)
}), outcomes)

# Pre-treatment balance at baseline (randomisation check), branch-clustered
balance_vars <- c(pAssets = "Productive assets", pce_total = "Consumption p.c.",
                  total_income_resp = "Respondent income", savings = "Cash savings",
                  resp_age = "Respondent age", resp_educ_years = "Respondent schooling (yrs)",
                  head_gender = "Male head", hhsize_adult_eq = "HH size (adult eq.)",
                  land_own_total_size = "Land owned")
balance <- do.call(rbind, lapply(names(balance_vars), function(v) {
  d <- filter(panel, survey_wave == 1)
  m <- feols(as.formula(paste(v, "~ treat")), data = d, cluster = ~branchid)
  data.frame(Variable = balance_vars[[v]],
             Control = mean(d[[v]][d$treat == 0], na.rm = TRUE),
             Treatment = mean(d[[v]][d$treat == 1], na.rm = TRUE),
             Difference = coef(m)[["treat"]],
             p_value = fixest::pvalue(m)[["treat"]])
}))

saveRDS(list(did = did_models, pooled = did_pooled, base_means = base_means,
             balance = balance),
        "data/derived/did_results.rds")

etable(did_models, digits = 3)
print(balance, digits = 3)
