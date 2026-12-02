DROP TABLE IF EXISTS fintech_loans_bi_ready;

CREATE TABLE fintech_loans_bi_ready (
    loan_id                 VARCHAR(20) PRIMARY KEY,
    application_date        DATE,
    region                  VARCHAR(30),
    employment_length       VARCHAR(20),
    home_ownership          VARCHAR(20),
    annual_income           NUMERIC(12, 2),
    loan_purpose            VARCHAR(40),
    grade                   CHAR(1),
    interest_rate           NUMERIC(5, 2),
    credit_score            INT,
    loan_amount             NUMERIC(12, 2),
    dti_ratio               NUMERIC(5, 2),
    revolving_util_pct      NUMERIC(5, 1),
    delinq_2yrs             INT,
    term_months             INT,
    default_flag            INT,
    loan_status_clean       VARCHAR(20),
    loan_to_income_pct      NUMERIC(6, 2),
    monthly_installment     NUMERIC(10, 2),
    payment_to_income_pct   NUMERIC(6, 2),
    estimated_credit_loss   NUMERIC(12, 2),
    dti_risk_band           VARCHAR(30),
    utilization_tier        VARCHAR(30),
    fico_tier               VARCHAR(30),
    organization_month      VARCHAR(10)
);



SELECT * FROM fintech_loans_bi_ready;




-- -----------------------------------------------------------------------------
-- Q1: EXECUTIVE PORTFOLIO HEALTH & PRINCIPAL EXPOSURE

-- Business Question: What is our overall default rate, total originated loan
-- volume, and net dollar credit loss (assuming a 75% Loss Given Default)?
-- -----------------------------------------------------------------------------
SELECT 
	COUNT(loan_id) AS total_originated_loans,
	SUM(default_flag) AS total_defaulted_loans,
	ROUND(AVG(default_flag) * 100.0, 2) AS portfolio_default_rate_pct,
	ROUND(SUM(loan_amount), 2) AS total_principle_originated,
	ROUND(SUM(CASE WHEN default_flag = 1 THEN loan_amount ELSE 0 END), 2) AS defaulted_principle,
	ROUND(SUM(estimated_credit_loss), 2) AS estimated_net_credit_loss

FROM fintech_loans_bi_ready;



-- Q2: RISK-BASED PRICING ADEQUACY BY CREDIT GRADE (A - F)
-- Business Question: Does our interest rate (APR) spread adequately compensate
-- for default risk across credit grades, or are lower grades underpriced?

SELECT 
	grade,
	COUNT(*) AS loan_count,
	ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS portfolio_share_pct,
	ROUND(AVG(credit_score), 0 ) AS avg_fico,
	ROUND(AVG(interest_rate), 2) AS avg_apr_pct,
	ROUND(AVG(default_flag) * 100.0, 2) AS default_rate_pct,

	--Risk Adjusted Spread = Avg APR minus Default Rate(Simplified margin proxy)
	ROUND(AVG(interest_rate) - (AVG(default_flag) * 100.0), 2) AS net_yield_spread_pct
FROM fintech_loans_bi_ready
GROUP BY grade
ORDER BY grade ASC;




-- Q3: THE DEBT-TO-INCOME (DTI) UNDERWRITING THRESHOLD
-- Business Question: At what DTI ratio does borrower default probability spike
-- sharply enough to warrant stricter income verification or automated caps?

SELECT
	dti_risk_band,
	COUNT(*) AS borrowers,
	ROUND(AVG(annual_income), 2) AS avg_annual_income,
	ROUND(AVG(payment_to_income_pct), 2) AS avg_pti_pct,
	ROUND(AVG(default_flag) * 100.0, 2) AS default_rate_pct,
	ROUND(AVG(estimated_credit_loss), 2) AS total_est_loss
FROM fintech_loans_bi_ready
GROUP BY dti_risk_band
ORDER BY default_rate_pct ASC;





-- Q4: LOAN PURPOSE & TERM MATURITY RISK MATRIX
-- Business Question: Which loan purposes and repayment terms (36m vs. 60m)
-- generate the highest default rates and dollar losses?

SELECT 
	loan_purpose,
	term_months,
	COUNT(*) AS loand,
	ROUND(AVG(loan_amount), 2) avg_loan_size,
	ROUND(AVG(default_flag) * 100.0, 2) AS default_rate_pct,
	ROUND(SUM(CASE WHEN default_flag = 1 THEN loan_amount ELSE 0 END), 2) AS defaulted_principle
FROM fintech_loans_bi_ready
GROUP BY loan_purpose, term_months
HAVING COUNT(*) >=20
ORDER BY default_rate_pct DESC;





-- Q5: COMPOUND STRESS ANALYSIS (HIGH UTILIZATION + PRIOR DELINQUENCIES)
-- Business Question: How severely does default risk compound when borrowers
-- carry >75% revolving credit utilization alongside 2+ recent delinquencies?
SELECT
    utilization_tier,
    CASE WHEN delinq_2yrs >= 2 THEN '2+ Delinquencies' ELSE '0-1 Delinquencies' END AS delinquency_history,
    COUNT(*) AS borrowers,
    ROUND(AVG(default_flag) * 100.0, 2) AS default_rate_pct,
    ROUND(AVG(credit_score), 0) AS avg_fico
FROM fintech_loans_bi_ready
GROUP BY
    utilization_tier,
    CASE WHEN delinq_2yrs >= 2 THEN '2+ Delinquencies' ELSE '0-1 Delinquencies' END
ORDER BY default_rate_pct DESC;





-- Q6: COLLECTIONS EARLY-INTERVENTION WATCHLIST (CTEs + WINDOW FUNCTIONS)
-- Business Question: Identify the top 10 highest-exposure ACTIVE (performing)
-- loans within each high-risk grade (D, E, F) showing severe financial stress
-- (DTI > 30% and Utilization > 80%) for proactive hardship restructuring.

WITH stressed_active_loans AS (
    SELECT
        loan_id,
        region,
        grade,
        loan_purpose,
        loan_amount,
        monthly_installment,
        dti_ratio,
        revolving_util_pct,
        credit_score,
        DENSE_RANK() OVER (
            PARTITION BY grade
            ORDER BY loan_amount DESC, dti_ratio DESC
        ) AS exposure_rank_in_grade
    FROM fintech_loans_bi_ready
    WHERE default_flag = 0
      AND grade IN ('D', 'E', 'F')
      AND dti_ratio > 30.0
      AND revolving_util_pct > 80.0
)
SELECT
    grade,
    exposure_rank_in_grade,
    loan_id,
    region,
    loan_purpose,
    loan_amount,
    monthly_installment,
    dti_ratio,
    revolving_util_pct,
    credit_score
FROM stressed_active_loans
WHERE exposure_rank_in_grade <= 10
ORDER BY grade ASC, exposure_rank_in_grade ASC;





















