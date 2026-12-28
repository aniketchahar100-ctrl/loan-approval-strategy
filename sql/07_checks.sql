.maxrows 50

-- expecting 0, 12 loans show up (3 + 7 + 2), too few to matter so they stay
SELECT 'loan id repeats' AS check_name, COUNT(*) - COUNT(DISTINCT loan_id) AS bad_rows FROM loans_clean
UNION ALL
SELECT 'loans missing or added', ABS((SELECT COUNT(*) FROM loans_clean) - (
    SELECT COUNT(*) FROM raw_loans
    WHERE loan_amnt IS NOT NULL
      AND TRIM(term) = '36 months'
      AND application_type = 'Individual'
      AND loan_status IN ('Fully Paid', 'Charged Off', 'Default')
      AND RIGHT(issue_d, 4) IN ('2013', '2014', '2015')))
UNION ALL
SELECT 'target does not match status', COUNT(*)
FROM loans_clean AS c
JOIN raw_loans AS r ON r.id = c.loan_id::VARCHAR
WHERE c.target <> CASE WHEN r.loan_status = 'Fully Paid' THEN 0 ELSE 1 END
UNION ALL
SELECT 'paid loan with money still owed', COUNT(*) FROM loans_clean WHERE target = 0 AND funded_amnt - total_rec_prncp > 1
UNION ALL
SELECT 'default with nothing owed', COUNT(*) FROM loans_clean WHERE target = 1 AND funded_amnt - total_rec_prncp <= 1
UNION ALL
SELECT 'paid loan with recoveries', COUNT(*) FROM loans_clean WHERE target = 0 AND recoveries > 0
UNION ALL
SELECT 'fico outside 300 to 850', COUNT(*) FROM loans_clean WHERE fico NOT BETWEEN 300 AND 850
UNION ALL
SELECT 'dti outside 0 to 100', COUNT(*) FROM loans_clean WHERE dti NOT BETWEEN 0 AND 100
UNION ALL
SELECT 'income zero or less', COUNT(*) FROM loans_clean WHERE annual_inc <= 0
UNION ALL
SELECT 'funded amount not the loan amount', COUNT(*) FROM loans_clean WHERE funded_amnt <> loan_amnt
UNION ALL
SELECT 'credit history zero or less', COUNT(*) FROM loans_clean WHERE credit_history_months <= 0
UNION ALL
SELECT 'more open accounts than total', COUNT(*) FROM loans_clean WHERE open_acc > total_acc
UNION ALL
SELECT 'blank where a value is needed', COUNT(*)
FROM loans_clean
WHERE loan_amnt IS NULL OR purpose IS NULL OR annual_inc IS NULL OR dti IS NULL
   OR home_ownership IS NULL OR fico IS NULL OR credit_history_months IS NULL
   OR grade IS NULL OR int_rate IS NULL OR total_pymnt IS NULL;

-- extreme but kept, limits get set in phase 3
SELECT 'income over 1 million' AS value, COUNT(*) AS loans, MAX(annual_inc) AS highest FROM loans_clean WHERE annual_inc > 1000000
UNION ALL
SELECT 'card use over 100%', COUNT(*), MAX(revol_util) FROM loans_clean WHERE revol_util > 100
UNION ALL
SELECT 'nothing ever paid back', COUNT(*), MAX(total_pymnt) FROM loans_clean WHERE total_pymnt = 0;

-- how raw_loans became loans_clean
WITH steps AS (
    SELECT
        loan_amnt IS NOT NULL AS is_loan,
        TRIM(term) = '36 months' AS is_36,
        STRPTIME(issue_d, '%b-%Y') BETWEEN DATE '2013-01-01' AND DATE '2015-12-01' AS in_dates,
        loan_status IN ('Fully Paid', 'Charged Off', 'Default') AS has_outcome,
        application_type = 'Individual' AS is_individual
    FROM raw_loans
)
SELECT
    COUNT(*) AS raw_rows,
    COUNT(*) FILTER (WHERE is_loan) AS real_loans,
    COUNT(*) FILTER (WHERE is_loan AND is_36) AS term_36,
    COUNT(*) FILTER (WHERE is_loan AND is_36 AND in_dates) AS issued_2013_2015,
    COUNT(*) FILTER (WHERE is_loan AND is_36 AND in_dates AND has_outcome) AS known_outcome,
    COUNT(*) FILTER (WHERE is_loan AND is_36 AND in_dates AND has_outcome AND is_individual) AS final_loans
FROM steps;
