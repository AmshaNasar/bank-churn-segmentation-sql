-- =============================================================================
-- 02_transform.sql — Build the clean analytics table from raw_customers
-- Run from the REPO ROOT:  psql churn -f sql/02_transform.sql
--
-- Safe to re-run any time. It only reads raw_customers, never drops it — so
-- if you change an age band or add a derived field, just re-run this one file.
-- =============================================================================
--
-- This is the single most important idea in the project.
--
-- Every derived field — age bands, the has_balance flag, the booleans — is
-- defined ONCE, here. Every later query reads from this table.
--
-- Why it matters: if each query defined its own age bands, query 5 might use
-- 18-30 while query 8 uses 18-29, and your final numbers would quietly
-- disagree with each other. Defining them once makes that impossible.
--
-- This is the same reason production analytics teams build modelled tables
-- instead of writing raw SQL against source data every time. If asked in an
-- interview "why not just query raw_customers directly?" — that is the answer.
--
-- Dropped columns: row_number (a meaningless row index) and surname (no
-- analytical signal, and it is personal data — no reason to carry it).
-- =============================================================================

DROP TABLE IF EXISTS customers;

CREATE TABLE customers AS
SELECT
    customer_id,
    credit_score,
    geography,
    gender,
    age,
    tenure,
    balance,
    num_of_products,
    estimated_salary,

    -- 0/1 integers become real booleans, so later queries read as English:
    --   WHERE is_active     instead of     WHERE is_active_member = 1
    --
    -- Note: we write (col = 1) rather than col::boolean because Postgres has
    -- no smallint -> boolean cast (only integer -> boolean). You would need
    -- col::int::boolean to make a cast work. The comparison is clearer and
    -- does not depend on knowing that quirk.
    (has_cr_card = 1)      AS has_credit_card,
    (is_active_member = 1) AS is_active,
    (exited = 1)           AS churned,

    -- A zero balance is not missing data — it is a genuine customer state.
    -- Flagging it lets us test whether *having* a balance predicts churn,
    -- separately from how large that balance is.
    (balance > 0)          AS has_balance,

    -- Age bands for reporting. Continuous age is right for statistical tests;
    -- bands are right for charts and for talking to non-technical readers.
    -- We keep both.
    CASE
        WHEN age < 31 THEN '18-30'
        WHEN age < 41 THEN '31-40'
        WHEN age < 51 THEN '41-50'
        WHEN age < 61 THEN '51-60'
        ELSE '60+'
    END                    AS age_band

FROM raw_customers;


-- A primary key does two jobs here:
--   1. It enforces that customer_id is unique — if the source data had
--      duplicates, this statement fails and tells us immediately.
--   2. It gives us a clean join key for the k-means cluster labels later.
ALTER TABLE customers ADD PRIMARY KEY (customer_id);


-- Confirm the rebuild. Expect 10000.
SELECT COUNT(*) AS customers_built FROM customers;
