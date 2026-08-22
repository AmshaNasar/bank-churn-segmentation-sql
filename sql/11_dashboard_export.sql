-- =============================================================================
-- 11_dashboard_export.sql — Export the analytics table for Looker Studio
-- Run from the REPO ROOT:  psql churn -f sql/11_dashboard_export.sql
--
-- WHY CUSTOMER-LEVEL AND NOT PRE-AGGREGATED
-- -----------------------------------------
-- The instinct is to export the summary tables we already built. Resist it.
--
-- A BI tool aggregates at query time. If you feed it pre-aggregated rows, its
-- filters can only HIDE rows — they cannot recompute. Filter a summary table to
-- "Germany" and you get Germany's pre-computed number, but any chart combining
-- segments now shows an average-of-averages, which is wrong whenever the groups
-- differ in size (and they do — France is 2x Spain).
--
-- Feeding it customer-level rows means every filter genuinely recalculates.
-- 10,000 rows x 15 columns = 150,000 cells, comfortably inside Google Sheets'
-- 10 million cell limit.
--
-- The churned flag is exported as INTEGER 0/1, not a boolean. Looker Studio can
-- average an integer to get a rate directly; booleans need casting first.
-- =============================================================================

\copy (SELECT customer_id, geography, gender, age, age_band, tenure, ROUND(balance, 2) AS balance, CASE WHEN has_balance THEN 'Has balance' ELSE 'Zero balance' END AS balance_status, num_of_products, CASE WHEN has_credit_card THEN 'Yes' ELSE 'No' END AS has_credit_card, CASE WHEN is_active THEN 'Active' ELSE 'Inactive' END AS engagement, age_band || ' / ' || CASE WHEN is_active THEN 'active' ELSE 'inactive' END AS segment, churned::int AS churned, CASE WHEN churned THEN ROUND(balance, 2) ELSE 0 END AS balance_lost, ROUND(estimated_salary, 2) AS estimated_salary FROM customers ORDER BY customer_id) TO 'exports/dashboard_customers.csv' WITH (FORMAT csv, HEADER true);


-- -----------------------------------------------------------------------------
-- A second, small table for the driver-summary chart.
--
-- This one IS pre-aggregated, and correctly so: "validated / confounded / null"
-- is an analyst's verdict, not something a BI tool can compute. Six rows.
-- -----------------------------------------------------------------------------
\copy (SELECT * FROM (VALUES ('Germany vs France/Spain', 16.12, 'Validated', 3.8e-66), ('Inactive vs active', 12.58, 'Validated', 6.0e-55), ('Female vs male', 8.62, 'Validated', 1.7e-26), ('Has balance vs none', 10.26, 'Confounded by geography', NULL), ('Tenure (max-min spread)', 5.78, 'No detectable effect', NULL), ('Has credit card vs none', 0.63, 'No detectable effect', 0.475)) AS t(driver, gap_pp, verdict, p_value)) TO 'exports/dashboard_drivers.csv' WITH (FORMAT csv, HEADER true);


SELECT 'exported' AS status,
       (SELECT COUNT(*) FROM customers) AS customer_rows;
