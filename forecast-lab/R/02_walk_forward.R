# Phase 1 — expanding-window, one-month-ahead forecasts
# Run from the chf-usd-forecast-lab project root, after 01_build_data.R.

d <- utils::read.csv("data/model_input.csv")
d$date <- as.Date(d$date)
d <- d[order(d$date), ]

test_idx <- which(
  d$date >= as.Date("2020-01-01") &
    d$date <= as.Date("2026-04-01")
)

stopifnot(length(test_idx) == 76L)
required <- c("ret", "infl_diff", "fx_lag")
stopifnot(all(complete.cases(d[test_idx, required])))

out <- data.frame(
  date = d$date[test_idx],
  actual = d$ret[test_idx],
  RW = 0,
  PPP = NA_real_,
  Macro = NA_real_
)

train_counts <- integer(length(test_idx))

for (j in seq_along(test_idx)) {
  i <- test_idx[j]

  # Expanding estimation window: all observations before target month.
  train <- d[d$date < d$date[i], , drop = FALSE]
  train <- train[complete.cases(train[, required]), , drop = FALSE]

  stopifnot(nrow(train) >= 60L)
  train_counts[j] <- nrow(train)

  ppp_fit <- stats::lm(ret ~ infl_diff, data = train)
  macro_fit <- stats::lm(ret ~ infl_diff + fx_lag, data = train)

  out$PPP[j] <- as.numeric(stats::predict(
    ppp_fit,
    newdata = d[i, , drop = FALSE]
  ))
  out$Macro[j] <- as.numeric(stats::predict(
    macro_fit,
    newdata = d[i, , drop = FALSE]
  ))
}

err <- sweep(
  as.matrix(out[c("RW", "PPP", "Macro")]),
  1L,
  out$actual,
  "-"
)

score_one <- function(model_name, errors) {
  data.frame(
    model = model_name,
    months = length(errors),
    MAE = mean(abs(errors)),
    MSE = mean(errors^2),
    RMSE = sqrt(mean(errors^2)),
    RMSE_vs_RW = sqrt(mean(errors^2)) /
      sqrt(mean(err[, "RW"]^2)),
    MSE_vs_RW = mean(errors^2) / mean(err[, "RW"]^2)
  )
}

score <- do.call(
  rbind,
  lapply(colnames(err), function(nm) score_one(nm, err[, nm]))
)

utils::write.csv(out, "reports/forecasts.csv", row.names = FALSE)
utils::write.csv(score, "reports/scorecard.csv", row.names = FALSE)
utils::write.csv(
  data.frame(date = out$date, training_observations = train_counts),
  "reports/training_counts.csv",
  row.names = FALSE
)

delta <- sapply(
  c("PPP", "Macro"),
  function(nm) cumsum(err[, nm]^2 - err[, "RW"]^2)
)

grDevices::png(
  "reports/forecast_scorecard.png",
  width = 1200,
  height = 680
)
ylim <- range(c(0, delta), finite = TRUE)
graphics::plot(
  out$date,
  delta[, "PPP"],
  type = "l",
  lwd = 2,
  col = "#2456A6",
  ylim = ylim,
  xlab = "Forecast month",
  ylab = "Cumulative squared error minus random walk",
  main = "CHF per USD: Phase 1 walk-forward forecasts"
)
graphics::lines(
  out$date,
  delta[, "Macro"],
  lwd = 2,
  col = "#0B7867"
)
graphics::abline(h = 0, lty = 2, col = "grey50")
graphics::legend(
  "topleft",
  c("PPP-only", "PPP + lagged FX"),
  lwd = 2,
  col = c("#2456A6", "#0B7867"),
  bty = "n"
)
grDevices::dev.off()

cat("Phase 1 complete. Forecast months:", nrow(out), "\n")
cat("First estimation sample:", train_counts[1], "observations\n")
print(score, row.names = FALSE)
