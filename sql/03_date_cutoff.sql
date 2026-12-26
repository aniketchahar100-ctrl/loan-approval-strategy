-- Phase 1, Task 1.3: which loans are old enough to have finished?
-- Run from the project folder:
--   duckdb data/loans.duckdb < sql/03_date_cutoff.sql

-- A. What is the snapshot date?
-- Dates are text like 'Dec-2015'. STRPTIME turns them into real dates.
-- Without it, MAX would sort by letter and return a 'Sep-...' value.
SELECT
    MAX(STRPTIME(issue_d, '%b-%Y'))::DATE      AS last_issue_month,
    MAX(STRPTIME(last_pymnt_d, '%b-%Y'))::DATE AS last_payment_month
FROM raw_loans
WHERE loan_amnt IS NOT NULL;

-- B. When do loans become too recent to trust?
-- no_outcome = still being paid or late at the snapshot.
SELECT
    STRPTIME(issue_d, '%b-%Y')::DATE AS issue_month,
    COUNT(*) AS loans,
    COUNT(*) FILTER (
        WHERE loan_status IN ('Current', 'In Grace Period',
                              'Late (16-30 days)', 'Late (31-120 days)')
    ) AS no_outcome,
    ROUND(100.0 * no_outcome / loans, 2) AS pct_no_outcome
FROM raw_loans
WHERE loan_amnt IS NOT NULL
  AND TRIM(term) = '36 months'
  AND STRPTIME(issue_d, '%b-%Y') BETWEEN DATE '2015-07-01' AND DATE '2016-06-01'
GROUP BY issue_month
ORDER BY issue_month;

-- C. How many loans are left after each rule?
-- Each step keeps the rules above it.
WITH loans AS (
    SELECT
        TRIM(term) AS term,
        STRPTIME(issue_d, '%b-%Y')::DATE AS issue_month,
        CASE
            WHEN loan_status IN ('Charged Off', 'Default') THEN 1
            WHEN loan_status = 'Fully Paid' THEN 0
        END AS target
    FROM raw_loans
    WHERE loan_amnt IS NOT NULL
)
SELECT 1 AS step, 'Real loans' AS rule, COUNT(*) AS loans
FROM loans
UNION ALL
SELECT 2, '36-month term', COUNT(*)
FROM loans
WHERE term = '36 months'
UNION ALL
SELECT 3, 'Issued by Dec 2015', COUNT(*)
FROM loans
WHERE term = '36 months'
  AND issue_month <= DATE '2015-12-01'
UNION ALL
SELECT 4, 'Target is 1 or 0', COUNT(*)
FROM loans
WHERE term = '36 months'
  AND issue_month <= DATE '2015-12-01'
  AND target IS NOT NULL
ORDER BY step;
