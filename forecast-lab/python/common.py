"""Shared utilities for CHF/USD Forecast Lab (Python implementation)."""
from __future__ import annotations

from pathlib import Path
import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
RAW = DATA / "raw"
REPORTS = ROOT / "reports"
START = pd.Timestamp("2020-01-01")
END = pd.Timestamp("2026-04-01")
TEST_MONTHS = pd.date_range(START, END, freq="MS")

def ensure_dirs() -> None:
    RAW.mkdir(parents=True, exist_ok=True)
    REPORTS.mkdir(parents=True, exist_ok=True)

def lag(series: pd.Series, months: int = 2) -> pd.Series:
    return series.shift(months)

def log_change(series: pd.Series, periods: int = 1) -> pd.Series:
    series = pd.to_numeric(series, errors="coerce").astype(float)
    series = series.where(series > 0)
    return np.log(series).diff(periods)

def validate_test(dates: pd.Series | pd.DatetimeIndex) -> None:
    parsed = pd.DatetimeIndex(pd.to_datetime(dates))
    if len(parsed) != 76 or not parsed.equals(TEST_MONTHS):
        raise ValueError(
            "Expected exactly 76 monthly forecasts, Jan 2020 through Apr 2026. "
            f"Found {len(parsed)}, from {parsed.min()} to {parsed.max()}."
        )

def ols_predict(training: pd.DataFrame, observation: pd.Series, features: list[str]) -> float:
    """OLS with intercept via NumPy least squares; no scikit-learn required."""
    x = training[features].to_numpy(dtype=float)
    y = training["ret"].to_numpy(dtype=float)
    design = np.column_stack([np.ones(len(x)), x])
    if np.linalg.matrix_rank(design) < design.shape[1]:
        raise ValueError(f"Rank-deficient training regression: {features}")
    coefficients, *_ = np.linalg.lstsq(design, y, rcond=None)
    target_x = np.r_[1.0, observation[features].to_numpy(dtype=float)]
    return float(target_x @ coefficients)

def score_predictions(forecasts: pd.DataFrame, models: list[str]) -> tuple[pd.DataFrame, pd.DataFrame]:
    residuals = forecasts[models].sub(forecasts["actual"], axis=0)
    rw_mse = float(np.mean(residuals["RW"] ** 2))
    if not np.isfinite(rw_mse) or rw_mse <= 0:
        raise ValueError("Invalid random-walk MSE")
    rows = []
    for model in models:
        error = residuals[model].to_numpy(dtype=float)
        mse = float(np.mean(error**2))
        rows.append({
            "model": model,
            "months": len(error),
            "MAE": float(np.mean(np.abs(error))),
            "MSE": mse,
            "RMSE": float(np.sqrt(mse)),
            "RMSE_vs_RW": float(np.sqrt(mse / rw_mse)),
            "MSE_vs_RW": float(mse / rw_mse),
        })
    return pd.DataFrame(rows), residuals

def plot_scorecard(forecasts: pd.DataFrame, residuals: pd.DataFrame,
                   comparison_models: list[str], filename: Path,
                   title: str) -> None:
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    figure, axis = plt.subplots(figsize=(12, 6.8))
    benchmark = residuals["RW"].to_numpy(dtype=float) ** 2
    for model in comparison_models:
        cumulative = np.cumsum(residuals[model].to_numpy(dtype=float) ** 2 - benchmark)
        axis.plot(forecasts["date"], cumulative, linewidth=2, label=model)
    axis.axhline(0, linestyle="--", color="gray", linewidth=1)
    axis.set(title=title, xlabel="Forecast month",
             ylabel="Cumulative squared error minus random walk")
    axis.legend(loc="upper left")
    axis.grid(alpha=0.2)
    figure.autofmt_xdate()
    figure.tight_layout()
    figure.savefig(filename, dpi=140)
    plt.close(figure)
