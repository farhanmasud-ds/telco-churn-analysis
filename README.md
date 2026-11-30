# Telco Customer Churn Analysis

Which customers leave, and where should a retention team focus first?
SQL Server + Python + Power BI on the IBM Telco Customer Churn sample dataset (7,043 customers, available on Kaggle).

## Key findings
- Overall churn: 26.5%
- Month-to-month fibre-optic customers churn at 54.6%, against 0.8% for two-year contracts without internet
- Customers in their first 6 months churn at about 53%
- Electronic-check payers churn at 45.3%, against 15-19% for other payment methods
- Logistic regression was the best of four models: 80.4% accuracy, 0.66 precision, 0.54 recall

## Contents
- `sql/` : T-SQL analysis (CASE, CTEs, window functions, joins) on a decoded view of the one-hot encoded table
- `dashboard/` : one-page Power BI dashboard (PDF and .pbix)
- `notebook/` : Python classification models

## Data
IBM Telco Customer Churn sample dataset (not included; download from Kaggle).

## Author
Farhan Masud
