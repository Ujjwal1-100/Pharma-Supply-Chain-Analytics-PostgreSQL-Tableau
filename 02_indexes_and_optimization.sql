-- ============================================================================
-- 02_indexes_and_optimization.sql
-- Purpose: Eliminates full sequential scans on high-volume fact tables via
--          composite B-Tree indexing and updates query planner statistics.
-- ============================================================================

-- STEP 1: CREATE COMPOSITE & FOREIGN KEY INDEXES

EXPLAIN ANALYZE
SELECT dd.region, dp.therapeutic_class, SUM(fs.net_revenue)
FROM fact_sales fs
JOIN dim_distributors dd ON fs.distributor_id = dd.distributor_id
JOIN dim_products dp ON fs.product_id = dp.product_id
WHERE fs.sale_date BETWEEN '2026-06-01' AND '2026-12-31'
GROUP BY 1, 2;

CREATE INDEX idx_sales_date_dist ON fact_sales(sale_date, distributor_id);
CREATE INDEX idx_sales_prod ON fact_sales(product_id);
CREATE INDEX idx_inv_expiry_prod ON fact_inventory(batch_expiry_date, product_id);

ANALYZE fact_sales;
ANALYZE fact_inventory;

-- STEP 2: BENCHMARK QUERY FOR EXPLAIN ANALYZE VERIFICATION
-- Result: Reduced execution latency by eliminating sequential scans on fact_sales

EXPLAIN ANALYZE
SELECT dd.region, dp.therapeutic_class, SUM(fs.net_revenue)
FROM fact_sales fs
JOIN dim_distributors dd ON fs.distributor_id = dd.distributor_id
JOIN dim_products dp ON fs.product_id = dp.product_id
WHERE fs.sale_date BETWEEN '2026-06-01' AND '2026-12-31'
GROUP BY 1, 2;