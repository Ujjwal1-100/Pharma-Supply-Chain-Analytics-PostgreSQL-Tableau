-- ============================================================================
-- 03_analytical_views.sql
-- Purpose: Pre-aggregates complex business logic, window functions, and risk
--          metrics in PostgreSQL to power downstream Tableau dashboards.
-- ============================================================================

-- VIEW 1: Monthly Regional Revenue, YTD Running Totals & MoM Growth %
-- Techniques: Common Table Expressions (CTEs), Window Functions (SUM OVER, LAG), NULLIF

CREATE OR REPLACE VIEW vw_monthly_regional_growth AS
WITH monthly_sales AS (
    SELECT
        DATE_TRUNC('month', fs.sale_date)::DATE AS sales_month,
        dd.region,
        dp.therapeutic_class,
        SUM(fs.units_sold) AS total_units,
        SUM(fs.net_revenue) AS monthly_revenue
    FROM fact_sales fs
    JOIN dim_distributors dd ON fs.distributor_id = dd.distributor_id
    JOIN dim_products dp ON fs.product_id = dp.product_id
    GROUP BY 1, 2, 3
)
SELECT
    sales_month,
    region,
    therapeutic_class,
    total_units,
    monthly_revenue,
    SUM(monthly_revenue) OVER (PARTITION BY region, therapeutic_class ORDER BY sales_month) AS ytd_running_revenue,
    LAG(monthly_revenue) OVER (PARTITION BY region, therapeutic_class ORDER BY sales_month) AS prev_month_revenue,
    ROUND(
        ((monthly_revenue - LAG(monthly_revenue) OVER (PARTITION BY region, therapeutic_class ORDER BY sales_month))
        / NULLIF(LAG(monthly_revenue) OVER (PARTITION BY region, therapeutic_class ORDER BY sales_month), 0)) * 100,
    2) AS mom_growth_pct
FROM monthly_sales;


-- VIEW 2: Inventory Expiry Aging & Capital Leakage Engine
-- Techniques: Date Arithmetic, Conditional CASE Bucketing, Multi-Table Joins

CREATE OR REPLACE VIEW vw_inventory_expiry_risk AS
SELECT
    fi.batch_id,
    dp.drug_name,
    dp.therapeutic_class,
    dd.distributor_name,
    dd.region,
    dd.city_tier,
    fi.stock_on_hand,
    fi.batch_expiry_date,
    (fi.batch_expiry_date - DATE '2027-01-01') AS days_to_expiry,
    CASE
        WHEN (fi.batch_expiry_date - DATE '2027-01-01') < 0 THEN 'Expired'
        WHEN (fi.batch_expiry_date - DATE '2027-01-01') <= 30 THEN 'Critical (<30 Days)'
        WHEN (fi.batch_expiry_date - DATE '2027-01-01') <= 90 THEN 'Warning (31-90 Days)'
        ELSE 'Healthy (>90 Days)'
    END AS expiry_bucket,
    ROUND((fi.stock_on_hand * dp.unit_cost)::NUMERIC, 2) AS capital_at_risk
FROM fact_inventory fi
JOIN dim_products dp ON fi.product_id = dp.product_id
JOIN dim_distributors dd ON fi.distributor_id = dd.distributor_id;

-- VIEW 3: 30-Day Rolling Sales Velocity & Stockout Alert Predictor
-- Techniques: Multi-CTE Chaining, Rolling 30-Day Velocity, LEFT JOIN & COALESCE

CREATE OR REPLACE VIEW vw_stockout_predictor AS
WITH recent_velocity AS (
    SELECT
        product_id,
        distributor_id,
        SUM(units_sold) / 30.0 AS avg_daily_sales
    FROM fact_sales
    WHERE sale_date >= DATE '2026-12-02'
    GROUP BY 1, 2
),
current_stock AS (
    SELECT
        product_id,
        distributor_id,
        SUM(stock_on_hand) AS total_stock,
        MAX(reorder_level) AS reorder_level
    FROM fact_inventory
    WHERE batch_expiry_date > DATE '2027-01-01'
    GROUP BY 1, 2
)
SELECT
    dp.drug_name,
    dp.therapeutic_class,
    dd.distributor_name,
    dd.region,
    cs.total_stock,
    ROUND(COALESCE(rv.avg_daily_sales, 0), 2) AS avg_daily_sales,
    CASE
        WHEN COALESCE(rv.avg_daily_sales, 0) = 0 THEN 999
        ELSE ROUND(cs.total_stock / rv.avg_daily_sales, 1)
    END AS days_of_cover,
    CASE
        WHEN cs.total_stock <= cs.reorder_level OR (cs.total_stock / NULLIF(rv.avg_daily_sales, 0)) < 7 THEN 'Immediate Reorder'
        ELSE 'Sufficient'
    END AS stock_status
FROM current_stock cs
JOIN dim_products dp ON cs.product_id = dp.product_id
JOIN dim_distributors dd ON cs.distributor_id = dd.distributor_id
LEFT JOIN recent_velocity rv ON cs.product_id = rv.product_id AND cs.distributor_id = rv.distributor_id;