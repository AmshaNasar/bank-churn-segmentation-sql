-- =============================================================================
-- 01_load.sql — Load the CSV into raw_customers, then rebuild the analytics table
-- Run from the REPO ROOT:  psql churn -f sql/01_load.sql
-- =============================================================================
--
-- Why \copy and not COPY?
--   COPY  (no backslash) runs on the DATABASE SERVER and reads a path on the
--         server's filesystem. It needs superuser rights.
--   \copy (backslash) is a psql client command — it reads the file on YOUR
--         machine and streams it to the server. No special permissions.
--   For local work \copy is almost always what you want.
--
-- The path is relative to where you RUN psql from, not to this file.
-- Run from the repo root and it resolves correctly.
-- =============================================================================

\copy raw_customers FROM 'data/Churn_Modelling.csv' WITH (FORMAT csv, HEADER true);


-- Confirm the load. Expect 10000.
SELECT COUNT(*) AS rows_loaded FROM raw_customers;
