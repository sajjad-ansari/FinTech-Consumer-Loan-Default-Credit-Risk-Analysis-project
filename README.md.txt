# FinTech Consumer Loan Default & Credit Risk Analysis

End-to-end Data Analyst portfolio project auditing, cleaning, engineering underwriting KPIs, querying in SQL, and visualizing **2,540 raw FinTech loan records** (`2,500` unique originated loans) to optimize risk-based pricing and reduce credit losses.

![FinTech Credit Risk Dashboard](assets/fintech_credit_risk_dashboard.png)

## Project Structure
- `data/raw/raw_fintech_loans_2540.csv` — Uncleaned raw loan application data (`2,540` rows, `16` columns) containing duplicate IDs, mixed date formats, dirty currency strings (`$`, `USD`, negative sign bugs), impossible FICO outliers (`120`, `999`), inconsistent casing, and missing values.
- `scripts/step1_audit_data.py` — Initial data quality audit checking schema, duplicates, nulls, and dirty string patterns.
- `scripts/step2_clean_data.py` — Deduplication, regex currency sanitization, mixed-date parsing, domain-aware median imputation, and binary target encoding (`default_flag`).
- `scripts/step3_feature_engineering.py` — Amortization installment calculation, Loan-to-Income (`LTI`), Payment-to-Income (`PTI`), Expected Credit Loss (`75% LGD`), and risk segmentation tiers.
- `scripts/step4_build_dashboard.py` — Generates the 300-DPI 6-panel executive dashboard (`assets/fintech_credit_risk_dashboard.png`).
- `data/processed/fintech_loans_cleaned.csv` — Cleaned dataset (`2,500` rows, `0` nulls).
- `data/processed/fintech_loans_bi_ready.csv` — Feature-engineered table ready for PostgreSQL, Power BI, or Tableau.
- `sql/credit_risk_queries.sql` — 6 production SQL queries solving underwriting, pricing spread, DTI threshold, and proactive collections watchlist problems.


