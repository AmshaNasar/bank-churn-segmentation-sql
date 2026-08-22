-- =============================================================================
-- 04_baseline.sql — The single number every later figure is compared against
-- Run:  psql churn -f sql/04_baseline.sql
--
-- Establish this FIRST and write it down. Without a baseline, "Germany churns
-- at 32%" is meaningless — 32% is either alarming or unremarkable depending on
-- what the rest of the book does. Every segment result from here on gets
-- reported as a gap against this number, in percentage points.
--
-- A note on units, because interviewers do test this:
--   "20.4% to 32.4%" is a 12 PERCENTAGE POINT (pp) rise.
--   It is a 59% RELATIVE rise.
--   Both are correct; saying "a 12% rise" is wrong. Use pp for absolute gaps.
-- =============================================================================

SELECT
    COUNT(*)                                       AS customers,
    COUNT(*) FILTER (WHERE churned)                AS churned,
    ROUND(100.0 * AVG(churned::int), 2)            AS churn_rate_pct,
    SUM(balance)                                   AS total_deposits,
    SUM(balance) FILTER (WHERE churned)            AS deposits_of_churners,
    ROUND(100.0 * SUM(balance) FILTER (WHERE churned)
          / NULLIF(SUM(balance), 0), 2)            AS pct_deposits_at_risk
FROM customers;

-- Note the two different lenses above:
--   churn_rate_pct       = what share of PEOPLE left
--   pct_deposits_at_risk = what share of MONEY left with them
-- If the second is larger than the first, the customers leaving are worth more
-- than average — which changes the business priority entirely. This gap is the
-- seed of the whole recommendation.


-- -----------------------------------------------------------------------------
-- FILTER vs CASE WHEN — worth knowing both
--
-- These two are equivalent:
--     COUNT(*) FILTER (WHERE churned)
--     COUNT(CASE WHEN churned THEN 1 END)
--
-- FILTER is cleaner and is standard SQL, but it is not supported in MySQL or
-- older SQL Server. In an interview using a non-Postgres dialect, reach for
-- CASE WHEN. Knowing that FILTER exists and why you would use it is itself a
-- good signal.
-- -----------------------------------------------------------------------------
