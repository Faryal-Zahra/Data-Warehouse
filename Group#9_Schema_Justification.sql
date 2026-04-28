------------------------------------------------------------------
     -- PART 1: SCHEMA IMPLEMENTATION JUSTIFICATION
------------------------------------------------------------------


--  1. PRIMARY KEY JUSTIFICATION
-- ================================================================

-- Each table has a surrogate key (BIGSERIAL) as its PRIMARY KEY to ensure
-- uniqueness and optimized joins in the star schema.

-- DIMENSIONS
-- dw.dim_date        ->  date_key (PK) - surrogate key ensures one row per date.
-- dw.dim_customer    ->  customer_key (PK) - uniquely identifies each customer.
-- dw.dim_card        ->  card_key (PK) - uniquely identifies each card record.
-- dw.dim_merchant    ->  merchant_key (PK) - unique merchant identifier.
-- dw.dim_mcc         ->  mcc_key (PK) - unique merchant category code.

-- FACT TABLE
-- dw.fact_transactions -> fact_id (PK)
-- Each record in this table represents one unique transaction.
-- The table also stores foreign keys that connect to all dimension tables
-- (like date, customer, card, merchant, and mcc). 
-- This allows analysts to easily join and group data from different angles 
-- — for example, to find total transactions by month, by customer, or by merchant.


-- Staging and ETL tables have natural keys (e.g., transaction_id, id) defined
-- as PRIMARY KEYs only to ensure data integrity during raw and cleaned loading.


--  2. FOREIGN KEY JUSTIFICATION
-- ================================================================

-- The fact table establishes relationships to all dimensions through FK constraints,
-- enabling a clean star schema join model:

--   date_key      ->  dw.dim_date(date_key)
--   customer_key  ->  dw.dim_customer(customer_key)
--   card_key      ->  dw.dim_card(card_key)
--   merchant_key  ->  dw.dim_merchant(merchant_key)
--   mcc_key       ->  dw.dim_mcc(mcc_key)

-- This ensures referential integrity
-- every transaction is associated with valid dimension entries, enforcing consistency.


--  3. INDEXING STRATEGY
-- ================================================================

-- Indexes improve query performance, especially on large analytical workloads.
-- Below are the top 3 columns (besides PK/FK) identified for indexing:

-- (1) dw.fact_transactions.date_key
--     -> Frequently filtered or grouped by time (e.g., daily/quarterly reports).
--       Indexing improves joins and time-series aggregations.

-- (2) dw.fact_transactions.customer_key
--     -> Commonly used in behavioral or customer-level fraud analytics.
--       Indexing speeds up queries like “Total spend per customer” or
--       “Fraud rate by demographic segment”.

-- (3) dw.dim_merchant.merchant_id
--     -> Often used for lookups and joins to link transactions to specific
--       merchants or locations during reporting and anomaly detection.

-- Optional future indexes (if query patterns demand):
--     dw.fact_transactions.fraud_label (for filtered fraud queries)
--     dw.dim_card.card_id (for faster lookups on card metadata)
--     dw.dim_date.full_date (for direct date-based searches)


--  4. DESIGN DECISIONS SUMMARY
-- ================================================================

-- Star Schema:
--   Enables simplified joins, faster aggregation, and optimized BI queries.
--   Fact table stores transactional measures (amount, fraud label, anomaly flag).
--   Dimensions store descriptive attributes (customer, card, merchant, etc.).

-- Surrogate Keys:
--   BIGSERIAL surrogate keys ensure consistency even if source system
--   identifiers (e.g., card_id, merchant_id) change or contain inconsistencies.

-- Data Quality Layers:
--   - staging: raw unvalidated ingestion from source files
--   - etl: cleaned, standardized, and typed data
--   - dw/dw_etl: analytics-ready star schema for reporting and machine learning

-- Referential Integrity:
--   Foreign keys enforce consistent relationships between fact and dimension tables.

-- Indexing Plan:
--   Index on frequently queried join/filter columns ensures that as data grows,
--   analytical queries remain performant and scalable.

