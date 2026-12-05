"""Phase 2: original macro predictors lagged two months; same FRED target."""
from __future__ import annotations

import numpy as np
import pandas as pd
from common import (
    DATA, REPORTS, TEST_MONTHS, ensure_dirs, lag, log_change,
    ols_predict, plot_scorecard, score_predictions, validate_test,
)

COURSE_DATA = DATA / "ppp_m.csv"
ORIGINAL_FEATURES = [
    "orig_infl_diff_lag2", "Mkt_RF_lag2", "USD_Change_lag2",
    "Oil_Change_lag2", "Gold_Change_lag2",
]
REQUIRED = [
    "Date", "CHF_USD", "CPI_US", "CPI_SWIT",
    "TWEX_BROAD", "Crude_WTI_Oil", "Gold", "Mkt_RF",
]

def main() -> None:
    ensure_dirs()
    if not COURSE_DATA.exists():
        raise FileNotFoundError(
            "Place your authorized course copy at forecast-lab/data/ppp_m.csv. "
            "Do not publish the course dataset."
        )
    if not (REPORTS / "forecasts.csv").exists():
        raise FileNotFoundError("Run Python Phase 1 before Phase 2.")

    course = pd.read_csv(COURSE_DATA)
    missing = sorted(set(REQUIRED) - set(course.columns))
    if missing:
        raise ValueError(f"Course CSV missing required columns: {missing}")
    course["date"] = pd.to_datetime(course["Date"], errors="raise")
    course = course.sort_values("date")
    course["date"] = course["date"].dt.to_period("M").dt.to_timestamp()
    if course["date"].duplicated().any():
        raise ValueError("Duplicate monthly dates in the course CSV.")
    course = course.set_index("date").reindex(
        pd.date_range("1974-12-01", "2026-04-01", freq="MS")
    )
    # Original month-over-month CPI inflation and market definitions.
    original_infl = log_change(course["CPI_SWIT"]) - log_change(course["CPI_US"])
    features = pd.DataFrame(index=course.index)
    features["orig_infl_diff_lag2"] = lag(original_infl, 2)
    features["Mkt_RF_lag2"] = lag(pd.to_numeric(course["Mkt_RF"], errors="coerce"), 2)
    features["USD_Change_lag2"] = lag(log_change(course["TWEX_BROAD"]), 2)
    features["Oil_Change_lag2"] = lag(log_change(course["Crude_WTI_Oil"]), 2)
    features["Gold_Change_lag2"] = lag(log_change(course["Gold"]), 2)
    features.index.name = "date"

    # Hold the target and test months fixed across both phases.
    base = pd.read_csv(DATA / "model_input.csv", parse_dates=["date"])
    base = base.set_index("date")
    combined = base.join(features, how="left").sort_index()
    previous = pd.read_csv(REPORTS / "forecasts.csv", parse_dates=["date"])
    validate_test(previous["date"])
    current_targets = combined.loc[TEST_MONTHS, "ret"].to_numpy(dtype=float)
    if not np.allclose(previous["actual"], current_targets, rtol=0, atol=1e-12):
        raise ValueError("Phase 2 target values differ from Phase 1.")
    if combined.loc[TEST_MONTHS, ["ret"] + ORIGINAL_FEATURES].isna().any().any():
        raise ValueError(
            "Required Phase 2 predictor values are missing for test months. "
            "Do not silently shorten the 76-month validation period."
        )

    originals = []
    train_counts = []
    required_for_fit = ["ret"] + ORIGINAL_FEATURES
    for date in TEST_MONTHS:
        training = combined.loc[combined.index < date].dropna(
            subset=required_for_fit
        )
        if len(training) < 60:
            raise ValueError(f"Fewer than 60 training months for {date}")
        row = combined.loc[date]
        originals.append({
            "date": date,
            "OriginalPPP": ols_predict(
                training, row, ["orig_infl_diff_lag2"]
            ),
            "OriginalMacro": ols_predict(
                training, row, ORIGINAL_FEATURES
            ),
        })
        train_counts.append({
            "date": date, "training_observations": len(training),
        })
    final = previous.merge(pd.DataFrame(originals), on="date", validate="one_to_one")
    validate_test(final["date"])
    model_names = ["RW", "PPP", "Macro", "OriginalPPP", "OriginalMacro"]
    score, errors = score_predictions(final, model_names)
    final.to_csv(REPORTS / "combined_forecasts.csv", index=False)
    final[["date", "actual", "RW", "OriginalPPP", "OriginalMacro"]].to_csv(
        REPORTS / "phase2_forecasts.csv", index=False
    )
    score.to_csv(REPORTS / "combined_scorecard.csv", index=False)
    pd.DataFrame(train_counts).to_csv(
        REPORTS / "phase2_training_counts.csv", index=False
    )
    plot_scorecard(
        final, errors, ["PPP", "Macro", "OriginalPPP", "OriginalMacro"],
        REPORTS / "combined_forecast_scorecard.png",
        "CHF per USD: Phase 1 and Phase 2 forecasts",
    )
    print(score.to_string(index=False))
    print("Saved combined scorecard for the same 76 months.")

if __name__ == "__main__":
    main()
