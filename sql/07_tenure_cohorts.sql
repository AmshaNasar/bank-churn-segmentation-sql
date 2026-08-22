-- =============================================================================
-- 07_tenure_cohorts.sql — Does loyalty protect against churn?
-- Run:  psql churn -f sql/07_tenure_cohorts.sql
--
-- IMPORTANT LIMITATION, state this in the README and say it out loud in any
-- interview about this project:
--
-- This is NOT a real cohort analysis. A true cohort analysis follows groups of
-- customers who joined at the same time FORWARD THROUGH TIME, measuring what
-- fraction remain at month 1, 2, 3 and so on. That requires event timestamps.
-- This dataset is a single snapshot and has none.
--
-- What we have instead is `tenure` — years with the bank as of the snapshot.
-- Grouping by it gives a PSEUDO-COHORT: a comparison of customers at different
-- life stages, all observed at the same moment.
--
-- Why the distinction matters: pseudo-cohorts suffer survivorship bias. The
-- 10-year group only contains people who ALREADY survived 10 years. Anyone who
-- left in year 3 never appears in it. So a flat churn line across tenure does
-- not mean tenure is irrelevant — it means something more subtle, and you
-- cannot untangle it without time-series data.
--
-- Being able to explain this distinction is worth more than the result itself.
-- =============================================================================

WITH baseline AS (
    SELECT AVG(churned::int) AS rate FROM customers
)
SELECT
    c.tenure                                              AS years_with_bank,
    COUNT(*)                                              AS customers,
    ROUND(100.0 * AVG(c.churned::int), 2)                 AS churn_rate_pct,
    ROUND(100.0 * (AVG(c.churned::int) - MAX(b.rate)), 2) AS pp_vs_baseline,
    ROUND(AVG(c.balance), 0)                              AS avg_balance,
    ROUND(100.0 * AVG(c.is_active::int), 1)               AS pct_active,
    ROUND(AVG(c.age), 1)                                  AS avg_age
FROM customers c
CROSS JOIN baseline b
GROUP BY c.tenure
ORDER BY c.tenure;


-- -----------------------------------------------------------------------------
-- Tenure crossed with activity
--
-- The real question is not "does tenure protect?" but "does tenure protect
-- ONCE YOU ACCOUNT FOR whether the customer is still engaged?" Long tenure
-- plus inactivity may be the worst combination in the book — a dormant
-- long-standing customer.
-- -----------------------------------------------------------------------------
SELECT
    CASE
        WHEN tenure <= 2 THEN '0-2 years'
        WHEN tenure <= 5 THEN '3-5 years'
        WHEN tenure <= 8 THEN '6-8 years'
        ELSE '9-10 years'
    END AS tenure_group,
    COUNT(*)                                                         AS customers,
    ROUND(100.0 * AVG(churned::int) FILTER (WHERE is_active), 2)     AS active_churn_pct,
    ROUND(100.0 * AVG(churned::int) FILTER (WHERE NOT is_active), 2) AS inactive_churn_pct,
    ROUND(100.0 * (AVG(churned::int) FILTER (WHERE NOT is_active)
                 - AVG(churned::int) FILTER (WHERE is_active)), 2)   AS activity_gap_pp
FROM customers
GROUP BY tenure_group
ORDER BY tenure_group;
