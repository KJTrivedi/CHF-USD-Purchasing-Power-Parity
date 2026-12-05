# Phase 2 — original selected macro specification, walk-forward
# Run from the chf-usd-forecast-lab project root after Phase 1.
# Required local input: data/ppp_m.csv (course-provided file; do not redistribute).

if (!file.exists("data/ppp_m.csv")) {
  stop(
    "Place your authorized course copy of ppp_m.csv at data/ppp_m.csv. ",
    "Do not commit or redistribute the course dataset."
  )
}
if (!file.exists("reports/forecasts.csv")) {
  stop("Run R/02_walk_forward.R first.")
}

original <- utils::read.csv(
  "data/ppp_m.csv",
  check.names = FALSE
)
names(original) <- make.names(names(original), unique = TRUE)

required_original <- c(
  "Date", "CHF_USD", "CPI_US", "CPI_SWIT",
  "TWEX_BROAD", "Crude_WTI_Oil", "Gold", "Mkt_RF"
)
missing_columns <- setdiff(required_original, names(original))
if (length(missing_columns) > 0L) {
  stop(
    "The course CSV is missing required columns: ",
    paste(missing_columns, collapse = ", ")
  )
}

parse_course_date <- function(x) {
  out <- as.Date(x, format = "%m/%d/%Y")
  missing <- is.na(out)
  if (any(missing)) {
    out[missing] <- as.Date(x[missing], format = "%Y-%m-%d")
  }
  out
}

original$date <- parse_course_date(original$Date)
if (anyNA(original$date)) {
  stop("Could not parse all dates in data/ppp_m.csv.")
}
original <- original[
  original$date >= as.Date("1974-12-01") &
    original$date <= as.Date("2026-04-01"),
  ,
  drop = FALSE
]
original <- original[order(original$date), ]

lagv <- function(x, k) {
  if (k == 0L) return(x)
  c(rep(NA_real_, k), head(x, -k))
}

log_change <- function(x) {
  out <- rep(NA_real_, length(x))
  valid <- is.finite(x) & x > 0
  if (length(x) >= 2L) {
    for (i in 2:length(x)) {
      if (valid[i] && valid[i - 1L]) {
        out[i] <- log(x[i]) - log(x[i - 1L])
      }
    }
  }
  out
}

# Preserve the original class-project feature definitions:
# one-month CPI log-inflation differential and monthly log changes.
original$I_US <- c(NA_real_, diff(log(original$CPI_US)))
original$I_SWIT <- c(NA_real_, diff(log(original$CPI_SWIT)))
original$Inflation_Diff <- original$I_SWIT - original$I_US
original$USD_Change <- log_change(original$TWEX_BROAD)
original$Oil_Change <- log_change(original$Crude_WTI_Oil)
original$Gold_Change <- log_change(original$Gold)

# Conservative information-availability rule:
# every Phase 2 predictor is shifted two calendar months before target month.
features <- data.frame(
  date = original$date,
  orig_infl_diff_lag2 = lagv(original$Inflation_Diff, 2L),
  Mkt_RF_lag2 = lagv(original$Mkt_RF, 2L),
  USD_Change_lag2 = lagv(original$USD_Change, 2L),
  Oil_Change_lag2 = lagv(original$Oil_Change, 2L),
  Gold_Change_lag2 = lagv(original$Gold_Change, 2L)
)

# Use Phase 1's FRED target series for every model, ensuring identical
# target returns and identical 76 forecast months across phases.
model_input <- utils::read.csv("data/model_input.csv")
model_input$date <- as.Date(model_input$date)
d <- merge(
  model_input,
  features,
  by = "date",
  all.x = TRUE,
  sort = TRUE
)

phase1 <- utils::read.csv("reports/forecasts.csv")
phase1$date <- as.Date(phase1$date)
phase1 <- phase1[order(phase1$date), ]

test_dates <- seq(
  as.Date("2020-01-01"),
  as.Date("2026-04-01"),
  by = "month"
)
stopifnot(length(test_dates) == 76L)
stopifnot(identical(as.character(phase1$date), as.character(test_dates)))

test_rows <- match(test_dates, d$date)
if (anyNA(test_rows)) {
  stop("Some Phase 1 forecast dates are missing from the merged data.")
}

phase2_features <- c(
  "orig_infl_diff_lag2",
  "Mkt_RF_lag2",
  "USD_Change_lag2",
  "Oil_Change_lag2",
  "Gold_Change_lag2"
)
if (!all(complete.cases(d[test_rows, c("ret", phase2_features)]))) {
  missing_months <- d$date[test_rows][
    !complete.cases(d[test_rows, c("ret", phase2_features)])
  ]
  stop(
    "Phase 2 predictors are incomplete for: ",
    paste(as.character(missing_months), collapse = ", "),
    ". Resolve the source data; do not silently shorten the test sample."
  )
}

# Compare Phase 1 and Phase 2 against the exact same target values.
stopifnot(isTRUE(all.equal(
  as.numeric(phase1$actual),
  as.numeric(d$ret[test_rows]),
  tolerance = 1e-12
)))

out <- phase1
out$OriginalPPP <- NA_real_
out$OriginalMacro <- NA_real_
train_counts <- integer(length(test_rows))

for (j in seq_along(test_rows)) {
  i <- test_rows[j]

  train <- d[d$date < d$date[i], , drop = FALSE]
  needed <- c("ret", phase2_features)
  train <- train[complete.cases(train[, needed]), , drop = FALSE]

  stopifnot(nrow(train) >= 60L)
  train_counts[j] <- nrow(train)

  original_ppp_fit <- stats::lm(
    ret ~ orig_infl_diff_lag2,
    data = train
  )
  original_macro_fit <- stats::lm(
    ret ~ orig_infl_diff_lag2 +
      Mkt_RF_lag2 +
      USD_Change_lag2 +
      Oil_Change_lag2 +
      Gold_Change_lag2,
    data = train
  )

  newdata <- d[i, , drop = FALSE]
  out$OriginalPPP[j] <- as.numeric(stats::predict(
    original_ppp_fit,
    newdata = newdata
  ))
  out$OriginalMacro[j] <- as.numeric(stats::predict(
    original_macro_fit,
    newdata = newdata
  ))
}

models <- c("RW", "PPP", "Macro", "OriginalPPP", "OriginalMacro")
err <- sweep(as.matrix(out[models]), 1L, out$actual, "-")

rw_mse <- mean(err[, "RW"]^2)
score_one <- function(model_name) {
  e <- err[, model_name]
  data.frame(
    model = model_name,
    months = length(e),
    MAE = mean(abs(e)),
    MSE = mean(e^2),
    RMSE = sqrt(mean(e^2)),
    RMSE_vs_RW = sqrt(mean(e^2)) / sqrt(rw_mse),
    MSE_vs_RW = mean(e^2) / rw_mse
  )
}
score <- do.call(rbind, lapply(models, score_one))

utils::write.csv(
  out[c("date", "actual", models)],
  "reports/combined_forecasts.csv",
  row.names = FALSE
)
utils::write.csv(
  out[c("date", "actual", "OriginalPPP", "OriginalMacro", "RW")],
  "reports/phase2_forecasts.csv",
  row.names = FALSE
)
utils::write.csv(
  score,
  "reports/combined_scorecard.csv",
  row.names = FALSE
)
utils::write.csv(
  data.frame(date = out$date, training_observations = train_counts),
  "reports/phase2_training_counts.csv",
  row.names = FALSE
)

delta <- sapply(
  c("PPP", "Macro", "OriginalPPP", "OriginalMacro"),
  function(nm) cumsum(err[, nm]^2 - err[, "RW"]^2)
)

grDevices::png(
  "reports/combined_forecast_scorecard.png",
  width = 1400,
  height = 760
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
  main = "CHF per USD: all walk-forward models vs. random walk"
)
graphics::lines(out$date, delta[, "Macro"], lwd = 2, col = "#0B7867")
graphics::lines(out$date, delta[, "OriginalPPP"], lwd = 2, col = "#C07820")
graphics::lines(out$date, delta[, "OriginalMacro"], lwd = 2, col = "#8A3F91")
graphics::abline(h = 0, lty = 2, col = "grey50")
graphics::legend(
  "topleft",
  c(
    "Phase 1: PPP (YoY HICP)",
    "Phase 1: PPP + lagged FX",
    "Phase 2: original PPP feature",
    "Phase 2: original macro specification"
  ),
  lwd = 2,
  col = c("#2456A6", "#0B7867", "#C07820", "#8A3F91"),
  bty = "n"
)
grDevices::dev.off()

cat("Phase 2 complete. Forecast months:", nrow(out), "\n")
cat("First Phase 2 estimation sample:", train_counts[1], "observations\n")
cat("The target series and forecast dates match Phase 1 exactly.\n")
print(score, row.names = FALSE)
