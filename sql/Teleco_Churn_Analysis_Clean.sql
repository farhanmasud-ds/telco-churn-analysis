/* ============================================================
   Telco Customer Churn - SQL analysis (SQL Server / T-SQL)
   Table:  cleaned_churn_data  (7,043 customers, one-hot encoded)
   Author: Farhan Masud
   Run the whole script in SSMS. Section 1 creates one view that
   decodes the one-hot columns, so every later query stays short.
   ============================================================ */

USE Teleco_Churn_DB;
GO

/* ---------- 1. Decoded view (CASE turns one-hot columns into labels) ---------- */
CREATE OR ALTER VIEW dbo.v_churn AS
SELECT
    CustomerID,
    SeniorCitizen,
    Partner,
    Tenure,
    MonthlyCharges,
    CASE WHEN Churn = 1 THEN 1 ELSE 0 END AS Churned,
    CASE WHEN Contract_Month_to_month = 1 THEN 'Month-to-month'
         WHEN Contract_One_year       = 1 THEN 'One year'
         WHEN Contract_Two_year       = 1 THEN 'Two year' END AS ContractType,
    CASE WHEN InternetService_DSL         = 1 THEN 'DSL'
         WHEN InternetService_Fiber_optic = 1 THEN 'Fiber optic'
         WHEN InternetService_No          = 1 THEN 'No internet service' END AS InternetType,
    CASE WHEN PaymentMethod_Bank_transfer_automatic = 1 THEN 'Bank transfer'
         WHEN PaymentMethod_Credit_card_automatic   = 1 THEN 'Credit card'
         WHEN PaymentMethod_Electronic_check        = 1 THEN 'Electronic check'
         WHEN PaymentMethod_Mailed_check            = 1 THEN 'Mailed check' END AS PaymentMethod
FROM dbo.cleaned_churn_data;
GO

/* ---------- 2. Overview: size and overall churn rate ---------- */
SELECT COUNT(*)                                              AS TotalCustomers,
       SUM(Churned)                                          AS ChurnedCustomers,
       CAST(100.0 * SUM(Churned) / COUNT(*) AS DECIMAL(5,2)) AS ChurnRatePct
FROM dbo.v_churn;

/* ---------- 3. Retained customers: payment method and average charge ---------- */
SELECT PaymentMethod, COUNT(*) AS RetainedCustomers
FROM dbo.v_churn
WHERE Churned = 0
GROUP BY PaymentMethod
ORDER BY RetainedCustomers DESC;

SELECT ContractType, CAST(AVG(MonthlyCharges) AS DECIMAL(8,2)) AS AvgMonthlyCharges
FROM dbo.v_churn
WHERE Churned = 0
GROUP BY ContractType
ORDER BY AvgMonthlyCharges DESC;

/* ---------- 4. Churn rate by single factor (ChurnRatePct stays numeric so ORDER BY sorts correctly) ---------- */
SELECT ContractType, COUNT(*) AS TotalCustomers, SUM(Churned) AS ChurnedCustomers,
       CAST(100.0 * SUM(Churned) / COUNT(*) AS DECIMAL(5,2)) AS ChurnRatePct
FROM dbo.v_churn GROUP BY ContractType ORDER BY ChurnRatePct DESC;

SELECT InternetType, COUNT(*) AS TotalCustomers, SUM(Churned) AS ChurnedCustomers,
       CAST(100.0 * SUM(Churned) / COUNT(*) AS DECIMAL(5,2)) AS ChurnRatePct
FROM dbo.v_churn GROUP BY InternetType ORDER BY ChurnRatePct DESC;

SELECT SeniorCitizen, COUNT(*) AS TotalCustomers, SUM(Churned) AS ChurnedCustomers,
       CAST(100.0 * SUM(Churned) / COUNT(*) AS DECIMAL(5,2)) AS ChurnRatePct
FROM dbo.v_churn GROUP BY SeniorCitizen ORDER BY ChurnRatePct DESC;

SELECT Partner, COUNT(*) AS TotalCustomers, SUM(Churned) AS ChurnedCustomers,
       CAST(100.0 * SUM(Churned) / COUNT(*) AS DECIMAL(5,2)) AS ChurnRatePct
FROM dbo.v_churn GROUP BY Partner ORDER BY ChurnRatePct DESC;

/* ---------- 5. Two factors together: which segment is the highest risk? ---------- */
SELECT ContractType, InternetType, COUNT(*) AS TotalCustomers,
       CAST(100.0 * SUM(Churned) / COUNT(*) AS DECIMAL(5,2)) AS ChurnRatePct
FROM dbo.v_churn
GROUP BY ContractType, InternetType
ORDER BY ChurnRatePct DESC;

/* ---------- 6. Tenure and monthly charges in five equal-sized bands (NTILE) ---------- */
WITH t AS (
    SELECT Tenure, Churned, NTILE(5) OVER (ORDER BY Tenure) AS TenureBand
    FROM dbo.v_churn
)
SELECT TenureBand,
       MIN(Tenure) AS MinMonths, MAX(Tenure) AS MaxMonths,
       COUNT(*)    AS TotalCustomers,
       CAST(100.0 * SUM(Churned) / COUNT(*) AS DECIMAL(5,2)) AS ChurnRatePct
FROM t
GROUP BY TenureBand
ORDER BY TenureBand;

WITH m AS (
    SELECT MonthlyCharges, Churned, NTILE(5) OVER (ORDER BY MonthlyCharges) AS ChargeBand
    FROM dbo.v_churn
)
SELECT ChargeBand,
       MIN(MonthlyCharges) AS MinCharge, MAX(MonthlyCharges) AS MaxCharge,
       COUNT(*)            AS TotalCustomers,
       CAST(100.0 * SUM(Churned) / COUNT(*) AS DECIMAL(5,2)) AS ChurnRatePct
FROM m
GROUP BY ChargeBand
ORDER BY ChargeBand;

/* ---------- 7. Retention targeting: JOIN each active customer to its segment's churn rate ---------- */
WITH seg AS (
    SELECT ContractType, InternetType,
           100.0 * SUM(Churned) / COUNT(*) AS SegChurnPct
    FROM dbo.v_churn
    GROUP BY ContractType, InternetType
),
tier AS (
    SELECT ContractType, InternetType, SegChurnPct,
           CASE WHEN SegChurnPct >= 30 THEN '1-High'
                WHEN SegChurnPct >= 15 THEN '2-Medium'
                ELSE '3-Low' END AS RiskTier
    FROM seg
)
SELECT t.RiskTier,
       COUNT(*)                                    AS ActiveCustomers,
       CAST(AVG(v.MonthlyCharges) AS DECIMAL(8,2)) AS AvgMonthlyCharges,
       CAST(SUM(v.MonthlyCharges) AS DECIMAL(12,2)) AS MonthlyRevenueAtStake
FROM dbo.v_churn AS v
JOIN tier        AS t
  ON  v.ContractType = t.ContractType
  AND v.InternetType = t.InternetType
WHERE v.Churned = 0
GROUP BY t.RiskTier

ORDER BY t.RiskTier;