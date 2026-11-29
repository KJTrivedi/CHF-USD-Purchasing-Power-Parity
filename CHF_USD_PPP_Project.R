# ============================================
# PPP RESEARCH PROJECT - CHF/USD
# Krishna Trivedi
# December 1974 - April 2026
# ============================================

# ============================================
# 0. INSTALL AND LOAD ALL PACKAGES
# ============================================

install.packages(c(
  "strucchange",
  "sandwich",
  "lmtest",
  "forecast"
))

library(strucchange)
library(sandwich)
library(lmtest)
library(forecast)

# ============================================
# 1. IMPORT DATA
# ============================================

ppp <- read.csv(file.choose(), check.names = FALSE)

# Fix empty/invalid column names
names(ppp) <- make.names(names(ppp), unique = TRUE)

# Inspect data
names(ppp)
head(ppp)
str(ppp)
# ============================================
# STEP 2: DATA PREPARATION
# PPP PROJECT - CHF/USD
# ============================================

# Convert dates
ppp$Date <- as.Date(ppp$Date, format = "%m/%d/%Y")

# Keep assigned period
ppp <- subset(
  ppp,
  Date >= as.Date("1974-12-01") &
    Date <= as.Date("2026-04-01")
)

# Sort chronologically
ppp <- ppp[order(ppp$Date), ]

# Calculate monthly log changes
ppp$e_f <- c(NA, diff(log(ppp$CHF_USD)))

ppp$I_US <- c(NA, diff(log(ppp$CPI_US)))

ppp$I_SWIT <- c(NA, diff(log(ppp$CPI_SWIT)))

# Inflation differential
ppp$Inflation_Diff <- ppp$I_US - ppp$I_SWIT

# Remove missing values for the PPP regression
ppp_clean <- ppp[
  complete.cases(ppp[, c(
    "e_f", "Inflation_Diff"
  )]), 
]

# Check results
head(ppp_clean[, c(
  "Date",
  "e_f",
  "I_US",
  "I_SWIT",
  "Inflation_Diff"
)])

# Number of usable observations
nrow(ppp_clean)

# ============================================
# A.1: VISUAL TEST OF PPP
# ============================================

# Fix empty column names
names(ppp_clean) <- make.names(names(ppp_clean), unique = TRUE)

# B.1: Run PPP regression
ppp_model <- lm(e_f ~ Inflation_Diff, data = ppp_clean)

# Display regression results
summary(ppp_model)

# Add estimated regression line to graph
plot(
  ppp_clean$Inflation_Diff,
  ppp_clean$e_f,
  main = "Relative PPP: CHF/USD",
  xlab = "US Inflation - Swiss Inflation",
  ylab = "CHF/USD Exchange Rate Change",
  pch = 19,
  col = "steelblue"
)

abline(a = 0, b = 1, col = "red", lwd = 2)
abline(ppp_model, col = "darkgreen", lwd = 2)

legend(
  "topright",
  legend = c("Theoretical PPP", "Estimated Regression"),
  col = c("red", "darkgreen"),
  lwd = 2,
  bty = "n"
)

# Display initial regression
summary(ppp_model)

# ============================================
# B.2: OUTLIER DETECTION
# ============================================

# Standardized residuals
std_resid <- rstandard(ppp_model)

# Leverage
leverage <- hatvalues(ppp_model)

# Cook's Distance
cooks_d <- cooks.distance(ppp_model)

# Sample size and number of parameters
n <- nobs(ppp_model)
k <- length(coef(ppp_model))

# Thresholds
resid_threshold <- 3
leverage_threshold <- 2 * k / n
cooks_threshold <- 4 / n

# Count potential outliers
cat("Standardized residual outliers:",
    sum(abs(std_resid) > resid_threshold), "\n")

cat("High leverage observations:",
    sum(leverage > leverage_threshold), "\n")

cat("High Cook's D observations:",
    sum(cooks_d > cooks_threshold), "\n")

# Plot diagnostics
par(mfrow = c(3, 1))

plot(std_resid,
     main = "Standardized Residuals",
     ylab = "Standardized Residual",
     pch = 19)
abline(h = c(-3, 3), col = "red", lty = 2)

plot(leverage,
     main = "Leverage",
     ylab = "Leverage",
     pch = 19)
abline(h = leverage_threshold, col = "red", lty = 2)

plot(cooks_d,
     main = "Cook's Distance",
     ylab = "Cook's D",
     pch = 19)
abline(h = cooks_threshold, col = "red", lty = 2)

par(mfrow = c(1, 1))

# ============================================
# B.3: QLR STRUCTURAL BREAK TEST
# ============================================

# Calculate sequence of F-statistics
qlr_test <- Fstats(
  e_f ~ Inflation_Diff,
  data = ppp_clean,
  from = 0.15,
  to = 0.85
)

# Perform sup-F (QLR) test
qlr_result <- sctest(qlr_test, type = "supF")

# Display results
print(qlr_result)

# Plot F-statistics over time
plot(
  qlr_test,
  main = "QLR Structural Break Test: CHF/USD"
)

# Find approximate break date
break_index <- which.max(qlr_test$Fstats) +
  floor(0.15 * nrow(ppp_clean))

cat(
  "Approximate break date:",
  as.character(ppp_clean$Date[break_index]),
  "\n"
)

# ============================================
# B.4: JARQUE-BERA NORMALITY TEST
# ============================================

# Extract regression residuals
resid_ppp <- residuals(ppp_model)

# Number of observations
n <- length(resid_ppp)

# Calculate skewness
skewness <- mean(
  (resid_ppp - mean(resid_ppp))^3
) / mean(
  (resid_ppp - mean(resid_ppp))^2
)^1.5

# Calculate kurtosis
kurtosis <- mean(
  (resid_ppp - mean(resid_ppp))^4
) / mean(
  (resid_ppp - mean(resid_ppp))^2
)^2

# Jarque-Bera statistic
JB <- (n / 6) * (
  skewness^2 + (kurtosis - 3)^2 / 4
)

# P-value using Chi-Square(2)
JB_pvalue <- pchisq(
  JB,
  df = 2,
  lower.tail = FALSE
)

# Display results
cat("Skewness:", skewness, "\n")
cat("Kurtosis:", kurtosis, "\n")
cat("Jarque-Bera Statistic:", JB, "\n")
cat("P-value:", JB_pvalue, "\n")

# Histogram of residuals
hist(
  resid_ppp,
  breaks = 30,
  probability = TRUE,
  main = "Distribution of PPP Regression Residuals",
  xlab = "Residuals",
  col = "lightblue"
)

# Overlay normal distribution
curve(
  dnorm(
    x,
    mean = mean(resid_ppp),
    sd = sd(resid_ppp)
  ),
  add = TRUE,
  col = "red",
  lwd = 2
)

# ============================================
# B.5: HETEROSKEDASTICITY TESTS
# ============================================

# --------------------------------------------
# TEST 1: WHITE LM TEST
# --------------------------------------------

# Squared residuals
ppp_clean$resid_sq <- residuals(ppp_model)^2

# Auxiliary regression
white_model <- lm(
  resid_sq ~ Inflation_Diff + I(Inflation_Diff^2),
  data = ppp_clean
)

# LM statistic = n * R-squared
white_LM <- nobs(white_model) *
  summary(white_model)$r.squared

# Degrees of freedom = 2
white_pvalue <- pchisq(
  white_LM,
  df = 2,
  lower.tail = FALSE
)

cat("WHITE LM TEST\n")
cat("LM Statistic:", white_LM, "\n")
cat("P-value:", white_pvalue, "\n\n")

# --------------------------------------------
# TEST 2: GOLDFELD-QUANDT TEST
# --------------------------------------------

gq_result <- gqtest(
  ppp_model,
  order.by = ~ Inflation_Diff,
  data = ppp_clean,
  fraction = 0.2,
  alternative = "two.sided"
)

print(gq_result)

# ============================================
# B.6: LJUNG-BOX TESTS
# SQUARED RESIDUALS
# ============================================

# Extract squared residuals
squared_resid <- residuals(ppp_model)^2

# Ljung-Box test with 4 lags
LB_4 <- Box.test(
  squared_resid,
  lag = 4,
  type = "Ljung-Box"
)

# Ljung-Box test with 12 lags
LB_12 <- Box.test(
  squared_resid,
  lag = 12,
  type = "Ljung-Box"
)

# Display results
cat("LJUNG-BOX TEST: 4 LAGS\n")
print(LB_4)

cat("\nLJUNG-BOX TEST: 12 LAGS\n")
print(LB_12)

# Plot autocorrelation of squared residuals
acf(
  squared_resid,
  lag.max = 24,
  main = "ACF of Squared Residuals: CHF/USD"
)

# ============================================
# B.7: BREUSCH-GODFREY LM TESTS
# ============================================

# Breusch-Godfrey test: 4 lags
BG_4 <- bgtest(
  ppp_model,
  order = 4,
  type = "Chisq"
)

# Breusch-Godfrey test: 12 lags
BG_12 <- bgtest(
  ppp_model,
  order = 12,
  type = "Chisq"
)

# Display results
cat("BREUSCH-GODFREY TEST: 4 LAGS\n")
print(BG_4)

cat("\nBREUSCH-GODFREY TEST: 12 LAGS\n")
print(BG_12)

# Plot autocorrelation of residuals
acf(
  residuals(ppp_model),
  lag.max = 24,
  main = "ACF of PPP Regression Residuals: CHF/USD"
)

# ============================================
# B.8: DURBIN-WATSON TEST
# ============================================

# Durbin-Watson test
DW_result <- dwtest(
  ppp_model,
  alternative = "two.sided"
)

# Display results
print(DW_result)

# Calculate first-order residual correlation
resid_ppp <- residuals(ppp_model)

lag1_corr <- cor(
  resid_ppp[-1],
  resid_ppp[-length(resid_ppp)]
)

cat(
  "First-order residual autocorrelation:",
  lag1_corr,
  "\n"
)

# ============================================
# B.9: FORMAL PPP HYPOTHESIS TESTS
# ============================================

# Extract coefficients and standard errors
b <- coef(ppp_model)
se <- summary(ppp_model)$coefficients[, 2]

# Degrees of freedom
df <- df.residual(ppp_model)

# --------------------------------------------
# TEST 1: INTERCEPT = 0
# --------------------------------------------

t_alpha <- b[1] / se[1]

p_alpha <- 2 * pt(
  abs(t_alpha),
  df = df,
  lower.tail = FALSE
)

cat("TEST: Alpha = 0\n")
cat("t-statistic:", t_alpha, "\n")
cat("p-value:", p_alpha, "\n\n")

# --------------------------------------------
# TEST 2: BETA = 1
# --------------------------------------------

t_beta <- (b[2] - 1) / se[2]

p_beta <- 2 * pt(
  abs(t_beta),
  df = df,
  lower.tail = FALSE
)

cat("TEST: Beta = 1\n")
cat("t-statistic:", t_beta, "\n")
cat("p-value:", p_beta, "\n\n")

# --------------------------------------------
# TEST 3: JOINT F-TEST
# H0: Alpha = 0 AND Beta = 1
# --------------------------------------------

# RSS from unrestricted regression
RSS_U <- sum(residuals(ppp_model)^2)

# RSS under restricted PPP model
# Under H0, predicted exchange-rate change
# equals inflation differential
RSS_R <- sum(
  (ppp_clean$e_f - ppp_clean$Inflation_Diff)^2
)

# Number of restrictions
q <- 2

# Calculate F-statistic
F_stat <- ((RSS_R - RSS_U) / q) /
  (RSS_U / df)

# Calculate p-value
F_pvalue <- pf(
  F_stat,
  df1 = q,
  df2 = df,
  lower.tail = FALSE
)

cat("JOINT F-TEST: Alpha = 0, Beta = 1\n")
cat("F-statistic:", F_stat, "\n")
cat("p-value:", F_pvalue, "\n")

# ============================================
# B.10: NEWEY-WEST STANDARD ERRORS
# ============================================

# Newey-West covariance matrix
# Use 12 monthly lags
NW_cov <- NeweyWest(
  ppp_model,
  lag = 12,
  prewhite = FALSE,
  adjust = TRUE
)

# Newey-West standard errors
NW_se <- sqrt(diag(NW_cov))

# Extract coefficient estimates
b <- coef(ppp_model)

# --------------------------------------------
# TEST 1: ALPHA = 0
# --------------------------------------------

NW_t_alpha <- b[1] / NW_se[1]

NW_p_alpha <- 2 * pnorm(
  abs(NW_t_alpha),
  lower.tail = FALSE
)

# --------------------------------------------
# TEST 2: BETA = 1
# --------------------------------------------

NW_t_beta <- (b[2] - 1) / NW_se[2]

NW_p_beta <- 2 * pnorm(
  abs(NW_t_beta),
  lower.tail = FALSE
)

# --------------------------------------------
# DISPLAY RESULTS
# --------------------------------------------

cat("NEWEY-WEST RESULTS (12 LAGS)\n\n")

cat("Alpha Estimate:", b[1], "\n")
cat("Alpha NW Standard Error:", NW_se[1], "\n")
cat("Alpha z-statistic:", NW_t_alpha, "\n")
cat("Alpha p-value:", NW_p_alpha, "\n\n")

cat("Beta Estimate:", b[2], "\n")
cat("Beta NW Standard Error:", NW_se[2], "\n")
cat("Beta z-statistic:", NW_t_beta, "\n")
cat("Beta p-value:", NW_p_beta, "\n")

# ============================================
# B.11: IN-SAMPLE MSE COMPARISON
# ============================================

# Number of observations
T <- nobs(ppp_model)

# --------------------------------------------
# PPP REGRESSION MSE
# --------------------------------------------

# Sum of squared residuals
RSS_PPP <- sum(residuals(ppp_model)^2)

# MSE = RSS / T
MSE_PPP <- RSS_PPP / T

# --------------------------------------------
# RANDOM WALK MSE
# --------------------------------------------

# Random walk predicts zero log exchange-rate change
RW_errors <- ppp_clean$e_f

RSS_RW <- sum(RW_errors^2)

MSE_RW <- RSS_RW / T

# --------------------------------------------
# COMPARE RESULTS
# --------------------------------------------

cat("IN-SAMPLE MSE COMPARISON\n\n")

cat("PPP Regression MSE:", MSE_PPP, "\n")
cat("Random Walk MSE:", MSE_RW, "\n\n")

# Percentage MSE improvement
improvement <- (
  (MSE_RW - MSE_PPP) / MSE_RW
) * 100

cat("PPP MSE Improvement (%):",
    improvement, "\n")

# Identify preferred model
if (MSE_PPP < MSE_RW) {
  cat("Lower in-sample MSE: PPP Regression\n")
} else {
  cat("Lower in-sample MSE: Random Walk\n")
}

# ============================================
# B.12: AUGMENTED PPP REGRESSION
# ============================================

# Calculate log changes from the original
# monthly level data
log_change <- function(x) {
  result <- rep(NA_real_, length(x))
  valid <- is.finite(x) & x > 0
  
  for (i in 2:length(x)) {
    if (valid[i] && valid[i - 1]) {
      result[i] <- log(x[i]) - log(x[i - 1])
    }
  }
  
  return(result)
}

# Create transformed financial variables
ppp$USD_Change <- log_change(ppp$TWEX_BROAD)
ppp$Oil_Change <- log_change(ppp$Crude_WTI_Oil)
ppp$Gold_Change <- log_change(ppp$Gold)

# Specify the full augmented model
aug_formula <- e_f ~ Inflation_Diff +
  Mkt_RF + SMB + HML + RMW + CMA + RF +
  USD_Change + Oil_Change + Gold_Change

# Use the same complete observations
# for subsequent model comparisons
aug_vars <- all.vars(aug_formula)

ppp_aug <- ppp[
  complete.cases(ppp[, aug_vars]),
]

# Estimate augmented regression
aug_model <- lm(
  aug_formula,
  data = ppp_aug
)

# Display results
summary(aug_model)

# Check sample size
cat("Augmented model observations:",
    nobs(aug_model), "\n")

# Compare R-squared values
cat("Original PPP R-squared:",
    summary(ppp_model)$r.squared, "\n")

cat("Augmented R-squared:",
    summary(aug_model)$r.squared, "\n")
# Fix empty column names in augmented dataset
names(ppp_aug) <- make.names(
  names(ppp_aug),
  unique = TRUE
)

# Run augmented PPP regression
aug_model <- lm(
  aug_formula,
  data = ppp_aug
)

# Display results
summary(aug_model)

# Check observations
nobs(aug_model)

# Compare R-squared
cat("Original PPP R-squared:",
    summary(ppp_model)$r.squared, "\n")

cat("Augmented R-squared:",
    summary(aug_model)$r.squared, "\n")
summary(aug_model)

nobs(aug_model)

summary(aug_model)$r.squared

# ============================================
# B.13: NEWEY-WEST ROBUST INFERENCE
# AUGMENTED PPP MODEL
# ============================================

# Calculate Newey-West covariance matrix
# Use 12 monthly lags, consistent with B.10
NW_aug_cov <- NeweyWest(
  aug_model,
  lag = 12,
  prewhite = FALSE,
  adjust = TRUE
)

# Conventional OLS results
OLS_results <- summary(aug_model)$coefficients

# Newey-West standard errors
NW_aug_se <- sqrt(diag(NW_aug_cov))

# Calculate asymptotic z-statistics
NW_aug_z <- coef(aug_model) / NW_aug_se

# Calculate two-sided p-values
NW_aug_p <- 2 * pnorm(
  abs(NW_aug_z),
  lower.tail = FALSE
)

# Create comparison table
B13_results <- data.frame(
  Variable = names(coef(aug_model)),
  Estimate = coef(aug_model),
  OLS_p = OLS_results[, 4],
  NW_SE = NW_aug_se,
  NW_z = NW_aug_z,
  NW_p = NW_aug_p,
  NW_Significant = NW_aug_p < 0.05
)

# Display results
print(
  B13_results,
  row.names = FALSE,
  digits = 5
)

# Identify significant explanatory variables
significant_vars <- names(NW_aug_p)[
  NW_aug_p < 0.05
]

cat("\nSignificant variables using Newey-West:\n")
print(significant_vars)

# ============================================
# B.14: SELECTED MODEL VS RANDOM WALK
# ============================================

# Final model specification
selected_formula <- e_f ~ Inflation_Diff +
  Mkt_RF + USD_Change + Oil_Change + Gold_Change

# Estimate selected model on full sample
selected_model <- lm(
  selected_formula,
  data = ppp_aug
)

# Regression results
summary(selected_model)

# Use the same observations for both models
T_selected <- nobs(selected_model)

# Selected augmented model MSE
MSE_selected <- sum(
  residuals(selected_model)^2
) / T_selected

# Random walk MSE
MSE_RW_selected <- mean(ppp_aug$e_f^2)

# Original PPP model on the identical sample
ppp_comparison <- lm(
  e_f ~ Inflation_Diff,
  data = ppp_aug
)

MSE_original <- mean(
  residuals(ppp_comparison)^2
)

# Comparison table
MSE_table <- data.frame(
  Model = c(
    "Original PPP",
    "Selected Augmented",
    "Random Walk"
  ),
  MSE = c(
    MSE_original,
    MSE_selected,
    MSE_RW_selected
  )
)

print(MSE_table, row.names = FALSE)

cat(
  "Augmented model improvement over RW (%):",
  100 * (MSE_RW_selected - MSE_selected) /
    MSE_RW_selected,
  "\n"
)

# ============================================
# FORECASTING: STEP 1
# ESTIMATION SAMPLE THROUGH DECEMBER 2019
# ============================================

# Training period
train <- subset(
  ppp_aug,
  Date <= as.Date("2019-12-01")
)

# Validation period
test <- subset(
  ppp_aug,
  Date >= as.Date("2020-01-01") &
    Date <= as.Date("2026-04-01")
)

# Check sample sizes and dates
cat("Training observations:", nrow(train), "\n")
cat("Validation observations:", nrow(test), "\n")

cat("Training starts:",
    as.character(min(train$Date)), "\n")

cat("Training ends:",
    as.character(max(train$Date)), "\n")

cat("Validation starts:",
    as.character(min(test$Date)), "\n")

cat("Validation ends:",
    as.character(max(test$Date)), "\n")

# Estimate selected model on training data ONLY
forecast_model <- lm(
  selected_formula,
  data = train
)

cat("\nSELECTED MODEL: TRAINING PERIOD\n")
summary(forecast_model)

# ============================================
# FORECASTING: STEP 2
# AR(1) MODELS FOR ALL PREDICTORS
# ============================================

predictors <- c(
  "Inflation_Diff",
  "Mkt_RF",
  "USD_Change",
  "Oil_Change",
  "Gold_Change"
)

# Function for estimating an AR(1) model
fit_ar1 <- function(x) {
  
  ar_data <- data.frame(
    current = x[-1],
    lagged = x[-length(x)]
  )
  
  lm(current ~ lagged, data = ar_data)
}

# Estimate AR(1) for each variable
ar1_models <- lapply(
  train[predictors],
  fit_ar1
)

# Print all regressions
for (variable in predictors) {
  
  cat("\n================================\n")
  cat("AR(1) MODEL:", variable, "\n")
  cat("================================\n")
  
  print(summary(ar1_models[[variable]]))
}

# ============================================
# FORECASTING: STEPS 3 AND 4
# ONE-STEP-AHEAD CHF/USD FORECASTS
# ============================================

# Combine training and validation data
all_data <- rbind(train, test)
all_data <- all_data[order(all_data$Date), ]

# Verify that months are consecutive
expected_dates <- seq(
  min(all_data$Date),
  max(all_data$Date),
  by = "month"
)

stopifnot(
  identical(as.character(all_data$Date),
            as.character(expected_dates))
)

# Estimate simple AR(1) exchange-rate model
ar1_exchange <- fit_ar1(train$e_f)

cat("AR(1) EXCHANGE-RATE MODEL\n")
print(summary(ar1_exchange))

# Create forecast storage
forecast_results <- data.frame(
  Date = test$Date,
  Actual = test$CHF_USD,
  Augmented = NA_real_,
  AR1 = NA_real_,
  RW = NA_real_
)

# Indices of validation observations
test_indices <- which(
  all_data$Date >= as.Date("2020-01-01")
)

# Generate one-step-ahead forecasts
for (j in seq_along(test_indices)) {
  
  i <- test_indices[j]
  
  # Previous month's actual exchange rate
  S_previous <- all_data$CHF_USD[i - 1]
  
  # Forecast each independent variable
  predicted_x <- list()
  
  for (variable in predictors) {
    
    model <- ar1_models[[variable]]
    
    x_previous <- all_data[[variable]][i - 1]
    
    predicted_x[[variable]] <-
      coef(model)[1] +
      coef(model)[2] * x_previous
  }
  
  # Augmented model forecast of log change
  predicted_return <- predict(
    forecast_model,
    newdata = as.data.frame(predicted_x)
  )
  
  # Convert log change to exchange-rate level
  forecast_results$Augmented[j] <-
    S_previous * exp(as.numeric(predicted_return))
  
  # Simple AR(1) forecast of exchange-rate change
  ar1_return <-
    coef(ar1_exchange)[1] +
    coef(ar1_exchange)[2] * all_data$e_f[i - 1]
  
  forecast_results$AR1[j] <-
    S_previous * exp(as.numeric(ar1_return))
  
  # Random walk forecast
  forecast_results$RW[j] <- S_previous
}

# Display forecasts
head(forecast_results, 10)

# Check final forecast
tail(forecast_results, 5)

# ============================================
# FORECAST COMPARISON GRAPH
# ============================================

plot(
  forecast_results$Date,
  forecast_results$Actual,
  type = "l",
  col = "black",
  lwd = 2,
  xlab = "Date",
  ylab = "CHF per USD",
  main = "CHF/USD: Actual vs Forecasted Exchange Rates"
)

lines(
  forecast_results$Date,
  forecast_results$Augmented,
  col = "blue",
  lwd = 2
)

lines(
  forecast_results$Date,
  forecast_results$AR1,
  col = "red",
  lwd = 2
)

lines(
  forecast_results$Date,
  forecast_results$RW,
  col = "darkgreen",
  lwd = 2
)

legend(
  "topright",
  legend = c("Actual", "Augmented", "AR(1)", "Random Walk"),
  col = c("black", "blue", "red", "darkgreen"),
  lwd = 2,
  bty = "n"
)
# ============================================
# OUT-OF-SAMPLE MSE
# ============================================

MSE_aug_forecast <- mean(
  (forecast_results$Actual -
     forecast_results$Augmented)^2
)

MSE_ar1_forecast <- mean(
  (forecast_results$Actual -
     forecast_results$AR1)^2
)

MSE_rw_forecast <- mean(
  (forecast_results$Actual -
     forecast_results$RW)^2
)

forecast_MSE_table <- data.frame(
  Model = c("Augmented PPP", "AR(1)", "Random Walk"),
  MSE = c(
    MSE_aug_forecast,
    MSE_ar1_forecast,
    MSE_rw_forecast
  )
)

print(forecast_MSE_table, row.names = FALSE)

cat(
  "Augmented improvement vs RW (%):",
  100 * (MSE_rw_forecast - MSE_aug_forecast) /
    MSE_rw_forecast,
  "\n"
)

cat(
  "AR(1) improvement vs RW (%):",
  100 * (MSE_rw_forecast - MSE_ar1_forecast) /
    MSE_rw_forecast,
  "\n"
)

# ============================================
# FORECAST ACCURACY TESTS: MGN AND HLN
# ============================================

# Forecast errors: actual minus predicted
err_aug <- forecast_results$Actual -
  forecast_results$Augmented

err_ar1 <- forecast_results$Actual -
  forecast_results$AR1

err_rw <- forecast_results$Actual -
  forecast_results$RW

# MGN test function
MGN_test <- function(e1, e2) {
  
  n <- length(e1)
  
  # Sum and difference of forecast errors
  u <- e1 + e2
  v <- e1 - e2
  
  r <- cor(u, v)
  
  statistic <- r * sqrt((n - 2) / (1 - r^2))
  
  p_value <- 2 * pt(
    abs(statistic),
    df = n - 2,
    lower.tail = FALSE
  )
  
  c(Statistic = statistic, P_value = p_value)
}

# Compare models, putting the larger-MSE
# model first as required by the professor
compare_models <- function(name1, e1, name2, e2) {
  
  mse1 <- mean(e1^2)
  mse2 <- mean(e2^2)
  
  if (mse1 < mse2) {
    temp <- e1
    e1 <- e2
    e2 <- temp
    
    temp_name <- name1
    name1 <- name2
    name2 <- temp_name
  }
  
  cat("\n================================\n")
  cat("Comparison:", name1, "vs", name2, "\n")
  cat("================================\n")
  
  cat("First model MSE:", mean(e1^2), "\n")
  cat("Second model MSE:", mean(e2^2), "\n")
  
  cat("\nMGN TEST\n")
  print(MGN_test(e1, e2))
  
  cat("\nHLN TEST\n")
  print(
    dm.test(
      e1,
      e2,
      alternative = "two.sided",
      h = 1,
      power = 2
    )
  )
}

# Comparison 1: Augmented vs RW
compare_models(
  "Augmented PPP", err_aug,
  "Random Walk", err_rw
)

# Comparison 2: AR(1) vs RW
compare_models(
  "AR(1)", err_ar1,
  "Random Walk", err_rw
)

# Comparison 3: Augmented vs AR(1)
compare_models(
  "Augmented PPP", err_aug,
  "AR(1)", err_ar1
)