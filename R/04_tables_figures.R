# 04_tables_figures.R ----------------------------------------------------------
# Table 1 (DiD effects) and Figure 1 (asset transition / threshold), to output/.

did  <- readRDS("data/derived/did_results.rds")
trap <- readRDS("data/derived/trap_results.rds")

# ---- Table 1: DiD ---------------------------------------------------------------
fmt_int <- function(x) formatC(x, format = "f", digits = 0, big.mark = ",")
add_rows <- data.frame(
  term = c("Baseline control mean", "Household FE", "Wave FE", "Households"),
  rbind(fmt_int(did$base_means),
        rep("Yes", length(did$did)), rep("Yes", length(did$did)),
        fmt_int(sapply(did$did, function(m) length(unique(m$fixef_id$hhid5)))))
)
names(add_rows) <- c("term", names(did$did))
attr(add_rows, "position") <- c(5, 6, 7, 8)

notes <- paste(
  "Difference-in-differences estimates for BRAC's Targeting the Ultra-Poor programme,",
  "balanced panel of ultra-poor households surveyed in 2007 (baseline), 2009 and 2011.",
  "Each column regresses the outcome on treatment x wave indicators with household and wave fixed effects.",
  "Treatment was randomised across 40 BRAC branches; standard errors clustered by branch in parentheses.",
  "Values in nominal BDT per year, winsorised at the 99th percentile within wave.",
  "Consumption is per capita household expenditure; the consumption column uses households with consumption observed in all three waves.",
  "* p<0.1, ** p<0.05, *** p<0.01.",
  "Data: Balboni et al. (2022), Harvard Dataverse doi:10.7910/DVN/PPMEIR.")

cm <- c(treat_2009 = "Treatment x 2009", treat_2011 = "Treatment x 2011")
gof <- list(list(raw = "nobs", clean = "Observations", fmt = fmt_int),
            list(raw = "r2.within", clean = "Within R²", fmt = 3))

for (ext in c("html", "tex", "md")) {
  modelsummary(did$did, coef_map = cm, gof_map = gof,
               stars = c("*" = .1, "**" = .05, "***" = .01),
               fmt = fmt_int, estimate = "{estimate}{stars}",
               statistic = "({std.error})", add_rows = add_rows,
               title = "Table 1: Effect of the asset transfer on assets, consumption, income and savings",
               notes = notes, output = paste0("output/table1_did.", ext))
}
write.csv(did$balance, "output/tableA1_baseline_balance.csv", row.names = FALSE)

# ---- Figure 1: transition equation and one-period dynamics ----------------------
theme_paper <- theme_classic(base_size = 11, base_family = "serif") +
  theme(plot.title = element_text(face = "bold", size = 11),
        plot.subtitle = element_text(size = 9, colour = "grey30"),
        axis.title = element_text(size = 10))

usd_breaks <- c(400, 500, 700, 1000, 1500)
L_of_usd <- function(u) log(u * BDT_PER_USD_PPP / 1000 + 1)
usd_axis <- function(name, br = usd_breaks) scale_x_continuous(name, breaks = L_of_usd(br),
                                                                labels = scales::comma(br))
thr <- trap$thresholds

fa <- data.frame(x = trap$gridA, y = trap$fitA[, 1], se = trap$fitA[, 2]) |>
  filter(!is.na(y))
ciA <- unlist(thr[1, c("CI low (log)", "CI high (log)")])
pA <- ggplot(fa, aes(x, y)) +
  annotate("rect", xmin = ciA[1], xmax = ciA[2], ymin = -Inf, ymax = Inf,
           fill = "grey85", alpha = 0.6) +
  geom_ribbon(aes(ymin = y - 1.96 * se, ymax = y + 1.96 * se),
              fill = "#2b6cb0", alpha = 0.2) +
  geom_line(colour = "#2b6cb0", linewidth = 0.8) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "grey20") +
  geom_vline(xintercept = trap$thrA, colour = "#c53030", linewidth = 0.6) +
  annotate("text", x = trap$thrA, y = max(fa$y + 1.96 * fa$se), hjust = -0.05,
           size = 3, family = "serif", vjust = 1,
           label = sprintf("Threshold ≈ %s BDT\n(≈ USD %s PPP)",
                           fmt_int(thr[1, "Threshold (BDT)"]),
                           fmt_int(thr[1, "Threshold (USD PPP)"]))) +
  geom_rug(data = trap$dA, aes(x = Lk1), inherit.aes = FALSE, alpha = 0.03,
           sides = "b") +
  usd_axis("Productive assets incl. transfer, 2007 (USD PPP, log scale)") +
  scale_y_continuous("Productive assets, 2011 (USD PPP, log scale)",
                     breaks = L_of_usd(usd_breaks), labels = scales::comma(usd_breaks)) +
  labs(title = "A. Asset transition, 2007 → 2011",
       subtitle = "Kernel regression (bw = 0.062), treated households; dashed = 45° line") +
  theme_paper

fb <- data.frame(x = trap$gridB, y = trap$fitB[, 1], se = trap$fitB[, 2])
pB <- ggplot() +
  geom_hline(yintercept = 0, colour = "grey20", linetype = "dashed") +
  geom_ribbon(data = fb, aes(x, ymin = y - 1.96 * se, ymax = y + 1.96 * se),
              fill = "#2b6cb0", alpha = 0.2) +
  geom_line(data = fb, aes(x, y), colour = "#2b6cb0", linewidth = 0.8) +
  geom_pointrange(data = trap$binsB, aes(x, y, ymin = y - 1.96 * se, ymax = y + 1.96 * se),
                  size = 0.25, colour = "grey15") +
  { if (!is.na(trap$thrB)) geom_vline(xintercept = trap$thrB, colour = "#c53030", linewidth = 0.6) } +
  { if (length(trap$crossB_down)) geom_vline(xintercept = trap$crossB_down, colour = "grey40", linetype = "dotted") } +
  { if (length(trap$crossB_down)) annotate("text", x = trap$crossB_down, y = -0.55, hjust = 1.05, size = 3,
                                           family = "serif", label = sprintf("Stable point ≈ USD %s", fmt_int((exp(trap$crossB_down) - 1) * 1000 / BDT_PER_USD_PPP))) } +
  usd_axis("Productive assets, 2009 (USD PPP, log scale)", br = c(10, 50, 100, 300, 1000, 3000)) +
  labs(y = "Δ log productive assets, 2009 → 2011",
       title = "B. One-period asset dynamics, 2009 → 2011",
       subtitle = "Binned means (20 bins, ±95% CI) and local-linear fit (bw = 0.15), treated households") +
  theme_paper

fig1 <- pA + pB + plot_layout(ncol = 2) +
  plot_annotation(
    caption = paste("Source: BRAC TUP panel, Balboni et al. (2022), doi:10.7910/DVN/PPMEIR.",
                    "Assets trimmed at the 99th percentile within wealth class and wave.",
                    "Shaded grey band: branch-clustered bootstrap 95% CI for the threshold."),
    theme = theme(plot.caption = element_text(family = "serif", size = 8, hjust = 0)))

ggsave("output/figure1_asset_threshold.png", fig1, width = 11, height = 4.6, dpi = 400)
ggsave("output/figure1_asset_threshold.pdf", fig1, width = 11, height = 4.6, device = cairo_pdf)

write.csv(trap$thresholds, "output/threshold_estimates.csv", row.names = FALSE)
write.csv(trap$bw_sens, "output/threshold_bandwidth_sensitivity.csv", row.names = FALSE)
