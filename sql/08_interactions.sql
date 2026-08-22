-- =============================================================================
-- 08_interactions.sql — Two-way cuts: where the real insight lives
-- Run:  psql churn -f sql/08_interactions.sql
--
-- Single-variable cuts are table stakes; every version of this project on
-- GitHub has them. Two-way cuts answer the question a product team actually
-- asks: not "who churns?" but "which COMBINATION of attributes should we act
-- on first?"
--
-- They also serve as confound checks. Three findings have already been
-- reshaped by stratification in this project:
--   - "customers with balances churn more"  -> roughly half was Germany
--   - "balance size predicts churn"          -> collapsed entirely into Germany
--   - "Germany churns more"                  -> SURVIVED, holds in every age band
--
-- The discipline: never report a single-variable finding until you have tried
-- to kill it with a second variable.
-- =============================================================================


-- -----------------------------------------------------------------------------
-- INTERACTION 1: Geography x Activity
-- Is the inactivity effect uniform across markets, or worse somewhere?
-- -----------------------------------------------------------------------------
SELECT
    'geography x activity' AS interaction,
    geography              AS segment,
    COUNT(*)                                                         AS customers,
    ROUND(100.0 * AVG(churned::int) FILTER (WHERE is_active), 2)     AS active_churn_pct,
    ROUND(100.0 * AVG(churned::int) FILTER (WHERE NOT is_active), 2) AS inactive_churn_pct,
    ROUND(100.0 * (AVG(churned::int) FILTER (WHERE NOT is_active)
                 - AVG(churned::int) FILTER (WHERE is_active)), 2)   AS gap_pp
FROM customers
GROUP BY geography
ORDER BY gap_pp DESC;


-- -----------------------------------------------------------------------------
-- INTERACTION 2: Age band x Activity
--
-- This is the most decision-relevant cut in the project. Age is the strongest
-- driver and activity is the most fixable one. If the activity gap is widest
-- in the high-churn age bands, that intersection is where a re-engagement
-- programme earns the most.
-- -----------------------------------------------------------------------------
SELECT
    'age x activity'  AS interaction,
    age_band          AS segment,
    COUNT(*)                                                         AS customers,
    ROUND(100.0 * AVG(churned::int) FILTER (WHERE is_active), 2)     AS active_churn_pct,
    ROUND(100.0 * AVG(churned::int) FILTER (WHERE NOT is_active), 2) AS inactive_churn_pct,
    ROUND(100.0 * (AVG(churned::int) FILTER (WHERE NOT is_active)
                 - AVG(churned::int) FILTER (WHERE is_active)), 2)   AS gap_pp
FROM customers
GROUP BY age_band
ORDER BY age_band;


-- -----------------------------------------------------------------------------
-- INTERACTION 3: Products x Activity
--
-- The 3-4 product group churns at 80%+. Is that friction unavoidable, or does
-- engagement rescue them? If inactive 3-product holders churn at 95% while
-- active ones churn at 40%, the problem is engagement. If both churn at 80%,
-- the problem is the product itself. Very different recommendations.
-- -----------------------------------------------------------------------------
SELECT
    'products x activity' AS interaction,
    num_of_products::text AS segment,
    COUNT(*)                                                         AS customers,
    ROUND(100.0 * AVG(churned::int) FILTER (WHERE is_active), 2)     AS active_churn_pct,
    ROUND(100.0 * AVG(churned::int) FILTER (WHERE NOT is_active), 2) AS inactive_churn_pct,
    ROUND(100.0 * (AVG(churned::int) FILTER (WHERE NOT is_active)
                 - AVG(churned::int) FILTER (WHERE is_active)), 2)   AS gap_pp
FROM customers
GROUP BY num_of_products
ORDER BY num_of_products;


-- -----------------------------------------------------------------------------
-- INTERACTION 4: The three-way cut — Age x Geography x Activity
--
-- Restricted to the two high-churn age bands so the cells stay large enough to
-- mean anything. Watch the customer counts: below roughly 100 per cell, treat
-- any rate as indicative only.
-- -----------------------------------------------------------------------------
SELECT
    age_band,
    geography,
    COUNT(*)                                                         AS customers,
    ROUND(100.0 * AVG(churned::int) FILTER (WHERE is_active), 2)     AS active_churn_pct,
    ROUND(100.0 * AVG(churned::int) FILTER (WHERE NOT is_active), 2) AS inactive_churn_pct,
    ROUND(100.0 * AVG(churned::int), 2)                              AS overall_churn_pct
FROM customers
WHERE age_band IN ('41-50', '51-60')
GROUP BY age_band, geography
ORDER BY age_band, overall_churn_pct DESC;
