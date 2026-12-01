-- =====================================================================
-- Loan Default Risk Analysis (SQLite)
-- Dataset: Kaggle "Credit Risk Dataset" (credit_risk_dataset.csv, 32,581 rows)
-- Raw table: loans (imported from CSV, all columns as text)
-- =====================================================================


-- ---------------------------------------------------------------------
-- Part 2a. Data quality check on the raw table
-- Row count, blank employment lengths, blank interest rates, max age
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS rows_total,
       SUM(person_emp_length = '' OR person_emp_length IS NULL) AS missing_emp,
       SUM(loan_int_rate = '' OR loan_int_rate IS NULL)         AS missing_rate,
       MAX(CAST(person_age AS INT))                             AS max_age
FROM loans;

-- How many rows have impossible values (age > 100 or > 60 years employed)
SELECT SUM(CAST(person_age AS INT) > 100)                                   AS bad_age,
       SUM(person_emp_length <> '' AND CAST(person_emp_length AS REAL) > 60) AS bad_emp
FROM loans;


-- ---------------------------------------------------------------------
-- Part 2b. Cleaned view
-- Drops impossible ages (> 100) and employment lengths (> 60 years),
-- turns blanks into NULL, casts to numeric types, renames columns.
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS clean;
CREATE VIEW clean AS
SELECT CAST(person_age AS INT)                      AS age,
       CAST(person_income AS REAL)                  AS income,
       person_home_ownership                        AS home,
       CAST(NULLIF(person_emp_length, '') AS REAL)  AS emp_years,
       loan_intent                                  AS purpose,
       loan_grade                                   AS grade,
       CAST(loan_amnt AS REAL)                      AS amount,
       CAST(NULLIF(loan_int_rate, '') AS REAL)      AS int_rate,
       CAST(loan_status AS INT)                     AS defaulted,
       CAST(loan_percent_income AS REAL)            AS dti,
       cb_person_default_on_file                    AS prior_default,
       CAST(cb_person_cred_hist_length AS INT)      AS hist_years
FROM loans
WHERE CAST(person_age AS INT) <= 100
  AND (person_emp_length = '' OR CAST(person_emp_length AS REAL) <= 60);

-- Rows kept vs. removed
SELECT (SELECT COUNT(*) FROM clean)                         AS rows_clean,
       (SELECT COUNT(*) FROM loans) - (SELECT COUNT(*) FROM clean) AS rows_removed;


-- ---------------------------------------------------------------------
-- Q1. Overall default rate
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS loans,
       ROUND(100.0 * AVG(defaulted), 1) AS default_pct
FROM clean;


-- ---------------------------------------------------------------------
-- Q2. Default rate by loan purpose, highest first
-- ---------------------------------------------------------------------
SELECT purpose,
       COUNT(*) AS loans,
       ROUND(100.0 * AVG(defaulted), 1) AS default_pct
FROM clean
GROUP BY purpose
ORDER BY default_pct DESC;


-- ---------------------------------------------------------------------
-- Q3. Default rate by income bracket
-- ---------------------------------------------------------------------
SELECT CASE WHEN income < 30000  THEN '1. Under 30k'
            WHEN income < 60000  THEN '2. 30k-60k'
            WHEN income < 100000 THEN '3. 60k-100k'
            ELSE '4. 100k+' END AS bracket,
       COUNT(*) AS loans,
       ROUND(100.0 * AVG(defaulted), 1) AS default_pct
FROM clean
GROUP BY bracket
ORDER BY bracket;


-- ---------------------------------------------------------------------
-- Q4. Default rate by debt-to-income band (loan as % of income)
-- ---------------------------------------------------------------------
SELECT CASE WHEN dti < 0.10 THEN '1. Under 10%'
            WHEN dti < 0.20 THEN '2. 10-20%'
            WHEN dti < 0.30 THEN '3. 20-30%'
            ELSE '4. 30%+' END AS dti_band,
       COUNT(*) AS loans,
       ROUND(100.0 * AVG(defaulted), 1) AS default_pct
FROM clean
GROUP BY dti_band
ORDER BY dti_band;


-- ---------------------------------------------------------------------
-- Q5. Default rate and average interest rate by loan grade
-- ---------------------------------------------------------------------
SELECT grade,
       COUNT(*) AS loans,
       ROUND(100.0 * AVG(defaulted), 1) AS default_pct,
       ROUND(AVG(int_rate), 2)          AS avg_int_rate
FROM clean
GROUP BY grade
ORDER BY grade;


-- ---------------------------------------------------------------------
-- Q6. Default rate by home ownership
-- ---------------------------------------------------------------------
SELECT home,
       COUNT(*) AS loans,
       ROUND(100.0 * AVG(defaulted), 1) AS default_pct
FROM clean
GROUP BY home
ORDER BY default_pct DESC;


-- ---------------------------------------------------------------------
-- Q7. Default rate by prior default on credit file (Y/N)
-- ---------------------------------------------------------------------
SELECT prior_default,
       COUNT(*) AS loans,
       ROUND(100.0 * AVG(defaulted), 1) AS default_pct
FROM clean
GROUP BY prior_default;


-- ---------------------------------------------------------------------
-- Q8. Missing data check: does a missing interest rate change the default rate?
-- ---------------------------------------------------------------------
SELECT CASE WHEN int_rate IS NULL THEN 'Rate missing' ELSE 'Rate present' END AS rate_status,
       COUNT(*) AS loans,
       ROUND(100.0 * AVG(defaulted), 1) AS default_pct
FROM clean
GROUP BY rate_status;


-- ---------------------------------------------------------------------
-- Q9. Simple two-condition risk-tier rule
-- High:   DTI >= 30% OR a prior default on file
-- Medium: DTI >= 20% OR grade D-G
-- Low:    everything else
-- ---------------------------------------------------------------------
SELECT CASE WHEN dti >= 0.30 OR prior_default = 'Y'          THEN '1. High'
            WHEN dti >= 0.20 OR grade IN ('D','E','F','G')   THEN '2. Medium'
            ELSE '3. Low' END AS tier,
       COUNT(*) AS loans,
       ROUND(100.0 * AVG(defaulted), 1) AS default_pct
FROM clean
GROUP BY tier
ORDER BY tier;
