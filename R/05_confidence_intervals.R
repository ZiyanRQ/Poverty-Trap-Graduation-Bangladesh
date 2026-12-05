# 05_confidence_intervals.R ----------------------------------------------------
# Table 2: how conclusions change across confidence levels (90 / 95 / 99%).
#  Panel A - DiD effects by outcome and wave: branch-clustered CIs
#            (t distribution with G - 1 = 39 df, fixest default) and p-values.
#  Panel B - Asset threshold: percentile intervals from the 499-draw
#            branch-clustered bootstrap, plus the share of draws in which no
#            threshold (upward 45-degree crossing) is found.

did  <- readRDS("data/derived/did_results.rds")
trap <- readRDS("data/derived/trap_results.rds")

levels_ci <- c(0.90, 0.95, 0.99)
fmt_int <- function(x) formatC(x, format = "f", digits = 0, big.mark = ",")

# ---- Panel A: DiD --------------------------------------------------------------
ci_did <- do.call(rbind, lapply(names(did$did), function(out) {
  m <- did$did[[out]]
  do.call(rbind, lapply(c(treat_2009 = "2009", treat_2011 = "2011"), function(wave) {
    term <- paste0("treat_", wave)
    row <- data.frame(Outcome = out, Wave = wave,
                      Estimate = coef(m)[[term]], SE = se(m)[[term]],
                      p_value = fixest::pvalue(m)[[term]])
    for (lv in levels_ci) {
      ci <- confint(m, parm = term, level = lv)
      row[[sprintf("CI%d_low", lv * 100)]]  <- ci[1, 1]
      row[[sprintf("CI%d_high", lv * 100)]] <- ci[1, 2]
    }
    row$Significant_at <- if (row$p_value < 0.01) "1%" else if (row$p_value < 0.05) "5%" else
      if (row$p_value < 0.10) "10%" else "not significant"
    row
  }))
}))
rownames(ci_did) <- NULL

# ---- Panel B: threshold bootstrap ----------------------------------------------
to_bdt <- function(L) (exp(L) - 1) * 1000
boot_row <- function(label, thr, boot) {
  row <- data.frame(Specification = label,
                    Threshold_BDT = if (is.na(thr)) NA else to_bdt(thr),
                    Draws = length(boot),
                    Draws_no_threshold = sum(is.na(boot)),
                    Share_no_threshold = mean(is.na(boot)))
  for (lv in levels_ci) {
    q <- if (is.na(thr)) c(NA, NA) else
      to_bdt(quantile(boot, c((1 - lv) / 2, 1 - (1 - lv) / 2), na.rm = TRUE))
    row[[sprintf("CI%d_low_BDT", lv * 100)]]  <- q[1]
    row[[sprintf("CI%d_high_BDT", lv * 100)]] <- q[2]
  }
  row
}
ci_thr <- rbind(
  boot_row("A: 2007 -> 2011 transition (replication)", trap$thrA, trap$bootA),
  boot_row("B: 2009 -> 2011 one-period dynamics", trap$thrB, trap$bootB)
)

write.csv(ci_did, "output/table2a_did_confidence_levels.csv", row.names = FALSE)
write.csv(ci_thr, "output/table2b_threshold_confidence_levels.csv", row.names = FALSE)

# ---- Formatted Table 2 ----------------------------------------------------------
rng <- function(lo, hi) ifelse(is.na(lo), "-", paste0(fmt_int(lo), " to ", fmt_int(hi)))
pfmt <- function(p) ifelse(p < 0.001, "<0.001", sprintf("%.3f", p))

tabA <- data.frame(
  Outcome = ci_did$Outcome, Wave = ci_did$Wave,
  Estimate = fmt_int(ci_did$Estimate), `p-value` = pfmt(ci_did$p_value),
  `90% CI` = rng(ci_did$CI90_low, ci_did$CI90_high),
  `95% CI` = rng(ci_did$CI95_low, ci_did$CI95_high),
  `99% CI` = rng(ci_did$CI99_low, ci_did$CI99_high),
  check.names = FALSE)

tabB <- data.frame(
  Outcome = ci_thr$Specification, Wave = "",
  Estimate = ifelse(is.na(ci_thr$Threshold_BDT), "none", fmt_int(ci_thr$Threshold_BDT)),
  `p-value` = sprintf("%d/%d draws (%.1f%%) find no threshold",
                      ci_thr$Draws_no_threshold, ci_thr$Draws, 100 * ci_thr$Share_no_threshold),
  `90% CI` = rng(ci_thr$CI90_low_BDT, ci_thr$CI90_high_BDT),
  `95% CI` = rng(ci_thr$CI95_low_BDT, ci_thr$CI95_high_BDT),
  `99% CI` = rng(ci_thr$CI99_low_BDT, ci_thr$CI99_high_BDT),
  check.names = FALSE)

table2 <- rbind(
  data.frame(Outcome = "Panel A: DiD treatment effects (BDT)", Wave = "", Estimate = "",
             `p-value` = "", `90% CI` = "", `95% CI` = "", `99% CI` = "", check.names = FALSE),
  tabA,
  data.frame(Outcome = "Panel B: Asset threshold (BDT, bootstrap)", Wave = "", Estimate = "",
             `p-value` = "", `90% CI` = "", `95% CI` = "", `99% CI` = "", check.names = FALSE),
  tabB)

notes2 <- paste(
  "Panel A: DiD estimates from Table 1 (household and wave FE). Confidence intervals use",
  "standard errors clustered by branch and a t distribution with 39 degrees of freedom.",
  "Panel B: percentile intervals from 499 branch-clustered bootstrap draws; draws with no",
  "upward crossing are excluded from the intervals and reported separately.",
  "Data: Balboni et al. (2022), Harvard Dataverse doi:10.7910/DVN/PPMEIR.")

for (ext in c("html", "md", "tex")) {
  datasummary_df(table2, output = paste0("output/table2_confidence_levels.", ext),
                 title = "Table 2: Treatment effects and asset threshold at 90%, 95% and 99% confidence",
                 notes = notes2)
}

print(tabA, row.names = FALSE)
print(tabB, row.names = FALSE)
