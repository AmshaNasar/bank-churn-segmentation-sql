-- =============================================================================
-- 10_segment_profiles.sql — Profile the k-means clusters in SQL
-- Run AFTER analysis/segmentation.py has written the customer_segments table.
-- Run:  psql churn -f sql/10_segment_profiles.sql
--
-- This is the round trip that makes the project an analytics workflow:
--   SQL  -> Python (cluster) -> back into SQL (profile alongside everything else)
--
-- Once the labels are a table in the database, they join to every other
-- attribute and get profiled with the same deposit-share idiom used in 09.
-- =============================================================================

SELECT
    s.cluster_id,
    COUNT(*)                                                       AS customers,
    ROUND(AVG(c.age), 1)                                           AS avg_age,
    ROUND(AVG(c.balance), 0)                                       AS avg_balance,
    ROUND(AVG(c.num_of_products), 2)                               AS avg_products,
    ROUND(100.0 * AVG(c.is_active::int), 1)                        AS pct_active,
    ROUND(100.0 * AVG((c.geography = 'Germany')::int), 1)          AS pct_german,
    ROUND(100.0 * AVG(c.churned::int), 2)                          AS churn_rate_pct,
    ROUND(100.0 * SUM(c.balance) / SUM(SUM(c.balance)) OVER (), 2) AS pct_of_deposits,
    ROUND(SUM(c.balance) FILTER (WHERE c.churned), 0)              AS deposits_lost
FROM customers c
JOIN customer_segments s USING (customer_id)
GROUP BY s.cluster_id
ORDER BY churn_rate_pct DESC;


-- -----------------------------------------------------------------------------
-- The same profile for the RULE-BASED segmentation, which outperformed k-means.
-- This is the table the recommendation memo is built from.
-- -----------------------------------------------------------------------------
SELECT
    age_band,
    CASE WHEN is_active THEN 'active' ELSE 'inactive' END          AS engagement,
    COUNT(*)                                                       AS customers,
    ROUND(100.0 * AVG(churned::int), 2)                            AS churn_rate_pct,
    ROUND(100.0 * SUM(balance) / SUM(SUM(balance)) OVER (), 2)     AS pct_of_deposits,
    ROUND(SUM(balance) FILTER (WHERE churned), 0)                  AS deposits_lost,
    ROUND(100.0 * SUM(balance) FILTER (WHERE churned)
          / NULLIF(SUM(SUM(balance) FILTER (WHERE churned)) OVER (), 0), 2)
                                                                   AS pct_of_all_losses
FROM customers
GROUP BY age_band, is_active
ORDER BY churn_rate_pct DESC;
