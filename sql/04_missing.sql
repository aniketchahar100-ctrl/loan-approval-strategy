.maxrows 200

-- Phase 1, Task 1.4: which columns have enough data to use?
-- Run from the project folder:
--   duckdb data/loans.duckdb < sql/04_missing.sql

-- Setup: one row per column, with the % of loans that have a value, by year.
-- UNPIVOT turns 151 columns into rows and skips nulls,
-- so counting the rows it returns = counting the filled values.
CREATE OR REPLACE TABLE column_profile AS
WITH loans AS (
    SELECT
        YEAR(STRPTIME(issue_d, '%b-%Y')) AS issue_year,
        *
    FROM raw_loans
    WHERE loan_amnt IS NOT NULL
      AND TRIM(term) = '36 months'
      AND STRPTIME(issue_d, '%b-%Y') <= DATE '2015-12-01'
      AND loan_status IN ('Charged Off', 'Default', 'Fully Paid')
),
year_totals AS (
    SELECT issue_year, COUNT(*) AS loans
    FROM loans
    GROUP BY issue_year
),
filled AS (
    SELECT
        column_name,
        issue_year,
        COUNT(*)   AS filled,
        MIN(value) AS min_value,
        MAX(value) AS max_value
    FROM (
        UNPIVOT loans
        ON COLUMNS(* EXCLUDE (issue_year))
        INTO NAME column_name VALUE value
    )
    GROUP BY column_name, issue_year
),
pct AS (
    SELECT
        f.column_name,
        f.issue_year,
        100.0 * f.filled / y.loans AS pct_filled,
        f.min_value,
        f.max_value
    FROM filled AS f
    JOIN year_totals AS y USING (issue_year)
)
SELECT
    c.ordinal_position AS column_position,
    c.column_name,
    ROUND(COALESCE(MAX(pct_filled) FILTER (WHERE issue_year = 2011), 0), 1) AS pct_2011,
    ROUND(COALESCE(MAX(pct_filled) FILTER (WHERE issue_year = 2012), 0), 1) AS pct_2012,
    ROUND(COALESCE(MAX(pct_filled) FILTER (WHERE issue_year = 2013), 0), 1) AS pct_2013,
    ROUND(COALESCE(MAX(pct_filled) FILTER (WHERE issue_year = 2014), 0), 1) AS pct_2014,
    ROUND(COALESCE(MAX(pct_filled) FILTER (WHERE issue_year = 2015), 0), 1) AS pct_2015,
    -- true when every filled value from 2013 on is the same
    COALESCE(
        MIN(min_value) FILTER (WHERE issue_year >= 2013)
      = MAX(max_value) FILTER (WHERE issue_year >= 2013), false) AS one_value_only
FROM information_schema.columns AS c
LEFT JOIN pct AS p ON p.column_name = c.column_name
WHERE c.table_name = 'raw_loans'
GROUP BY c.ordinal_position, c.column_name
ORDER BY c.ordinal_position;

COPY column_profile TO 'outputs/column_profile.csv' (HEADER);

-- A. How do the 151 columns split by how full they are?
SELECT
    CASE
        WHEN pct_2013 = 0 AND pct_2014 = 0 AND pct_2015 = 0 THEN '1. Empty in 2013-2015'
        WHEN LEAST(pct_2013, pct_2014, pct_2015) < 50       THEN '2. Under half full in at least one year'
        WHEN LEAST(pct_2013, pct_2014, pct_2015) < 95       THEN '3. 50% to 95% full'
        WHEN pct_2011 < 50                                  THEN '4. Full from 2013, but not in 2011'
        ELSE                                                     '5. Full the whole time'
    END AS how_full,
    COUNT(*) AS columns
FROM column_profile
GROUP BY how_full
ORDER BY how_full;

-- B. Which columns never change, so they can't separate good from bad?
SELECT column_name, pct_2015
FROM column_profile
WHERE one_value_only
ORDER BY column_position;

-- C. Does "missing" mean "it never happened"?
-- mths_since_last_record = months since the last public record, e.g. bankruptcy.
-- mths_since_last_delinq = months since the last missed payment.
SELECT
    'mths_since_last_record is null' AS check_name,
    COUNT(*) AS loans,
    COUNT(*) FILTER (WHERE pub_rec::DOUBLE > 0) AS contradictions
FROM raw_loans
WHERE loan_amnt IS NOT NULL
  AND TRIM(term) = '36 months'
  AND STRPTIME(issue_d, '%b-%Y') BETWEEN DATE '2013-01-01' AND DATE '2015-12-01'
  AND mths_since_last_record IS NULL
UNION ALL
SELECT
    'mths_since_last_delinq is null',
    COUNT(*),
    COUNT(*) FILTER (WHERE delinq_2yrs::DOUBLE > 0)
FROM raw_loans
WHERE loan_amnt IS NOT NULL
  AND TRIM(term) = '36 months'
  AND STRPTIME(issue_d, '%b-%Y') BETWEEN DATE '2013-01-01' AND DATE '2015-12-01'
  AND mths_since_last_delinq IS NULL;
