.maxrows 200

-- Phase 1, Task 1: is the raw file one row per loan?
-- Run from the project folder:
--   duckdb data/loans.duckdb < sql/01_load.sql

-- Setup: load the CSV into raw_loans, every column as text.
-- Why text: DuckDB guesses types from a sample of rows. Loading as text keeps
-- every value exactly as it is in the file. We cast types ourselves later.
CREATE OR REPLACE TABLE raw_loans AS
SELECT *
FROM read_csv(
    'data/raw/accepted_2007_to_2018Q4.csv',
    header = true,
    all_varchar = true
);

-- A. Which columns do we have?
SELECT
    ordinal_position AS column_position,
    column_name
FROM information_schema.columns
WHERE table_name = 'raw_loans'
ORDER BY ordinal_position;

-- B. Is id a unique key?
-- COUNT(*) counts rows. COUNT(column) skips nulls. The gap is the null count.
SELECT
    COUNT(*)                    AS total_rows,
    COUNT(DISTINCT id)          AS distinct_ids,
    COUNT(*) - COUNT(id)        AS null_ids,
    COUNT(*) - COUNT(loan_amnt) AS rows_missing_loan_amnt
FROM raw_loans;

-- C. Which rows have no loan amount?
SELECT
    id,
    loan_amnt,
    loan_status
FROM raw_loans
WHERE loan_amnt IS NULL
ORDER BY id;
