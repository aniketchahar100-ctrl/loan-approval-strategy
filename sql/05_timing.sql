-- was the credit report pulled when the loan was issued, or later?
-- report_age = oldest account on the report, in months
-- compare it with the age we get from earliest_cr_line
WITH ages AS (
    SELECT
        DATEDIFF('month', STRPTIME(earliest_cr_line, '%b-%Y'), STRPTIME(issue_d, '%b-%Y')) AS age_at_issue,
        DATEDIFF('month', STRPTIME(earliest_cr_line, '%b-%Y'), STRPTIME(last_credit_pull_d, '%b-%Y')) AS age_at_last_pull,
        GREATEST(mo_sin_old_il_acct::DOUBLE, mo_sin_old_rev_tl_op::DOUBLE) AS report_age
    FROM raw_loans
    WHERE loan_amnt IS NOT NULL
      AND TRIM(term) = '36 months'
      AND application_type = 'Individual'
      AND STRPTIME(issue_d, '%b-%Y') BETWEEN DATE '2013-01-01' AND DATE '2015-12-01'
      AND loan_status IN ('Charged Off', 'Default', 'Fully Paid')
)
SELECT
    COUNT(*) AS loans,
    ROUND(100.0 * COUNT(*) FILTER (WHERE ABS(age_at_issue - report_age) <= 1) / COUNT(*), 1) AS pct_match_issue,
    ROUND(100.0 * COUNT(*) FILTER (WHERE ABS(age_at_last_pull - report_age) <= 1) / COUNT(*), 1) AS pct_match_last_pull,
    MEDIAN(age_at_last_pull - age_at_issue) AS median_months_between
FROM ages;
