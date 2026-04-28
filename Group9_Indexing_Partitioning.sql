
-- 1. INDEXING

-- 1a. B-TREE Index
-- Purpose: Speed up range queries on transaction date
-- Column: date_key (fact_transactions -> dim_date)
DROP INDEX IF EXISTS idx_fact_transactions_date_key;
CREATE INDEX idx_fact_transactions_date_key
ON dw.fact_transactions USING btree (date_key);

-- Test B-Tree Index performance
EXPLAIN ANALYZE
SELECT COUNT(*) AS num_transactions
FROM dw.fact_transactions f
JOIN dw.dim_date d ON f.date_key = d.date_key
WHERE d.full_date BETWEEN '2025-01-01' AND '2025-12-31';

-------------------------------------------------
-- 1b. B-TREE Index for low-cardinality boolean column
-- Purpose: Speed up filtering by fraud_label (boolean)
-- Column: fraud_label
DROP INDEX IF EXISTS idx_fact_transactions_fraud_label;
CREATE INDEX idx_fact_transactions_fraud_label
ON dw.fact_transactions USING btree (fraud_label);

-- Test Index performance
EXPLAIN ANALYZE
SELECT COUNT(*) AS num_frauds
FROM dw.fact_transactions
WHERE fraud_label = TRUE;

-------------------------------------------------

-- 2. MATERIALIZED VIEW

-- Purpose: Cache heavy aggregation for DSS queries
-- Pre-aggregated monthly fraud totals by merchant_state

DROP MATERIALIZED VIEW IF EXISTS dw.mv_monthly_fraud_summary;

CREATE MATERIALIZED VIEW dw.mv_monthly_fraud_summary AS
SELECT
    d.year,
    d.month,
    m.merchant_state,
    COUNT(*) AS num_transactions,
    SUM(CASE WHEN f.fraud_label THEN 1 ELSE 0 END) AS num_frauds,
    SUM(f.amount) AS total_amount
FROM dw.fact_transactions f
JOIN dw.dim_date d ON f.date_key = d.date_key
JOIN dw.dim_merchant m ON f.merchant_key = m.merchant_key
GROUP BY d.year, d.month, m.merchant_state
ORDER BY d.year, d.month, m.merchant_state;

-- Test performance with materialized view
EXPLAIN ANALYZE
SELECT *
FROM dw.mv_monthly_fraud_summary
WHERE merchant_state = 'CA'
ORDER BY year, month;

-------------------------------------------------

-- 3. PARTITIONING (Optional Bonus)

-- Create a new partitioned fact table
-------------------------------------------------

-- Drop parent table if exists
DROP TABLE IF EXISTS dw.partitioned_fact_transactions CASCADE;

-- Parent partitioned table
-- Note: PRIMARY KEY and UNIQUE include partitioning column "date_key"
CREATE TABLE dw.partitioned_fact_transactions (
    fact_id BIGSERIAL,
    transaction_id BIGINT,
    date_key DATE NOT NULL,
    customer_key BIGINT,
    card_key BIGINT,
    merchant_key BIGINT,
    mcc_key BIGINT,
    amount NUMERIC(18,2),
    use_chip BOOLEAN,
    fraud_label BOOLEAN,
    anomaly_flag BOOLEAN DEFAULT FALSE,
    raw_amount TEXT,
    raw_date TEXT,
    error TEXT,
    PRIMARY KEY (fact_id, date_key),
    UNIQUE (transaction_id, date_key)
) PARTITION BY RANGE (date_key);

-------------------------------------------------
-- Create yearly partitions
-------------------------------------------------

-- Partition for 2025
DROP TABLE IF EXISTS dw.partitioned_fact_transactions_2025;
CREATE TABLE dw.partitioned_fact_transactions_2025 PARTITION OF dw.partitioned_fact_transactions
FOR VALUES FROM ('2025-01-01') TO ('2026-01-01');

-- Partition for 2026
DROP TABLE IF EXISTS dw.partitioned_fact_transactions_2026;
CREATE TABLE dw.partitioned_fact_transactions_2026 PARTITION OF dw.partitioned_fact_transactions
FOR VALUES FROM ('2026-01-01') TO ('2027-01-01');

-------------------------------------------------
-- Insert data from original fact_transactions table
-------------------------------------------------
INSERT INTO dw.partitioned_fact_transactions (
    transaction_id, date_key, customer_key, card_key,
    merchant_key, mcc_key, amount, use_chip, fraud_label,
    anomaly_flag, raw_amount, raw_date, error
)
SELECT
    f.transaction_id,
    d.full_date AS date_key,
    f.customer_key, f.card_key, f.merchant_key, f.mcc_key,
    f.amount, f.use_chip, f.fraud_label,
    f.anomaly_flag, f.raw_amount, f.raw_date, f.error_key
FROM dw.fact_transactions f
JOIN dw.dim_date d ON d.date_key = f.date_key
WHERE d.full_date BETWEEN '2025-01-01' AND '2026-12-31';

-------------------------------------------------
-- Test query to check partition routing
-------------------------------------------------

EXPLAIN ANALYZE
SELECT COUNT(*) 
FROM dw.partitioned_fact_transactions
WHERE date_key BETWEEN '2025-01-01' AND '2025-12-31';
