-- =============================================================================
-- 05_churn_by_segment.sql — Churn rate by every single-variable dimension
-- Run:  psql churn -f sql/05_churn_by_segment.sql
--
-- READ THIS BEFORE INTERPRETING ANY RESULT BELOW:
-- A single-variable cut is a HYPOTHESIS, not a finding. We already proved that
-- this morning — "customers with balances churn more" turned out to be roughly
-- half a Germany effect. Everything in this file is a candidate to be tested
-- in 08_interactions.sql and validated statistically in the notebook.
-- =============================================================================


-- -----------------------------------------------------------------------------
-- PART 1: The pattern, shown once on a single dimension
--
-- Three things every segment query should return:
--   1. Segment size      — a 60% churn rate on 8 customers is noise
--   2. The churn rate    — the headline
--   3. Gap from baseline — so the reader never has to do mental arithmetic
--
-- CROSS JOIN against a one-row CTE is the cleanest way to make a scalar
-- available to every row. MAX(b.rate) is used only because the value must sit
-- inside an aggregate to survive the GROUP BY — it is constant, so MIN or AVG
-- would give the identical answer.
-- -----------------------------------------------------------------------------

WITH baseline AS (
    SELECT AVG(churned::int) AS rate FROM customers
)
SELECT
    c.geography                                           AS segment,
    COUNT(*)                                              AS customers,
    ROUND(100.0 * AVG(c.churned::int), 2)                 AS churn_rate_pct,
    ROUND(100.0 * (AVG(c.churned::int) - MAX(b.rate)), 2) AS pp_vs_baseline
FROM customers c
CROSS JOIN baseline b
GROUP BY c.geography
ORDER BY churn_rate_pct DESC;


-- -----------------------------------------------------------------------------
-- PART 2: Every dimension at once
--
-- Rather than copy-pasting Part 1 seven times, we stack the dimensions with
-- UNION ALL into a long (dimension, segment, churned) shape, then aggregate
-- once. This is the "unpivot" pattern — it turns seven wide columns into one
-- tall table.
--
-- Why bother: one result set is far easier to export, chart and filter than
-- seven. This is exactly the shape Looker Studio wants.
--
-- Note the ::text casts. UNION ALL requires every branch to have matching
-- types, and our dimensions are a mix of text, integer and boolean.
--
-- UNION ALL, not UNION: plain UNION deduplicates, which costs a sort and would
-- be wrong here anyway — we want every customer row counted once per dimension.
-- -----------------------------------------------------------------------------

WITH baseline AS (
    SELECT AVG(churned::int) AS rate FROM customers
),
stacked AS (
    SELECT 'geography'       AS dimension, geography              AS segment, churned FROM customers
    UNION ALL
    SELECT 'age_band',        age_band,                                       churned FROM customers
    UNION ALL
    SELECT 'num_of_products', num_of_products::text,                          churned FROM customers
    UNION ALL
    SELECT 'is_active',       is_active::text,                                churned FROM customers
    UNION ALL
    SELECT 'has_credit_card', has_credit_card::text,                          churned FROM customers
    UNION ALL
    SELECT 'has_balance',     has_balance::text,                              churned FROM customers
    UNION ALL
    SELECT 'gender',          gender,                                         churned FROM customers
)
SELECT
    s.dimension,
    s.segment,
    COUNT(*)                                              AS customers,
    ROUND(100.0 * AVG(s.churned::int), 2)                 AS churn_rate_pct,
    ROUND(100.0 * (AVG(s.churned::int) - MAX(b.rate)), 2) AS pp_vs_baseline
FROM stacked s
CROSS JOIN baseline b
GROUP BY s.dimension, s.segment
ORDER BY s.dimension, churn_rate_pct DESC;
