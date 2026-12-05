# Phase 1 — build and snapshot the public-data input
# Run from the chf-usd-forecast-lab project root.

dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)
dir.create("reports", recursive = TRUE, showWarnings = FALSE)

start_date <- as.Date("1970-01-01")
end_date <- as.Date("2026-04-01")

series <- c(
  fx = "EXSZUS",
  us_cpi = "CPIAUCNS",
  swiss_hicp = "CP0000CHM086NEST"
)

providers <- c(
  fx = "Board of Governors of the Federal Reserve System, via FRED",
  us_cpi = "U.S. Bureau of Labor Statistics, via FRED",
  swiss_hicp = "Eurostat, via FRED"
)

pull_fred <- function(series_name, series_id, provider) {
  path <- file.path("data", "raw", paste0(series_id, ".csv"))
  url <- paste0(
    "https://fred.stlouisfed.org/graph/fredgraph.csv?id=",
    series_id
  )

  # Keep the first downloaded copy as a local snapshot.
  if (!file.exists(path)) {
    status <- utils::download.file(
      url,
      destfile = path,
      mode = "wb",
      quiet = TRUE
    )
    if (!identical(status, 0L) && !identical(status, 0)) {
      if (file.exists(path)) unlink(path)
      stop("Download failed for FRED series ", series_id, ".")
    }
  }

  raw <- utils::read.csv(
    path,
    na.strings = c(".", ""),
    check.names = FALSE
  )

  if (!(series_id %in% names(raw))) {
    stop(
      "Expected column ", series_id, " in ", path,
      ". Inspect the downloaded file before proceeding."
    )
  }

  dates <- as.Date(raw[[1]])
  values <- suppressWarnings(as.numeric(raw[[series_id]]))

  if (anyDuplicated(dates)) {
    stop("Duplicate dates found in ", series_id, ".")
  }

  manifest <- data.frame(
    series_id = series_id,
    series_name = series_name,
    provider = provider,
    source_url = url,
    local_snapshot = path,
    snapshot_file_time_utc = format(
      file.info(path)$mtime,
      tz = "UTC",
      usetz = TRUE
    ),
    md5 = unname(tools::md5sum(path)),
    first_observation = as.character(min(dates, na.rm = TRUE)),
    last_observation = as.character(max(dates, na.rm = TRUE)),
    stringsAsFactors = FALSE
  )

  list(
    data = data.frame(date = dates, value = values),
    manifest = manifest
  )
}

pulled <- lapply(names(series), function(nm) {
  pull_fred(nm, unname(series[[nm]]), unname(providers[[nm]]))
})
names(pulled) <- names(series)

manifest <- do.call(
  rbind,
  lapply(pulled, function(x) x$manifest)
)
utils::write.csv(
  manifest,
  "data/source_manifest.csv",
  row.names = FALSE
)

dates <- seq(start_date, end_date, by = "month")
d <- data.frame(date = dates)

for (nm in names(series)) {
  x <- pulled[[nm]]$data
  d[[nm]] <- x$value[match(d$date, x$date)]
}

lagv <- function(x, k) {
  if (k == 0L) return(x)
  c(rep(NA_real_, k), head(x, -k))
}

# EXSZUS is Swiss francs per U.S. dollar.
# A positive return therefore means CHF depreciation against USD.
d$ret <- log(d$fx) - lagv(log(d$fx), 1L)

# Year-over-year log inflation rates.
infl_yoy <- function(x) {
  log(x) - lagv(log(x), 12L)
}

# Predictor values are lagged two months relative to the target month.
d$infl_diff <- lagv(
  infl_yoy(d$swiss_hicp) - infl_yoy(d$us_cpi),
  2L
)
d$fx_lag <- lagv(d$ret, 2L)

model_input <- d[c("date", "ret", "infl_diff", "fx_lag")]
utils::write.csv(
  model_input,
  "data/model_input.csv",
  row.names = FALSE
)

test_idx <- which(
  model_input$date >= as.Date("2020-01-01") &
    model_input$date <= as.Date("2026-04-01")
)
stopifnot(length(test_idx) == 76L)
stopifnot(all(complete.cases(
  model_input[test_idx, c("ret", "infl_diff", "fx_lag")]
)))

usable <- complete.cases(model_input[, c("ret", "infl_diff", "fx_lag")])
first_usable <- min(model_input$date[usable])
train_n <- sum(
  usable & model_input$date <= as.Date("2019-12-01")
)

cat("Phase 1 data build complete.\n")
cat("First usable model month:", as.character(first_usable), "\n")
cat("Complete training observations through Dec 2019:", train_n, "\n")
cat("Validation months, Jan 2020-Apr 2026:", length(test_idx), "\n")
cat("Raw snapshots and source manifest saved under data/.\n")
