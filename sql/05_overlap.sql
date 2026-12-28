.maxrows 100

-- 2013-14 only, validation and test loans stay out of this
CREATE OR REPLACE TEMP TABLE train AS
SELECT *
FROM raw_loans
WHERE loan_amnt IS NOT NULL
  AND TRIM(term) = '36 months'
  AND STRPTIME(issue_d, '%b-%Y') BETWEEN DATE '2013-01-01' AND DATE '2014-12-01'
  AND loan_status IN ('Charged Off', 'Default', 'Fully Paid');

-- columns that say nearly the same thing
SELECT 'fico_range_low' AS keep_col, 'fico_range_high' AS other_col,
       ROUND(CORR(fico_range_low::DOUBLE, fico_range_high::DOUBLE), 2) AS r FROM train
UNION ALL SELECT 'loan_amnt', 'installment', ROUND(CORR(loan_amnt::DOUBLE, installment::DOUBLE), 2) FROM train
UNION ALL SELECT 'open_acc', 'num_sats', ROUND(CORR(open_acc::DOUBLE, num_sats::DOUBLE), 2) FROM train
UNION ALL SELECT 'open_acc', 'num_op_rev_tl', ROUND(CORR(open_acc::DOUBLE, num_op_rev_tl::DOUBLE), 2) FROM train
UNION ALL SELECT 'num_actv_rev_tl', 'num_rev_tl_bal_gt_0', ROUND(CORR(num_actv_rev_tl::DOUBLE, num_rev_tl_bal_gt_0::DOUBLE), 2) FROM train
UNION ALL SELECT 'num_actv_rev_tl', 'num_actv_bc_tl', ROUND(CORR(num_actv_rev_tl::DOUBLE, num_actv_bc_tl::DOUBLE), 2) FROM train
UNION ALL SELECT 'total_acc', 'num_rev_accts', ROUND(CORR(total_acc::DOUBLE, num_rev_accts::DOUBLE), 2) FROM train
UNION ALL SELECT 'tot_cur_bal', 'tot_hi_cred_lim', ROUND(CORR(tot_cur_bal::DOUBLE, tot_hi_cred_lim::DOUBLE), 2) FROM train
UNION ALL SELECT 'tot_cur_bal', 'avg_cur_bal', ROUND(CORR(tot_cur_bal::DOUBLE, avg_cur_bal::DOUBLE), 2) FROM train
UNION ALL SELECT 'total_bal_ex_mort', 'total_il_high_credit_limit', ROUND(CORR(total_bal_ex_mort::DOUBLE, total_il_high_credit_limit::DOUBLE), 2) FROM train
UNION ALL SELECT 'bc_open_to_buy', 'total_bc_limit', ROUND(CORR(bc_open_to_buy::DOUBLE, total_bc_limit::DOUBLE), 2) FROM train
UNION ALL SELECT 'revol_util', 'bc_util', ROUND(CORR(revol_util::DOUBLE, bc_util::DOUBLE), 2) FROM train
UNION ALL SELECT 'revol_util', 'percent_bc_gt_75', ROUND(CORR(revol_util::DOUBLE, percent_bc_gt_75::DOUBLE), 2) FROM train
UNION ALL SELECT 'revol_bal', 'total_rev_hi_lim', ROUND(CORR(revol_bal::DOUBLE, total_rev_hi_lim::DOUBLE), 2) FROM train
UNION ALL SELECT 'mths_since_last_delinq', 'mths_since_recent_revol_delinq', ROUND(CORR(mths_since_last_delinq::DOUBLE, mths_since_recent_revol_delinq::DOUBLE), 2) FROM train
UNION ALL SELECT 'mths_since_last_delinq', 'mths_since_recent_bc_dlq', ROUND(CORR(mths_since_last_delinq::DOUBLE, mths_since_recent_bc_dlq::DOUBLE), 2) FROM train
UNION ALL SELECT 'mths_since_last_delinq', 'mths_since_last_major_derog', ROUND(CORR(mths_since_last_delinq::DOUBLE, mths_since_last_major_derog::DOUBLE), 2) FROM train
UNION ALL SELECT 'acc_open_past_24mths', 'num_tl_op_past_12m', ROUND(CORR(acc_open_past_24mths::DOUBLE, num_tl_op_past_12m::DOUBLE), 2) FROM train
ORDER BY r DESC;

-- columns that are almost always zero
SELECT column_name, ROUND(100.0 * COUNT(*) FILTER (WHERE value::DOUBLE = 0) / COUNT(*), 1) AS pct_zero
FROM (
    UNPIVOT train
    ON acc_now_delinq, chargeoff_within_12_mths, collections_12_mths_ex_med, delinq_amnt,
       num_tl_120dpd_2m, num_tl_30dpd, num_tl_90g_dpd_24m, tax_liens, tot_coll_amt
    INTO NAME column_name VALUE value
)
GROUP BY column_name
ORDER BY pct_zero DESC;

-- joint loans only show up in 2015, training has none
SELECT YEAR(STRPTIME(issue_d, '%b-%Y')) AS issue_year, application_type, COUNT(*) AS loans
FROM raw_loans
WHERE loan_amnt IS NOT NULL
  AND TRIM(term) = '36 months'
  AND STRPTIME(issue_d, '%b-%Y') BETWEEN DATE '2013-01-01' AND DATE '2015-12-01'
  AND loan_status IN ('Charged Off', 'Default', 'Fully Paid')
GROUP BY ALL
ORDER BY ALL;
