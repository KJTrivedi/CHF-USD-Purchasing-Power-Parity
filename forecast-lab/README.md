# CHF/USD Forecast Lab

A reproducible extension of the original CHF/USD Purchasing Power Parity project. The lab tests whether lagged inflation information or a small macro specification improves one-month-ahead forecasts relative to a no-change random walk.

**Project:** `chf-usd-forecast-lab`
**Forecast target:** monthly log change in EXSZUS, quoted as Swiss francs per U.S. dollar.
**Estimation:** expanding window, refit before each forecast.
**Validation:** January 2020–April 2026 (76 monthly forecasts).
**Language:** base R; no packages or API key required.

## Project setup

1. Open `chf-usd-forecast-lab.Rproj` in RStudio.
2. Confirm the project root is the working directory.
3. Run Phase 1:

   ```r
   source("R/01_build_data.R")
   source("R/02_walk_forward.R")
   ```

4. For Phase 2, place your authorized course copy of `ppp_m.csv` in `data/ppp_m.csv` and run:

   ```r
   source("R/03_phase2_original_macro.R")
   ```

The `data/` and `reports/` folders are created automatically. Raw data, the course file and generated outputs are excluded from Git by `.gitignore`. Keep your local data snapshots and outputs for reproducibility; do not commit the course-provided CSV.

## Research design

### Phase 1 — FRED public-data starter

Three monthly series are downloaded once and saved as local CSV snapshots under `data/raw/`:

| Model input | FRED ID | Provider and definition |
| --- | --- | --- |
| CHF per USD | `EXSZUS` | Board of Governors of the Federal Reserve System; monthly average, Swiss francs per U.S. dollar |
| U.S. CPI | `CPIAUCNS` | U.S. Bureau of Labor Statistics via FRED |
| Swiss HICP | `CP0000CHM086NEST` | Eurostat via FRED; monthly total HICP |

Sources: [EXSZUS](https://fred.stlouisfed.org/series/EXSZUS), [CPIAUCNS](https://fred.stlouisfed.org/series/CPIAUCNS), [Swiss HICP](https://fred.stlouisfed.org/series/CP0000CHM086NEST).

The Swiss HICP series begins in December 2004. It is a public-data proxy, not necessarily the exact Swiss CPI series used in the class project. With a 12-month inflation calculation and a further two-month predictor lag, the first usable model observation is expected around February 2006. This means the first training sample is materially shorter than the original 1975–2019 class-project sample. The script reports the actual count after download and validation.

Phase 1 models:

- **Random walk:** forecast the next month's log exchange-rate change as zero.
- **PPP-only:** `ret ~ infl_diff`, where `infl_diff` is the Swiss-minus-U.S. year-over-year log inflation differential, lagged two months.
- **Small macro:** `ret ~ infl_diff + fx_lag`, adding the two-month-lagged CHF/USD log change.

A positive `ret` means CHF depreciation against USD because EXSZUS is CHF per USD. The Swiss-minus-U.S. inflation sign is consistent with a theoretical PPP slope of +1 under this quote.

### Phase 2 — original selected macro specification

Phase 2 ports the selected model from the original saved R script:

```r
ret ~ Inflation_Diff + Mkt_RF + USD_Change + Oil_Change + Gold_Change
```

The course CSV is the instructor-provided `ppp_m.csv` referenced in the course materials: [course data URL](http://www.bauer.uh.edu/rsusmel/4397/ppp_m.csv). The course materials label the data for private use and not for posting or sharing online, so the file is a local input only and is not included in this repository. The original class-project definitions are preserved:

- `Inflation_Diff`: one-month Swiss CPI log inflation minus one-month U.S. CPI log inflation.
- `Mkt_RF`: used in the units supplied in the course dataset.
- `USD_Change`: log change in `TWEX_BROAD`.
- `Oil_Change`: log change in `Crude_WTI_Oil`.
- `Gold_Change`: log change in `Gold`.

All five predictors are lagged two months relative to the target month. Phase 2 also fits an **original-PPP-only** model using the same original inflation feature. That control helps isolate whether adding the market and commodity variables improves on the original inflation specification.

The Phase 2 model uses the Phase 1 EXSZUS target returns and exactly the same 76 forecast months. It therefore compares predictors on a common target and test window. It does not silently drop months: it stops if required test-month predictors are missing.

**Important distinction:** Phase 1 uses a two-month-lagged year-over-year HICP/CPI inflation differential. Phase 2 preserves the original class model's two-month-lagged one-month CPI inflation differential. The Phase 2 original-PPP control makes the effect of adding its other macro variables easier to assess, but the Phase 1 and Phase 2 PPP inputs are not identical.

## Availability and look-ahead rules

- Every predictor used for target month `t` is shifted back two monthly observations, to `t-2`.
- The first forecast is January 2020, with estimation data ending December 2019.
- Each subsequent forecast refits the model using an expanding window that ends before the target month.
- FRED downloads are latest-vintage observations, not historical real-time vintages. The results are therefore **pseudo-out-of-sample**, not a fully real-time simulation.
- A two-month lag is a conservative timing convention, not proof of actual release availability. Verify release dates and historical vintages before describing results as real-time forecasts.
- Phase 2's course dataset is not redistributed in this repository. Its original provider/vintage documentation should be checked against the course source before making stronger data-provenance claims.

Do not choose models or tune specifications after inspecting the 2020–2026 test results and then reuse that same period as independent validation. If you revise the models after seeing the scorecard, reserve a new untouched test period or use nested/rolling validation.

## Outputs

Phase 1:

- `data/raw/*.csv`: locally retained source snapshots.
- `data/source_manifest.csv`: provider, URL, local file timestamp and MD5 for each snapshot.
- `data/model_input.csv`: aligned monthly target and Phase 1 predictors.
- `reports/forecasts.csv`: 76 one-month-ahead forecasts.
- `reports/scorecard.csv`: MAE, MSE, RMSE and relative error metrics.
- `reports/forecast_scorecard.png`: cumulative squared-error difference versus the random walk.
- `reports/training_counts.csv`: expanding training-window sizes.

Phase 2 adds:

- `reports/phase2_forecasts.csv`
- `reports/combined_forecasts.csv`
- `reports/combined_scorecard.csv`
- `reports/combined_forecast_scorecard.png`
- `reports/phase2_training_counts.csv`

A negative cumulative squared-error difference means the model has accumulated less squared forecast error than the random walk up to that date. It does not by itself establish statistical significance.

## Reproducibility notes

- The FRED raw CSVs are retained locally after first download. Delete a snapshot manually only if you intentionally want to download a fresh vintage; then rerun `R/01_build_data.R`.
- `ppp_m.csv` is course-provided material. Keep it local and follow the instructor's private-use restrictions; do not commit it to this public repository.
- No results are claimed in advance. Run the scripts and inspect the 76-month scorecards before drawing conclusions.
