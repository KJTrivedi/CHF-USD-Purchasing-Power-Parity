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

## Code and data

- `CHF_USD_PPP_Project.R`: original course analysis script, including regression diagnostics, robustness testing and forecasting.
- Data input: `ppp_m.csv`, a course-provided dataset **not redistributed here** pending confirmation of permission.

The existing script prompts for the CSV with `file.choose()`. It uses the R packages `strucchange`, `sandwich`, `lmtest` and `forecast`; the script includes an installation command. Execute it in an R session after obtaining the authorized data.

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
