-- =============================================================================
-- 09_money_at_risk.sql — Turn churn rates into money. The memo is built here.
-- Run:  psql churn -f sql/09_money_at_risk.sql
--
-- Churn rate alone prioritises nothing. A 100% churn rate on 60 customers
-- holding no deposits is a curiosity; a 40% churn rate on a segment holding a
-- fifth of the balance sheet is a board-level problem.
--
-- The ranking metric is: churn rate x deposits held.
-- =============================================================================


-- -----------------------------------------------------------------------------
-- PART 1: The priority table — every age x activity cell, sized in money
--
-- SUM(SUM(balance)) OVER () is the share-of-total idiom. The inner SUM
-- aggregates within the GROUP BY; the outer windowed SUM totals those results
-- across all groups. It saves a self-join or a second scan.
--
-- CAREFUL with integer division: SUM(balance) is NUMERIC here so the division
-- is safe. If you ever build this on integer columns, cast to numeric first or
-- Postgres silently truncates every ratio to a whole number.
-- -----------------------------------------------------------------------------
SELECT
    age_band,
    CASE WHEN is_active THEN 'active' ELSE 'inactive' END AS engagement,
    COUNT(*)                                                        AS customers,
    ROUND(100.0 * AVG(churned::int), 2)                             AS churn_rate_pct,
    ROUND(SUM(balance), 0)                                          AS deposits_held,
    ROUND(100.0 * SUM(balance) / SUM(SUM(balance)) OVER (), 2)      AS pct_of_deposits,
    ROUND(SUM(balance) FILTER (WHERE churned), 0)                   AS deposits_lost,
    ROUND(100.0 * SUM(balance) FILTER (WHERE churned)
          / NULLIF(SUM(SUM(balance) FILTER (WHERE churned)) OVER (), 0), 2)
                                                                    AS pct_of_all_losses
FROM customers
GROUP BY age_band, is_active
ORDER BY deposits_lost DESC;


-- -----------------------------------------------------------------------------
-- PART 2: The candidate target segment, defined and sized
--
-- Based on the interaction analysis: inactive customers aged 41+ are where the
-- activity gap explodes. This query sizes that group as a single population so
-- the memo has one number to quote.
-- -----------------------------------------------------------------------------
WITH totals AS (
    SELECT
        COUNT(*)                            AS all_customers,
        SUM(balance)                        AS all_deposits,
        SUM(balance) FILTER (WHERE churned) AS all_deposits_lost
    FROM customers
)
SELECT
    'Inactive, aged 41+'                                          AS segment,
    COUNT(*)                                                      AS customers,
    ROUND(100.0 * COUNT(*) / MAX(t.all_customers), 2)             AS pct_of_customer_base,
    ROUND(100.0 * AVG(c.churned::int), 2)                         AS churn_rate_pct,
    ROUND(SUM(c.balance), 0)                                      AS deposits_held,
    ROUND(100.0 * SUM(c.balance) / MAX(t.all_deposits), 2)        AS pct_of_all_deposits,
    ROUND(SUM(c.balance) FILTER (WHERE c.churned), 0)             AS deposits_lost,
    ROUND(100.0 * SUM(c.balance) FILTER (WHERE c.churned)
          / MAX(t.all_deposits_lost), 2)                          AS pct_of_all_losses
FROM customers c
CROSS JOIN totals t
WHERE NOT c.is_active AND c.age >= 41;


-- -----------------------------------------------------------------------------
-- PART 3: Impact sizing — what is a re-engagement programme worth?
--
-- Assumption, stated openly: a programme that moves some inactive customers to
-- active behaviour brings their churn rate toward the ACTIVE rate in the same
-- age band. We model a 20% relative reduction in the gap, which is deliberately
-- conservative.
--
-- Show the arithmetic. A recommendation with a visible, challengeable
-- assumption is far stronger than a confident number with hidden ones.
-- -----------------------------------------------------------------------------
WITH cell AS (
    SELECT
        age_band,
        AVG(churned::int) FILTER (WHERE is_active)     AS active_rate,
        AVG(churned::int) FILTER (WHERE NOT is_active) AS inactive_rate,
        COUNT(*) FILTER (WHERE NOT is_active)          AS inactive_customers,
        AVG(balance) FILTER (WHERE NOT is_active)      AS avg_inactive_balance
    FROM customers
    WHERE age >= 41
    GROUP BY age_band
)
SELECT
    age_band,
    inactive_customers,
    ROUND(100.0 * inactive_rate, 2)                             AS current_churn_pct,
    ROUND(100.0 * active_rate, 2)                               AS active_benchmark_pct,
    ROUND(100.0 * (inactive_rate - active_rate), 2)             AS closable_gap_pp,
    -- 20% of the gap closed, applied to the inactive population
    ROUND(inactive_customers * (inactive_rate - active_rate) * 0.20, 0)
                                                                AS customers_retained,
    ROUND(inactive_customers * (inactive_rate - active_rate) * 0.20
          * avg_inactive_balance, 0)                            AS deposits_retained
FROM cell
ORDER BY deposits_retained DESC;
