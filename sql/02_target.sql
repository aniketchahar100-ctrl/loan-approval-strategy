-- Phase 1, Task 1.2: what counts as a default?
-- Run from the project folder:
--   duckdb data/loans.duckdb < sql/02_target.sql

-- A. How many 36-month loans are in each status?
-- TRIM is needed because term is stored with a leading space: ' 36 months'
SELECT
    loan_status,
    COUNT(*) AS loans,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_loans
FROM raw_loans
WHERE loan_amnt IS NOT NULL
  AND TRIM(term) = '36 months'
GROUP BY loan_status
ORDER BY loans DESC;

-- B. How many loans become 1, 0 or excluded (null)?
-- 1 = defaulted, 0 = fully paid.
-- Anything not listed becomes null, which means excluded:
--   Current, In Grace Period, Late  -> we don't know yet how the loan ended
--   Does not meet the credit policy -> older loans outside the credit policy
SELECT
    CASE
        WHEN loan_status IN ('Charged Off', 'Default') THEN 1
        WHEN loan_status = 'Fully Paid' THEN 0
    END AS target,
    COUNT(*) AS loans,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_loans
FROM raw_loans
WHERE loan_amnt IS NOT NULL
  AND TRIM(term) = '36 months'
GROUP BY target
ORDER BY target;
