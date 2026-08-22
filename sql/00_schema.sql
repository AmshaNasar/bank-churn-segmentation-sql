-- =============================================================================
-- 00_schema.sql — Define the raw landing table ONLY
-- Run:  psql churn -f sql/00_schema.sql
--
-- WARNING: this drops and recreates raw_customers, destroying any loaded data.
-- Run it once at the start, then run 01_load.sql. Do NOT re-run it after
-- loading unless you intend to reload from the CSV.
--
-- This file deliberately contains no transformation logic. Keeping "define
-- the landing table", "load the file" and "transform into analytics" in three
-- separate scripts means each can be re-run without destroying the others'
-- work. That separation is the whole point of the numbered file structure.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- The raw landing table
--
-- Why declare every type by hand instead of letting a tool infer them?
-- Inference guesses. It will happily read a customer_id as a float, or a
-- numeric balance as text because one row has an odd character. Declaring
-- types means the load FAILS LOUDLY on bad data instead of silently
-- corrupting it. That is the behaviour you want.
--
-- NUMERIC(14,2) rather than FLOAT for money: floats have rounding error, and
-- you never want rounding error in a balance.
-- -----------------------------------------------------------------------------

DROP TABLE IF EXISTS raw_customers;

CREATE TABLE raw_customers (
    row_number       INTEGER,
    customer_id      BIGINT,
    surname          TEXT,
    credit_score     INTEGER,
    geography        TEXT,
    gender           TEXT,
    age              INTEGER,
    tenure           INTEGER,
    balance          NUMERIC(14,2),
    num_of_products  INTEGER,
    has_cr_card      SMALLINT,
    is_active_member SMALLINT,
    estimated_salary NUMERIC(14,2),
    exited           SMALLINT
);
