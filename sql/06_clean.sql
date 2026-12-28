-- one row per finished 36 month loan, 2013 to 2015
-- raw_loans is left as it is
CREATE OR REPLACE TABLE loans_clean AS
WITH loans AS (
    SELECT
        *,
        STRPTIME(issue_d, '%b-%Y')::DATE AS issue_month,
        STRPTIME(earliest_cr_line, '%b-%Y')::DATE AS first_credit_month
    FROM raw_loans
    WHERE loan_amnt IS NOT NULL
      AND TRIM(term) = '36 months'
      AND application_type = 'Individual'
      AND loan_status IN ('Fully Paid', 'Charged Off', 'Default')
)
SELECT
    id::BIGINT AS loan_id,
    issue_month,
    CASE
        WHEN issue_month < DATE '2015-01-01' THEN 'train'
        WHEN issue_month < DATE '2015-07-01' THEN 'validation'
        ELSE 'test'
    END AS split,
    CASE WHEN loan_status = 'Fully Paid' THEN 0 ELSE 1 END AS target,

    -- person and loan
    loan_amnt::DOUBLE AS loan_amnt,
    purpose,
    annual_inc::DOUBLE AS annual_inc,
    dti::DOUBLE AS dti,
    CASE
        WHEN emp_length = '< 1 year' THEN 0
        ELSE REGEXP_EXTRACT(emp_length, '\d+')::INT
    END AS emp_length_years,
    home_ownership,

    -- credit score and history
    (fico_range_low::DOUBLE + fico_range_high::DOUBLE) / 2 AS fico,
    DATEDIFF('month', first_credit_month, issue_month) AS credit_history_months,
    inq_last_6mths::DOUBLE::INT AS inq_last_6mths,
    acc_open_past_24mths::DOUBLE::INT AS acc_open_past_24mths,
    open_acc::DOUBLE::INT AS open_acc,
    total_acc::DOUBLE::INT AS total_acc,
    mort_acc::DOUBLE::INT AS mort_acc,

    -- debt and card use, blank mostly means no open card
    num_actv_rev_tl::DOUBLE::INT AS num_actv_rev_tl,
    revol_bal::DOUBLE AS revol_bal,
    revol_util::DOUBLE AS revol_util,
    bc_open_to_buy::DOUBLE AS bc_open_to_buy,
    tot_cur_bal::DOUBLE AS tot_cur_bal,
    total_bal_ex_mort::DOUBLE AS total_bal_ex_mort,

    -- past problems, blank months mostly means never
    delinq_2yrs::DOUBLE::INT AS delinq_2yrs,
    mths_since_last_delinq::DOUBLE::INT AS mths_since_last_delinq,
    pct_tl_nvr_dlq::DOUBLE AS pct_tl_nvr_dlq,
    pub_rec::DOUBLE::INT AS pub_rec,
    mths_since_last_record::DOUBLE::INT AS mths_since_last_record,
    pub_rec_bankruptcies::DOUBLE::INT AS pub_rec_bankruptcies,

    -- not features: baseline and profit only
    grade,
    sub_grade,
    int_rate::DOUBLE AS int_rate,
    funded_amnt::DOUBLE AS funded_amnt,
    total_pymnt::DOUBLE AS total_pymnt,
    total_rec_prncp::DOUBLE AS total_rec_prncp,
    recoveries::DOUBLE AS recoveries,
    collection_recovery_fee::DOUBLE AS collection_recovery_fee
FROM loans
WHERE issue_month BETWEEN DATE '2013-01-01' AND DATE '2015-12-01';

SELECT split, MIN(issue_month) AS first_month, MAX(issue_month) AS last_month, COUNT(*) AS loans
FROM loans_clean
GROUP BY split
ORDER BY first_month;

-- blanks left in on purpose
SELECT
    COUNT(*) - COUNT(mths_since_last_record) AS last_record,
    COUNT(*) - COUNT(mths_since_last_delinq) AS last_delinq,
    COUNT(*) - COUNT(emp_length_years) AS emp_length,
    COUNT(*) - COUNT(bc_open_to_buy) AS bc_open_to_buy,
    COUNT(*) - COUNT(revol_util) AS revol_util,
    COUNT(*) - COUNT(pct_tl_nvr_dlq) AS pct_never_late
FROM loans_clean;

SELECT loan_id, issue_month, split, target, loan_amnt, annual_inc, emp_length_years, fico, credit_history_months
FROM loans_clean
WHERE loan_id = 68407277;
