# 03_poverty_trap.R ------------------------------------------------------------
# Test for an asset threshold (unstable steady state) in the asset transition
# equation of treated ultra-poor households.
#
# (A) Replication of Balboni et al. (2022, Fig. 4a): kernel regression of
#     log assets in 2011 on log post-transfer assets in 2007, treated
#     households, Epanechnikov kernel, bandwidth 0.062 (the authors' value),
#     sample Lk1 <= 3. The threshold is where the fitted curve crosses the
#     45-degree line from below (households below it shrink, above it grow).
# (B) Extension: one-period asset dynamics. Change in log assets 2009->2011 on
#     log assets in 2009, binned scatter + local-linear fit; threshold is the
#     upward zero crossing of E[dlog k | log k_2009].
# Thresholds get 95% CIs from a branch-clustered bootstrap.

set.seed(20071211)
panel <- readRDS("data/derived/panel_w1to3.rds")

wide <- panel |>
  select(hhid5, branchid, treat, survey_wave, k_trim) |>
  pivot_wider(names_from = survey_wave, values_from = k_trim, names_prefix = "k") |>
  mutate(Lk1 = log(k1 + 1), Lk2 = log(k2 + 1), Lk3 = log(k3 + 1),
         dLk23 = Lk3 - Lk2)

# ---- kernel smoother (Stata lpoly-compatible) --------------------------------
# Stata's default "epanechnikov" kernel: K(z) = 3/(4*sqrt5) (1 - z^2/5), |z|<sqrt5
epan_stata <- function(z) ifelse(abs(z) < sqrt(5), 0.75 / sqrt(5) * (1 - z^2 / 5), 0)

lpoly <- function(x, y, at, bw, degree = 0) {
  t(vapply(at, function(a) {
    w <- epan_stata((x - a) / bw)
    keep <- w > 0
    if (sum(keep) < degree + 2) return(c(NA_real_, NA_real_))
    w <- w[keep]; xs <- x[keep] - a; ys <- y[keep]
    X <- if (degree >= 1) cbind(1, xs) else matrix(1, length(xs), 1)
    fit <- lm.wfit(X, ys, w)
    L <- (solve(crossprod(X * sqrt(w))) %*% t(X * w))[1, ]   # smoother weights
    se <- sqrt(sum(L^2 * fit$residuals^2))
    c(fit$coefficients[1], se)
  }, numeric(2)))
}

# Upward crossings of fitted (yhat - target) from negative to positive
up_crossings <- function(grid, gap) {
  i <- which(head(gap, -1) < 0 & tail(gap, -1) > 0)
  (grid[i] + grid[i + 1]) / 2
}

cluster_boot <- function(dat, stat, reps = getOption("boot_reps", 499)) {
  br <- unique(dat$branchid)
  vapply(seq_len(reps), function(r) {
    draw <- sample(br, length(br), replace = TRUE)
    bd <- do.call(rbind, lapply(draw, function(b) dat[dat$branchid == b, ]))
    stat(bd)
  }, numeric(1))
}

nearest <- function(v, ref) if (length(v)) v[which.min(abs(v - ref))] else NA_real_
down_crossings <- function(grid, gap) up_crossings(grid, -gap)   # stable points

# ---- (A) Replication: Lk3 on Lk1 -------------------------------------------------
BW_A <- 0.062
dA <- wide |> filter(treat == 1, !is.na(Lk1), !is.na(Lk3), Lk1 <= 3)
gridA <- seq(min(dA$Lk1), max(dA$Lk1), by = 0.001)
fitA <- lpoly(dA$Lk1, dA$Lk3, gridA, BW_A, degree = 0)
crossA <- up_crossings(gridA, fitA[, 1] - gridA)
# Main threshold: the upward crossing in the interior of the support
thrA <- nearest(crossA, median(dA$Lk1))

thr_stat_A <- function(bd) {
  g <- seq(quantile(bd$Lk1, 0.05), quantile(bd$Lk1, 0.95), by = 0.002)
  f <- lpoly(bd$Lk1, bd$Lk3, g, BW_A, degree = 0)
  nearest(up_crossings(g, f[, 1] - g), thrA)
}
bootA <- cluster_boot(dA, thr_stat_A)

# Bandwidth sensitivity for (A)
bw_sens <- do.call(rbind, lapply(c(0.04, 0.062, 0.10, 0.15, 0.25), function(b) {
  f <- lpoly(dA$Lk1, dA$Lk3, gridA, b, degree = 0)
  data.frame(bandwidth = b,
             threshold_log = nearest(up_crossings(gridA, f[, 1] - gridA), thrA),
             n_up_crossings = length(up_crossings(gridA, f[, 1] - gridA)))
}))
bw_sens$threshold_BDT <- (exp(bw_sens$threshold_log) - 1) * 1000

# ---- (B) Extension: dLk(2009->2011) on Lk2 --------------------------------------
BW_B <- 0.15
dB <- wide |> filter(treat == 1, !is.na(Lk2), !is.na(Lk3))
gridB <- seq(quantile(dB$Lk2, 0.02), quantile(dB$Lk2, 0.98), by = 0.002)
fitB <- lpoly(dB$Lk2, dB$dLk23, gridB, BW_B, degree = 1)
crossB <- up_crossings(gridB, fitB[, 1])
crossB_down <- down_crossings(gridB, fitB[, 1])
thrB <- nearest(crossB, median(dB$Lk2))
refB <- if (is.na(thrB)) median(dB$Lk2) else thrB

thr_stat_B <- function(bd) {
  g <- seq(quantile(bd$Lk2, 0.05), quantile(bd$Lk2, 0.95), by = 0.004)
  f <- lpoly(bd$Lk2, bd$dLk23, g, BW_B, degree = 1)
  nearest(up_crossings(g, f[, 1]), refB)
}
bootB <- cluster_boot(dB, thr_stat_B)

# Binned scatter (20 equal-count bins)
binsB <- dB |>
  mutate(bin = ntile(Lk2, 20)) |>
  group_by(bin) |>
  summarise(x = mean(Lk2), y = mean(dLk23),
            se = sd(dLk23) / sqrt(n()), n = n(), .groups = "drop")

# ---- summarise ------------------------------------------------------------------
to_bdt <- function(L) (exp(L) - 1) * 1000          # log('000 BDT + 1) -> BDT
summ <- function(label, thr, boot, d, xvar) {
  ci <- if (is.na(thr)) c(NA_real_, NA_real_) else quantile(boot, c(0.025, 0.975), na.rm = TRUE)
  data.frame(
    Specification = label,
    `Threshold (log)` = thr,
    `CI low (log)` = ci[[1]], `CI high (log)` = ci[[2]],
    `Threshold (BDT)` = to_bdt(thr),
    `Threshold (USD PPP)` = to_bdt(thr) / BDT_PER_USD_PPP,
    `Share below` = mean(d[[xvar]] < thr),
    `Boot reps with crossing` = mean(!is.na(boot)),
    N = nrow(d), check.names = FALSE)
}
thresholds <- rbind(
  summ("A: log k(2011) vs log k(2007, post-transfer)", thrA, bootA, dA, "Lk1"),
  summ("B: dlog k(2009-11) vs log k(2009)", thrB, bootB, dB, "Lk2")
)

saveRDS(list(dA = dA, dB = dB, gridA = gridA, fitA = fitA, gridB = gridB,
             fitB = fitB, binsB = binsB, thrA = thrA, thrB = thrB,
             crossA = crossA, crossB = crossB, crossB_down = crossB_down,
             bw_sens = bw_sens, thresholds = thresholds,
             bootA = bootA, bootB = bootB),
        "data/derived/trap_results.rds")

cat("All upward crossings (A):", round(crossA, 3), "\n")
cat("All upward crossings (B):", round(crossB, 3), "\n")
cat("Downward (stable) crossings (B):", round(crossB_down, 3), "
")
print(bw_sens, digits = 3)
print(thresholds, digits = 3)
