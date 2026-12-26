.maxrows 200

-- load everything as text, fix types later
CREATE OR REPLACE TABLE raw_loans AS
SELECT *
FROM read_csv(
    'data/raw/accepted_2007_to_2018Q4.csv',
    header = true,
    all_varchar = true
);

-- column list
SELECT
    ordinal_position AS column_position,
    column_name
FROM information_schema.columns
WHERE table_name = 'raw_loans'
ORDER BY ordinal_position;

-- is id unique?
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT id) AS distinct_ids,
    COUNT(*) - COUNT(id) AS null_ids,
    COUNT(*) - COUNT(loan_amnt) AS rows_missing_loan_amnt
FROM raw_loans;

-- 33 rows have no loan amount, not actual loans
SELECT
    id,
    loan_amnt,
    loan_status
FROM raw_loans
WHERE loan_amnt IS NULL
ORDER BY id;
