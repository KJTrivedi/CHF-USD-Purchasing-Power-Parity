# CHF/USD Purchasing Power Parity: Empirical Test and Forecasting

A Financial Econometrics research project at the University of Houston investigating whether relative purchasing power parity (PPP) explains monthly CHF/USD exchange-rate changes and whether adding financial-market variables improves out-of-sample forecasts.

**Author:** Krishna Trivedi  
**Study period:** December 1974–April 2026 (monthly data; 616 monthly changes)  
**Implementation:** R

## Research question

Can an expanded exchange-rate model explain much of the historical variation in CHF/USD without delivering a statistically significant forecasting advantage?

## Reported results

| Measure | Result |
| --- | --- |
| Baseline monthly PPP regression R² | 0.105% |
| Augmented regression R² | 66.50% |
| AR(1) out-of-sample level MSE | 0.0002349722 |
| Augmented PPP out-of-sample level MSE | 0.0002438455 |
| Random walk out-of-sample level MSE | 0.0002528761 |
| AR(1) MSE reduction vs. random walk | 7.08% |

The sample rejects the baseline monthly relative PPP restrictions. The augmented model includes the inflation differential, market risk premium, broad US dollar index changes, oil changes, and gold changes. All reported pairwise forecast-accuracy tests have p-values above 0.05, so the numerical forecast ranking does **not** establish statistically significant superiority.

## How to run the analysis

### Prerequisites

1. Install a recent version of [R](https://cran.r-project.org/). [RStudio Desktop](https://posit.co/download/rstudio-desktop/) is optional but recommended.
2. Obtain an **authorized** copy of the course dataset, `ppp_m.csv`. It is not included in this public repository because redistribution permission has not been confirmed.
3. Download or clone this repository. To clone it using Git:

   ```bash
   git clone https://github.com/KJTrivedi/CHF-USD-Purchasing-Power-Parity.git
   cd CHF-USD-Purchasing-Power-Parity
   ```

   Alternatively, click **Code → Download ZIP** on GitHub and extract the folder.

### Run in RStudio

1. Open `CHF_USD_PPP_Project.R` in RStudio.
2. Install the four required CRAN packages once. You can run:

   ```r
   install.packages(c("strucchange", "sandwich", "lmtest", "forecast"))
   ```

   The script itself also calls `install.packages()` at the beginning, so running the entire script may repeat the installation step. To avoid reinstalling them, comment out the installation block after your first successful installation.
3. Run the script with **Source** in RStudio, or use the R console:

   ```r
   source("CHF_USD_PPP_Project.R")
   ```

   If you use `source()`, first set your R working directory to the folder containing the script, or provide the full file path.
4. When the file-selection dialog appears, select your authorized `ppp_m.csv` file. The script currently uses `read.csv(file.choose(), check.names = FALSE)`, so it **does not require the CSV to be in the same folder**.
5. Review the printed regressions, diagnostics, statistical tests and forecast comparisons in the R console. Graphs should appear in the RStudio Plots pane or your active R graphics device. The script does not automatically export figures or results files.

### Input format

The script expects a CSV with a `Date` column formatted as `MM/DD/YYYY`, plus these columns (case-sensitive):

| Column | Used for |
| --- | --- |
| `CHF_USD` | Swiss francs per US dollar |
| `CPI_US` | US consumer price index |
| `CPI_SWIT` | Swiss consumer price index |
| `TWEX_BROAD` | Broad US dollar index |
| `Crude_WTI_Oil` | WTI crude oil series |
| `Gold` | Gold series |

The augmented model also uses market-risk-premium data from other dataset columns. Use the **original course CSV with its full column set** rather than creating a shortened file from this table.

The PPP inflation differential in the current script is calculated as:

```r
ppp$Inflation_Diff <- ppp$I_SWIT - ppp$I_US
```

This matches the CHF-per-USD quote and a theoretical PPP slope of +1.

### Troubleshooting

- **Package not found:** Run the `install.packages(...)` command above and rerun the script.
- **File chooser cannot open / CSV not found:** Run in an interactive R or RStudio session and select the actual course CSV when prompted. In a noninteractive session, replace `file.choose()` with a readable CSV path.
- **Object or column not found:** Confirm you selected `ppp_m.csv`, retained the original dataset columns and used the expected spelling/capitalization.
- **Dates are missing or malformed:** Confirm the CSV uses month/day/year dates as expected by `as.Date(..., format = "%m/%d/%Y")`.
- **Numbers differ from the presentation:** The revised inflation sign has not been independently rerun, and the project includes full-sample variable selection. Do not assume that running the file reproduces every figure without validating the outputs.

## Code and data

- `CHF_USD_PPP_Project.R`: original course analysis script, including regression diagnostics, robustness testing and forecasting.
- Data input: `ppp_m.csv`, a course-provided dataset **not redistributed here** pending confirmation of permission.

**Reproduction status:** The source code is shared as an original research artifact and has not been independently re-executed or certified to reproduce every published statistic in this repository. The script now defines the inflation differential as Swiss minus US inflation, consistent with the final presentation and the CHF-per-USD quote. This change has not been independently re-executed, so end-to-end reproducibility and reported statistics remain unverified.

## Methodological limitations

- Predictors in the augmented model were selected using the full sample, including validation years, introducing **look-ahead bias** into the forecast comparison. Estimating coefficients only on the training period does not remove this selection bias.
- Contemporaneous broad US dollar index changes overlap economically with changes in CHF/USD, so the augmented model's high in-sample R² should not be interpreted as causal evidence or out-of-sample forecasting performance.
- The training period is January 1975–December 2019 (540 observations); the validation period is January 2020–April 2026 (76 observations).

## Next steps

1. Rerun the revised script and confirm the PPP coefficients, figures and reported statistics against the final presentation.
2. Move variable selection entirely inside the training sample.
3. Rerun the complete workflow and compare independently reproducible forecast errors.

**Main takeaway:** Explanatory power on historical financial data is not equivalent to reliable out-of-sample forecasting performance.

## Python Forecast Lab extension (December 2026)

The [CHF/USD Forecast Lab](forecast-lab/README.md) extends the original study with expanding-window one-month-ahead comparisons on **76 months (January 2020–April 2026)**. It includes [a Colab notebook](forecast-lab/CHF_USD_Forecast_Lab_Colab.ipynb), [Python source](forecast-lab/python/), and [results with a methodological audit](forecast-lab/results/README.md). **The no-change random walk had the lowest observed MSE** among the five tested models. No formal significance test has yet been completed; these results are pseudo-out-of-sample and have not been independently rerun from the raw datasets.
