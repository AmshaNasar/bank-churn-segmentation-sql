-- =============================================================================
-- 03_data_quality.sql — Check the data before trusting any number from it
-- Run:  psql churn -f sql/03_data_quality.sql
--
-- Put these results in the README. "Checked, none found" reads as diligence;
-- saying nothing reads as not having checked.
-- =============================================================================


-- -----------------------------------------------------------------------------
-- CHECK 1: Completeness — row count, duplicates, nulls
--
-- COUNT(*) counts every row.
-- COUNT(col) counts only rows where col IS NOT NULL.
-- So COUNT(*) - COUNT(col) is the null count for that column. Handy idiom.
-- -----------------------------------------------------------------------------
SELECT
    'completeness'                              AS check_name,
    COUNT(*)                                    AS total_rows,
    COUNT(*) - COUNT(DISTINCT customer_id)      AS duplicate_customer_ids,
    COUNT(*) - COUNT(credit_score)              AS null_credit_score,
    COUNT(*) - COUNT(age)                       AS null_age,
    COUNT(*) - COUNT(balance)                   AS null_balance,
    COUNT(*) - COUNT(geography)                 AS null_geography,
    COUNT(*) - COUNT(exited)                    AS null_exited
FROM raw_customers;


-- -----------------------------------------------------------------------------
-- CHECK 2: Range sanity — is anything physically implausible?
--
-- We are looking for: negative ages, credit scores outside 350-850, negative
-- balances, tenure above 10. Any of these means a parsing or source problem.
-- -----------------------------------------------------------------------------
SELECT
    'ranges'          AS check_name,
    MIN(age)          AS min_age,
    MAX(age)          AS max_age,
    MIN(credit_score) AS min_credit_score,
    MAX(credit_score) AS max_credit_score,
    MIN(balance)      AS min_balance,
    MAX(balance)      AS max_balance,
    MIN(tenure)       AS min_tenure,
    MAX(tenure)       AS max_tenure,
    MIN(num_of_products) AS min_products,
    MAX(num_of_products) AS max_products
FROM customers;


-- -----------------------------------------------------------------------------
-- CHECK 3: Categorical values — are there typos or unexpected categories?
--
-- A stray 'france' next to 'France' would silently split a segment in two.
-- -----------------------------------------------------------------------------
SELECT geography, COUNT(*) AS customers
FROM customers
GROUP BY geography
ORDER BY customers DESC;

SELECT gender, COUNT(*) AS customers
FROM customers
GROUP BY gender
ORDER BY customers DESC;


-- -----------------------------------------------------------------------------
-- CHECK 4: The zero-balance question
--
-- Roughly a third of customers have balance = 0. This is the judgement call
-- that shapes the whole analysis: is that missing data, or a real state?
--
-- Reasoning: the values are exactly 0.00, not NULL, and they cluster by
-- geography — consistent with genuinely empty accounts rather than a data
-- fault. So we treat "has a balance" as a real customer attribute and test
-- whether it predicts churn, rather than dropping or imputing those rows.
--
-- Whatever you conclude, state the reasoning in the README. Interviewers care
-- far more about the justification than the choice.
-- -----------------------------------------------------------------------------
SELECT
    has_balance,
    COUNT(*)                            AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_base,
    ROUND(100.0 * AVG(churned::int), 2) AS churn_rate_pct
FROM customers
GROUP BY has_balance
ORDER BY has_balance;
