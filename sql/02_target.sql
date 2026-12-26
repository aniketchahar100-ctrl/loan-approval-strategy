-- term has a leading space so trim it
SELECT
    loan_status,
    COUNT(*) AS loans,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_loans
FROM raw_loans
WHERE loan_amnt IS NOT NULL
  AND TRIM(term) = '36 months'
GROUP BY loan_status
ORDER BY loans DESC;

-- 1 = default, 0 = paid, null = left out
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
