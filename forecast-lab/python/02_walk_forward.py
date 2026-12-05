"""Phase 1: expanding-window one-month-ahead forecasting (76 months)."""
from __future__ import annotations

import pandas as pd
from common import (
    DATA, REPORTS, TEST_MONTHS, ensure_dirs,
    ols_predict, plot_scorecard, score_predictions, validate_test,
)

def main() -> None:
    ensure_dirs()
    d = pd.read_csv(DATA / "model_input.csv", parse_dates=["date"])
    d = d.sort_values("date").reset_index(drop=True)
    test = d.loc[d["date"].isin(TEST_MONTHS)].copy()
    validate_test(test["date"])
    required = ["ret", "infl_diff", "fx_lag"]
    if test[required].isna().any().any():
        raise ValueError("Test-month predictors or returns are missing.")
    records = []
    counts = []
    for _, current in test.iterrows():
        # Each month uses realized historical returns strictly before the target date.
        train = d.loc[d["date"] < current["date"]].dropna(subset=required)
        if len(train) < 60:
            raise ValueError(f"Fewer than 60 training months for {current['date']}")
        records.append({
            "date": current["date"],
            "actual": current["ret"],
            "RW": 0.0,
            "PPP": ols_predict(train, current, ["infl_diff"]),
            "Macro": ols_predict(train, current, ["infl_diff", "fx_lag"]),
        })
        counts.append({
            "date": current["date"], "training_observations": len(train),
        })
    forecasts = pd.DataFrame(records)
    validate_test(forecasts["date"])
    score, errors = score_predictions(forecasts, ["RW", "PPP", "Macro"])
    forecasts.to_csv(REPORTS / "forecasts.csv", index=False)
    score.to_csv(REPORTS / "scorecard.csv", index=False)
    pd.DataFrame(counts).to_csv(REPORTS / "training_counts.csv", index=False)
    plot_scorecard(forecasts, errors, ["PPP", "Macro"],
                   REPORTS / "forecast_scorecard.png",
                   "CHF per USD: Phase 1 walk-forward forecasts")
    print(score.to_string(index=False))
    print("Saved 76 forecasts and Phase 1 scorecard.")

if __name__ == "__main__":
    main()
