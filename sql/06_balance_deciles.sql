-- =============================================================================
-- 06_balance_deciles.sql — Does churn rise with balance, or peak somewhere?
-- Run:  psql churn -f sql/06_balance_deciles.sql
--
-- Why deciles instead of a simple AVG(balance) split by churned/retained?
-- An average hides shape. If churn peaks in the middle of the balance range
-- and falls at both ends, the two group averages could come out nearly
-- identical and you would conclude "balance does not matter" — wrongly.
-- Bucketing shows the shape. We already learned this lesson with age, where
-- churn peaks at 51-60 and then FALLS for 60+.
-- =============================================================================


-- -----------------------------------------------------------------------------
-- NTILE(10) splits the ordered rows into 10 groups of (almost) equal SIZE.
--
-- This is different from a histogram, which uses equal-WIDTH buckets.
-- Equal-size buckets are usually what you want for churn analysis, because
-- every bucket then carries the same statistical weight — no decile is
-- 8 customers wide.
--
-- Related window functions worth knowing for interviews:
--   NTILE(n)      - split into n equal-sized buckets
--   PERCENT_RANK()- relative rank from 0 to 1
--   CUME_DIST()   - cumulative distribution
--   ROW_NUMBER()  - sequential position, no ties
--   RANK()        - position with gaps after ties
--   DENSE_RANK()  - position with no gaps after ties
--
-- Zero-balance customers are EXCLUDED here and reported separately below.
-- Including them would jam ~36% of the book into the bottom deciles and
-- distort every boundary.
-- -----------------------------------------------------------------------------

WITH deciles AS (
    SELECT
        customer_id,
        balance,
        churned,
        geography,
        NTILE(10) OVER (ORDER BY balance) AS balance_decile
    FROM customers
    WHERE balance > 0
)
SELECT
    balance_decile,
    COUNT(*)                            AS customers,
    ROUND(MIN(balance), 0)              AS min_balance,
    ROUND(MAX(balance), 0)              AS max_balance,
    ROUND(100.0 * AVG(churned::int), 2) AS churn_rate_pct,
    -- how German is each decile? Germany has no zero-balance customers, so it
    -- is over-represented among balance holders — check it does not drive the
    -- pattern before believing any trend here.
    ROUND(100.0 * AVG((geography = 'Germany')::int), 1) AS pct_german
FROM deciles
GROUP BY balance_decile
ORDER BY balance_decile;


-- -----------------------------------------------------------------------------
-- The zero-balance group, reported separately for completeness
-- -----------------------------------------------------------------------------
SELECT
    'zero balance'                      AS balance_decile,
    COUNT(*)                            AS customers,
    0                                   AS min_balance,
    0                                   AS max_balance,
    ROUND(100.0 * AVG(churned::int), 2) AS churn_rate_pct,
    ROUND(100.0 * AVG((geography = 'Germany')::int), 1) AS pct_german
FROM customers
WHERE balance = 0;
