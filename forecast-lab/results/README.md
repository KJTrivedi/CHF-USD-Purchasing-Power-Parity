# CHF/USD Forecast Lab — Results and interpretation

**Status:** Results generated in Google Colab and supplied by the author on December 6, 2026. The scorecard values below were checked against the uploaded 76-month CSVs. They have **not** been independently reproduced from raw source data within this repository.

## Research question

Do lagged inflation and a small macroeconomic specification improve one-month-ahead CHF-per-USD log-return forecasts over a no-change random walk?

**Evaluation:** 76 forecast months, January 2020–April 2026. Models are reestimated in an expanding window; regressors are shifted two months relative to the target month. All five models use the same observed returns and scoring dates.

## Forecast performance

| Rank by MSE | Model | MAE | RMSE | MSE improvement vs. RW |
| ---: | --- | ---: | ---: | ---: |
| 1 | Random walk | 0.013551 | 0.017673 | 0.00% |
| 2 | Original PPP | 0.013624 | 0.017741 | −0.76% |
| 3 | Original Macro | 0.013704 | 0.017862 | −2.14% |
| 4 | Phase 1 Macro | 0.014090 | 0.018018 | −3.93% |
| 5 | Phase 1 PPP | 0.014098 | 0.018031 | −4.09% |

**Observed finding:** None of the four regression models produced lower test-period MSE than the no-change random walk. A **negative** MSE improvement means higher (worse) error than the benchmark; it is not a negative MSE.

This is a numerical ranking only. Formal tests of paired loss differences have **not** been completed, so these observations do not establish statistically significant forecasting underperformance.

## What the extension contributes

1. **A stricter forecasting experiment:** Expanding-window one-step forecasts instead of primarily relying on full-sample explanatory fit.
2. **Information timing:** The predictors are lagged two monthly periods rather than relying on contemporaneous market information. The timing assumption still requires a real-time release-date audit.
3. **A common benchmark:** All five models are evaluated on the same 76 forecast-month returns.
4. **A decomposition of the original macro specification:** The original PPP-only control (RMSE 0.017741) did better than adding the four other lagged financial predictors (original macro RMSE 0.017862), under the tested setup.
5. **A public-data benchmark:** Phase 1 replaces the class inflation measure with U.S. CPI and Swiss HICP sourced through FRED. Phase 1 uses year-over-year inflation while the original models preserve the class dataset's one-month log inflation differential. The difference in outcomes cannot be attributed to just one source of change.

## Where the models missed

The **largest individual monthly excess squared-loss contributions** occurred around:
- **Phase 1 PPP:** November 2022, excess squared loss ≈ 0.000487 versus RW.
- **Phase 1 Macro:** November 2022, excess squared loss ≈ 0.000467.
- **Original PPP:** December 2022, excess squared loss ≈ 0.000681.
- **Original Macro:** December 2022, excess squared loss ≈ 0.000628.

In April 2025, the actual monthly log return was approximately **−0.05813**, while all four regressions forecast changes much closer to zero. That illustrates why apparently reasonable conditional-mean predictions can struggle to anticipate sharp currency movements, but this single event does not by itself explain the full test-period ranking.

## Data provenance and exceptions

- Phase 1: [FRED EXSZUS](https://fred.stlouisfed.org/series/EXSZUS), [CPIAUCNS](https://fred.stlouisfed.org/series/CPIAUCNS), and [Swiss HICP](https://fred.stlouisfed.org/series/CP0000CHM086NEST).
- Phase 2: local instructor-supplied `ppp_m.csv` used to construct lagged inflation, market excess return, broad-dollar, oil and gold regressors. The source CSV is **not uploaded**, subject to course private-use restrictions.
- **October 2025 U.S. CPI gap:** December 2025's two-month-lagged inflation predictor could not be formed from a missing October 2025 U.S. CPI observation. The notebook applied and logged a last-available-predictor carry-forward from the prior forecast month (based on September 2025 inflation). The original CPI level was **not fabricated**. See [missing_data_log.csv](missing_data_log.csv).
- Latest-vintage data and unverified publication calendars mean that the study is **pseudo-out-of-sample**, not an authenticated real-time simulation.

## Methodological limitations

- The original five-factor specification was historically selected using full-sample information; **reusing it does not make this a completely independent validation of model selection**, even when every regressor is lagged.
- Forecast-loss differences have not been subjected to robust significance tests. Inference should account for time-series dependence and the nested nature of some forecast specifications.
- The different Swiss inflation series, inflation horizons, and training-sample lengths complicate causal interpretations of Phase 1 versus Phase 2 performance.
- Reviewing these 76 months before changing specifications makes subsequent tuning **exploratory**. A new untouched evaluation sample or proper nested design would be needed for an independent confirmatory claim.

## Reproduce and extend

Open the [Colab notebook](../CHF_USD_Forecast_Lab_Colab.ipynb), or use the [Python scripts](../python/). The notebook's code cells show and explain the forecasts and plots inline. Its course CSV upload step accepts a Colab-renamed CSV such as `ppp_m (3).csv`.

Artifacts in this folder:
- [combined_scorecard.csv](combined_scorecard.csv): complete five-model performance table.
- [combined_forecasts.csv](combined_forecasts.csv): forecast-level observations and predictions for all 76 months.
- [missing_data_log.csv](missing_data_log.csv): documented 2025 inflation-predictor exception.

**Suggested next phase, not yet conducted:** (1) HAC-robust loss-differential confidence intervals and suitable nested-model tests; (2) an actual release-calendar/vintage audit; (3) coefficient stability and period-specific loss attribution; and (4) out-of-sample robustness on a new preselected evaluation design. These are research proposals, **not completed findings**.
