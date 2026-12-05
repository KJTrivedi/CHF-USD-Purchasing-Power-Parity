"""Phase 1: download and snapshot three public monthly series from FRED."""
from __future__ import annotations

import hashlib
from datetime import datetime, timezone
from pathlib import Path
from urllib.request import urlopen

import numpy as np
import pandas as pd

from common import DATA, RAW, ensure_dirs, lag, log_change, TEST_MONTHS

SERIES = {
    "fx": ("EXSZUS", "Federal Reserve Board via FRED"),
    "us_cpi": ("CPIAUCNS", "U.S. Bureau of Labor Statistics via FRED"),
    "swiss_hicp": ("CP0000CHM086NEST", "Eurostat via FRED"),
}

def pull_series(name: str, series_id: str, provider: str):
    path = RAW / f"{series_id}.csv"
    url = f"https://fred.stlouisfed.org/graph/fredgraph.csv?id={series_id}"
    if not path.exists():
        try:
            with urlopen(url, timeout=60) as response:
                content = response.read()
            if not content:
                raise ValueError("FRED response was empty")
            path.write_bytes(content)
        except Exception:
            path.unlink(missing_ok=True)
            raise

    data = pd.read_csv(path, na_values=[".", ""])
    if series_id not in data.columns:
        raise ValueError(
            f"Expected {series_id} in {path}. "
            "Check the downloaded CSV file."
        )
    # FRED exports the date field as DATE or observation_date depending on endpoint.
    dates = pd.to_datetime(data.iloc[:, 0], errors="raise")
    values = pd.to_numeric(data[series_id], errors="coerce")
    index = pd.DatetimeIndex(dates).to_period("M").to_timestamp()
    if index.duplicated().any():
        raise ValueError(f"Duplicate monthly dates in {series_id}.")
    series = pd.Series(values.to_numpy(dtype=float), index=index, name=name)
    metadata = {
        "series_id": series_id,
        "series_name": name,
        "provider": provider,
        "source_url": url,
        "local_snapshot": path.relative_to(DATA.parent).as_posix(),
        "snapshot_file_time_utc": datetime.fromtimestamp(
            path.stat().st_mtime, timezone.utc
        ).isoformat(),
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        "first_observation": index.min().date().isoformat(),
        "last_observation": index.max().date().isoformat(),
    }
    return series, metadata

def main() -> None:
    ensure_dirs()
    dates = pd.date_range("1970-01-01", "2026-04-01", freq="MS")
    frame = pd.DataFrame(index=dates)
    metadata = []
    for name, (series_id, provider) in SERIES.items():
        s, record = pull_series(name, series_id, provider)
        frame[name] = s.reindex(frame.index)
        metadata.append(record)
    pd.DataFrame(metadata).to_csv(DATA / "source_manifest.csv", index=False)

    # EXSZUS is CHF per USD. Positive return = CHF depreciation.
    frame["ret"] = log_change(frame["fx"])
    swiss_infl_yoy = log_change(frame["swiss_hicp"], 12)
    us_infl_yoy = log_change(frame["us_cpi"], 12)
    frame["infl_diff"] = lag(swiss_infl_yoy - us_infl_yoy, 2)
    frame["fx_lag"] = lag(frame["ret"], 2)

    model_input = frame[["ret", "infl_diff", "fx_lag"]].rename_axis("date").reset_index()
    model_input.to_csv(DATA / "model_input.csv", index=False)
    test = model_input[model_input["date"].isin(TEST_MONTHS)]
    if len(test) != 76 or test[["ret", "infl_diff", "fx_lag"]].isna().any().any():
        raise ValueError(
            "Public-data series do not provide all 76 valid Jan 2020–Apr 2026 months. "
            "Inspect data/source_manifest.csv and the raw data."
        )
    complete = model_input[["ret", "infl_diff", "fx_lag"]].notna().all(axis=1)
    train_count = int((complete & (model_input["date"] < TEST_MONTHS[0])).sum())
    print(f"Phase 1 input built. First usable month: {model_input.loc[complete, 'date'].min().date()}")
    print(f"Complete training months through Dec 2019: {train_count}")
    print(f"Validation months: {len(test)}")

if __name__ == "__main__":
    main()
