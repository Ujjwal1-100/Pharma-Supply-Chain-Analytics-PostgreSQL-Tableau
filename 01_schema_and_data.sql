-- ============================================================================
-- 01_schema_and_data.sql
-- Purpose: Initializes the normalized 3NF Star Schema (pharma_supply_chain)
--          and populates 550,700 synthetic records across dimension & fact tables.
-- ============================================================================

-- PART 1: TABLE DEFINITIONS (DIMENSION & FACT TABLES)

-- 1. Dimension: Products (500 Drugs)
CREATE TABLE dim_products (
    product_id SERIAL PRIMARY KEY,
    drug_name VARCHAR(100) NOT NULL,
    therapeutic_class VARCHAR(50) NOT NULL,
    unit_cost NUMERIC(10, 2) NOT NULL,
    mrp NUMERIC(10, 2) NOT NULL,
    shelf_life_months INT NOT NULL
);

-- 2. Dimension: Distributors (200 Partners)
CREATE TABLE dim_distributors (
    distributor_id SERIAL PRIMARY KEY,
    distributor_name VARCHAR(100) NOT NULL,
    region VARCHAR(20) NOT NULL,
    city_tier VARCHAR(20) NOT NULL
);

-- 3. Fact: Sales Transactions (500,000 Rows)
CREATE TABLE fact_sales (
    sale_id BIGSERIAL PRIMARY KEY,
    sale_date DATE NOT NULL,
    product_id INT REFERENCES dim_products(product_id),
    distributor_id INT REFERENCES dim_distributors(distributor_id),
    units_sold INT NOT NULL,
    discount_pct NUMERIC(5, 2) NOT NULL,
    net_revenue NUMERIC(12, 2) NOT NULL
);

-- 4. Fact: Batch Inventory & Expiry (50,000 Rows)
CREATE TABLE fact_inventory (
    batch_id BIGSERIAL PRIMARY KEY,
    product_id INT REFERENCES dim_products(product_id),
    distributor_id INT REFERENCES dim_distributors(distributor_id),
    stock_on_hand INT NOT NULL,
    batch_expiry_date DATE NOT NULL,
    reorder_level INT NOT NULL
);


-- PART 2: SYNTHETIC DATA GENERATION (500 Products, 200 Distributors, 500K Sales, 50K Batches)

-- 1. Insert 500 Products
INSERT INTO dim_products (drug_name, therapeutic_class, unit_cost, mrp, shelf_life_months)
SELECT
    'Drug_' || g || '_' || (ARRAY['Tab','Cap','Inj','Syr'])[1 + (g % 4)],
    (ARRAY['Oncology','Cardiology','Diabetes','Anti-Infectives','Neurology'])[1 + (g % 5)],
    ROUND((50 + RANDOM() * 450)::NUMERIC, 2) AS unit_cost,
    0 AS mrp,
    (ARRAY[12, 18, 24, 36])[1 + (g % 4)]
FROM generate_series(1, 500) AS g;

UPDATE dim_products SET mrp = ROUND((unit_cost * (1.25 + RANDOM() * 0.25))::NUMERIC, 2);

-- 2. Insert 200 Distributors
INSERT INTO dim_distributors (distributor_name, region, city_tier)
SELECT
    'MedCorp_Dist_' || g,
    (ARRAY['North','South','East','West'])[1 + (g % 4)],
    (ARRAY['Metro','Tier-1','Tier-2'])[1 + (g % 3)]
FROM generate_series(1, 200) AS g;

-- 3. Insert 500,000 Sales Records (Jan 1, 2025 – Dec 31, 2026)
INSERT INTO fact_sales (sale_date, product_id, distributor_id, units_sold, discount_pct, net_revenue)
SELECT
    DATE '2025-01-01' + (FLOOR(RANDOM() * 730))::INT,
    1 + (FLOOR(RANDOM() * 500))::INT,
    1 + (FLOOR(RANDOM() * 200))::INT,
    (5 + FLOOR(RANDOM() * 95))::INT,
    ROUND((RANDOM() * 18)::NUMERIC, 2),
    0
FROM generate_series(1, 500000);

UPDATE fact_sales fs
SET net_revenue = ROUND((fs.units_sold * dp.mrp * (1 - fs.discount_pct / 100.0))::NUMERIC, 2)
FROM dim_products dp
WHERE fs.product_id = dp.product_id;

-- 4. Insert 50,000 Inventory Batches (Anchored to Jan 1, 2027)
INSERT INTO fact_inventory (product_id, distributor_id, stock_on_hand, batch_expiry_date, reorder_level)
SELECT
    1 + (FLOOR(RANDOM() * 500))::INT,
    1 + (FLOOR(RANDOM() * 200))::INT,
    (10 + FLOOR(RANDOM() * 490))::INT,
    DATE '2027-01-01' + (FLOOR(RANDOM() * 365) - 30)::INT, -- Includes expired, <30d, 31-90d, and healthy batches
    (50 + FLOOR(RANDOM() * 100))::INT
FROM generate_series(1, 50000);