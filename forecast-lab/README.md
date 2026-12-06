# CHF/USD Forecast Lab — Python

This is the **Python version** of the forecasting extension to the original CHF/USD Purchasing Power Parity research. It compares a lagged PPP-only model, a small lagged macro model, and a no-change random walk on the same expanding-window, one-month-ahead test period.

**Target:** Monthly log change in [EXSZUS](https://fred.stlouisfed.org/series/EXSZUS), **CHF per U.S. dollar**. Positive log change means CHF depreciation relative to USD.

**Forecast evaluation:** January 2020–April 2026, **76 monthly forecasts**. The first model is fitted using data through December 2019; models are re-estimated with each subsequent month.

## Getting started (Python)

Requirements: Python 3.10 or later, internet access for the first FRED download, and the Python packages in `requirements.txt`.

From the **forecast-lab** directory, run:

```bash
python -m pip install -r requirements.txt
python python/01_build_data.py
python python/02_walk_forward.py
```

On Windows, `py` may be substituted for `python`. Run these commands from the `forecast-lab` folder (not the repository's top level).

The first script downloads and **caches** FRED CSV snapshots in `data/raw/`, records SHA-256 hashes and data provenance in `data/source_manifest.csv`, and builds `data/model_input.csv`. Subsequent runs use the local snapshots unless you intentionally remove them. The second script writes the forecasts and scorecard.

## Phase 1: Public-data benchmark

| Input | FRED series | Source |
| --- | --- | --- |
| FX: CHF per USD, monthly average | [EXSZUS](https://fred.stlouisfed.org/series/EXSZUS) | Federal Reserve Board |
| U.S. CPI | [CPIAUCNS](https://fred.stlouisfed.org/series/CPIAUCNS) | U.S. Bureau of Labor Statistics |
| Swiss HICP | [CP0000CHM086NEST](https://fred.stlouisfed.org/series/CP0000CHM086NEST) | Eurostat |

The Swiss HICP series is a public-data proxy, **not necessarily the Swiss CPI used in the class project**. Its shorter availability reduces the training sample; the script prints the first usable observation and initial training count.

- **Random walk (RW):** Next month's log exchange-rate change = 0.
- **PPP:** OLS regression of exchange-rate log changes on Swiss minus U.S. **year-over-year** log inflation, lagged two months.
- **Macro:** The PPP predictor plus the CHF/USD log change lagged two months.

The scripts use a conservative `t-2` predictor timing convention. Because FRED offers the **latest vintage**, these are **pseudo-out-of-sample** results, not verified real-time forecasts.

### Phase 1 outputs

- `reports/forecasts.csv`: dates, actual changes, and the three predictions
- `reports/scorecard.csv`: 76-month MAE, MSE, RMSE and relative error metrics
- `reports/forecast_scorecard.png`: cumulative squared error of PPP and Macro minus RW
- `reports/training_counts.csv`: expanding-window training sample sizes

For the chart, **negative cumulative error difference means the model has less accumulated squared forecast error than RW** through that month. It does not imply a statistically significant advantage.

## Phase 2: The original five-predictor macro model

The original saved R script uses:
```
ret ~ Inflation_Diff + Mkt_RF + USD_Change + Oil_Change + Gold_Change
```

The Python implementation ports these five **feature definitions** from the course CSV, shifts each feature **two months before the forecast target**, and refits the model on an expanding sample. It also includes `OriginalPPP` (original monthly CPI inflation differential alone) as a useful control.

Phase 2 uses exactly the **same FRED target returns and the same 76 forecast dates as Phase 1**; it does not silently drop test months. The older reported full-sample model fit and earlier forecasting results are **not** treated as valid performance estimates for this new study.

Place an **authorized local** copy of the instructor-provided `ppp_m.csv` in `forecast-lab/data/ppp_m.csv`. The instructor's course materials describe this data as private-use material, so it is intentionally **not committed to the repository**.

Then run:

```bash
python python/03_phase2_original_macro.py
```

### Phase 2 outputs

- `reports/phase2_forecasts.csv`
- `reports/combined_forecasts.csv`
- `reports/combined_scorecard.csv`
- `reports/combined_forecast_scorecard.png`
- `reports/phase2_training_counts.csv`

The `combined_scorecard.csv` covers **RW, PPP, Macro, OriginalPPP, OriginalMacro** on the identical test sample.

## Important comparability and inference limitations

1. **Phase 1 inflation ≠ Phase 2 inflation.** Phase 1 uses year-over-year Swiss HICP minus U.S. CPI; Phase 2 uses the original class dataset's one-month Swiss CPI minus U.S. CPI log inflation.
2. A two-month publication lag is a conservative assumption, not verified release-time availability. Confirm **release calendars and historical data vintages** before describing the experiment as real-time.
3. Estimation uses only observations **before** the target month; each target month's predictors are lagged by two months.
4. Do not choose or revise models after inspecting the January 2020–April 2026 scorecard and then reuse that period as an independent validation set. Establish a new untouched holdout if you change the specifications.
5. No model performance numbers are asserted in this README. Run and audit the scripts first.

## Legacy R version

The original RStudio implementation remains in `R/` as a **legacy reference**. For this forecast lab, use the Python scripts in `python/`. The original course PPP analysis remains separately available in the repository root.

## Running checklist

1. Run `python/01_build_data.py` and verify the FRED snapshots and complete input months.
2. Run `python/02_walk_forward.py` and confirm **all three models have 76 forecasts**.
3. Inspect `reports/scorecard.csv` and `reports/forecast_scorecard.png`.
4. Add your local course CSV and run `python/03_phase2_original_macro.py`.
5. Inspect `reports/combined_scorecard.csv` and the combined chart. Explain the relative error metrics without claiming statistical significance from ranking alone.

## Completed 76-month results (December 2026)

- [Colab notebook — full analysis in Python](CHF_USD_Forecast_Lab_Colab.ipynb) (displays scorecards and plots inline; original R scripts retained as references)
- [Audited results and limitations](results/README.md)
- [Five-model scorecard](results/combined_scorecard.csv)
- [Monthly predictions, January 2020–April 2026](results/combined_forecasts.csv)

**Observed result:** The no-change random walk has the lowest MSE over the 76 common forecast months. The PPP and macro regressions did not beat it on this metric. These are numerical comparisons, not significance-tested claims. The results are pseudo-out-of-sample and include a documented December 2025 last-available-inflation-predictor exception.
