------------------------------------------------------------------
     -- PART 2: MOLAP SUMMARY TABLES
------------------------------------------------------------------

CREATE SCHEMA IF NOT EXISTS molap;

-- MOLAP Table for Query 1: Monthly total transaction amount and fraud count
-- =====================================================================
-- Precomputes monthly totals and fraud counts for faster OLAP reporting.

DROP TABLE IF EXISTS molap.molap_monthly_transactions CASCADE;
CREATE TABLE molap.molap_monthly_transactions AS
SELECT 
    d.year,
    d.month,
    ROUND(SUM(f.amount), 2) AS total_transaction_amount,
    COUNT(*) FILTER (WHERE f.fraud_label = TRUE) AS fraud_transactions
FROM dw.fact_transactions f
JOIN dw.dim_date d ON f.date_key = d.date_key
GROUP BY d.year, d.month
ORDER BY d.year, d.month;

SELECT *
FROM molap.molap_monthly_transactions


-- MOLAP Table for Query 2: Top 10 customers by total spending
-- =====================================================================
-- Precomputes total spending per customer for CRM dashboards.

DROP TABLE IF EXISTS molap.molap_top_customers CASCADE;
CREATE TABLE molap.molap_top_customers AS
SELECT 
    c.customer_id,
    c.gender,
    c.current_age,
    ROUND(SUM(f.amount), 2) AS total_spent
FROM dw.fact_transactions f
JOIN dw.dim_customer c ON f.customer_key = c.customer_key
GROUP BY c.customer_id, c.gender, c.current_age
ORDER BY total_spent DESC
LIMIT 10;

SELECT *
FROM molap.molap_top_customers

-- MOLAP Table for Query 3: Fraud transaction ratio by merchant state
-- =====================================================================
-- Precomputes fraud percentage per state for risk monitoring.

DROP TABLE IF EXISTS molap.molap_fraud_by_state CASCADE;
CREATE TABLE molap.molap_fraud_by_state AS
SELECT 
    m.merchant_state,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (WHERE f.fraud_label = TRUE) AS fraud_transactions,
    ROUND( (COUNT(*) FILTER (WHERE f.fraud_label = TRUE) * 100.0) / COUNT(*), 2 ) AS fraud_percentage
FROM dw.fact_transactions f
JOIN dw.dim_merchant m ON f.merchant_key = m.merchant_key
GROUP BY m.merchant_state
ORDER BY fraud_percentage DESC;

SELECT *
FROM molap.molap_fraud_by_state


-- MOLAP Table for Query 4: Card brand performance and fraud rate
-- =====================================================================
-- Precomputes transaction counts, total amounts, and fraud rates by card brand.

DROP TABLE IF EXISTS molap.molap_card_brand_performance CASCADE;
CREATE TABLE molap.molap_card_brand_performance AS
SELECT 
    cd.card_brand,
    COUNT(f.fact_id) AS total_transactions,
    ROUND(SUM(f.amount), 2) AS total_amount,
    COUNT(*) FILTER (WHERE f.fraud_label = TRUE) AS fraud_transactions,
    ROUND( (COUNT(*) FILTER (WHERE f.fraud_label = TRUE) * 100.0) / COUNT(*), 2 ) AS fraud_rate_percentage
FROM dw.fact_transactions f
JOIN dw.dim_card cd ON f.card_key = cd.card_key
GROUP BY cd.card_brand
ORDER BY total_transactions DESC;

SELECT *
FROM molap.molap_card_brand_performance


-- MOLAP Table for Query 5: Average transaction amount by merchant city
-- =====================================================================
-- Precomputes average, min, max, and count of transactions per city.

DROP TABLE IF EXISTS molap.molap_transactions_by_city CASCADE;
CREATE TABLE molap.molap_transactions_by_city AS
SELECT
    m.merchant_city,
    COUNT(f.transaction_id) AS num_transactions,
    ROUND(AVG(f.amount), 2) AS avg_transaction_amount,
    ROUND(MAX(f.amount), 2) AS max_transaction_amount,
    ROUND(MIN(f.amount), 2) AS min_transaction_amount
FROM dw.fact_transactions f
JOIN dw.dim_merchant m ON f.merchant_key = m.merchant_key
GROUP BY m.merchant_city
ORDER BY avg_transaction_amount DESC
LIMIT 10;

SELECT *
FROM molap.molap_transactions_by_city
