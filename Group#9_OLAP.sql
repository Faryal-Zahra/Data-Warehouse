------------------------------------------------------------------
     -- PART 2: OLAP QUERIES AND AGGREGATIONS
------------------------------------------------------------------


--  Query 1: Monthly total transaction amount and fraud count
-- =====================================================================

-- Shows total monthly transactions and how many were marked as fraud.
-- Helps monitor fraud trends and seasonal behavior.

SELECT 
    d.year,
    d.month,
    ROUND(SUM(f.amount), 2) AS total_transaction_amount,
    COUNT(*) FILTER (WHERE f.fraud_label = TRUE) AS fraud_transactions
FROM dw.fact_transactions f
JOIN dw.dim_date d ON f.date_key = d.date_key
GROUP BY d.year, d.month
ORDER BY d.year, d.month;


--  Query 2: Top 10 customers by total spending
-- =====================================================================

-- Identifies customers with the highest spending.
-- Useful for CRM insights, loyalty analysis, and monitoring for anomalies.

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


--  Query 3: Fraud transaction ratio by merchant state
-- =====================================================================

-- Calculates the percentage of transactions that are fraudulent in each state.
-- Supports fraud detection and regional risk assessment.

SELECT 
    m.merchant_state,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (WHERE f.fraud_label = TRUE) AS fraud_transactions,
    ROUND( (COUNT(*) FILTER (WHERE f.fraud_label = TRUE) * 100.0) / COUNT(*), 2 ) AS fraud_percentage
FROM dw.fact_transactions f
JOIN dw.dim_merchant m ON f.merchant_key = m.merchant_key
GROUP BY m.merchant_state
ORDER BY fraud_percentage DESC;


--  Query 4: Card brand performance and fraud rate
-- =====================================================================

-- Compares total transactions and fraud rate across card brands.
-- Helps the bank identify risky or overused card types.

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


-- Query 5: Average transaction amount by merchant city
-- =====================================================================

-- Provides insight into spending behavior in different locations.
-- Helps the bank plan promotions or loyalty programs city-wise.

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
