-- ============================================================================
-- 04_stored_procedures.sql
-- Purpose: Automates bulk clearance discount updates for near-expiry batches
--          (<30 days) while recalculating net revenue transactionally.
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_apply_expiry_clearance(p_discount_pct NUMERIC)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE fact_sales fs
    SET discount_pct = p_discount_pct,
        net_revenue = ROUND((fs.units_sold * dp.mrp * (1 - p_discount_pct / 100.0))::NUMERIC, 2)
    FROM dim_products dp, fact_inventory fi
    WHERE fs.product_id = dp.product_id
      AND fs.product_id = fi.product_id
      AND (fi.batch_expiry_date - DATE '2027-01-01') BETWEEN 0 AND 30
      AND fs.sale_date >= DATE '2026-12-15';
END;
$$;

-- Example Transactional Execution (Commented out to prevent accidental mutation):
-- BEGIN;
-- CALL sp_apply_expiry_clearance(15.0);
-- COMMIT;