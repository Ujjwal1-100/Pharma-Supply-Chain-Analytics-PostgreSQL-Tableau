# Pharma & Hospital Supply Chain Analytics (PostgreSQL + Tableau)

An end-to-end commercial intelligence and inventory risk solution designed to track regional sales velocity, prevent near-expiry pharmaceutical write-offs, and predict distributor stockouts across **550,700+ records**.

🔗 **[Explore the Live Interactive Dashboard on Tableau Public](https://public.tableau.com/app/profile/ujjwal.agarwal4303/viz/PharmaHospitalSupplyChainAnalyticsPostgreSQLTableau/ExecutiveCommercialPulse)**

---

## 📊 Executive Dashboards

### 1. Pharma & Hospital Commercial Command Center
![Commercial Command Center](dashboard_commercial_pulse.png)

### 2. Inventory Expiry & Stockout Risk Simulator
![Inventory Expiry Simulator](dashboard_expiry_simulator.png)

---

## 🏗️ Architecture & Tech Stack
* **Database Engine:** PostgreSQL (Normalized 3NF Star Schema)
* **Advanced SQL Engineering:** CTEs, Window Functions (`SUM() OVER`, `LAG()`), 30-Day Rolling Sales Velocity, Composite B-Tree Indexing (`EXPLAIN ANALYZE`), Transactional Stored Procedures (`PL/pgSQL`)
* **BI & Visualization:** Tableau (`FIXED` LOD Expressions, What-If Simulation Parameters, Dual-Axis Charts, Cross-Dashboard Navigation & Filter Actions)

---

## 📂 Repository Structure
* [`01_schema_and_data.sql`](01_schema_and_data.sql) — DDL for 2 dimension tables (`dim_products`, `dim_distributors`) and 2 fact tables (`fact_sales`, `fact_inventory`) populated with 550,700 synthetic records via `generate_series`.
* [`02_indexes_and_optimization.sql`](02_indexes_and_optimization.sql) — Composite B-Tree indexing and `ANALYZE` statistics optimization verified via `EXPLAIN ANALYZE`.
* [`03_analytical_views.sql`](03_analytical_views.sql) — Pre-aggregated SQL views powering MoM regional growth, expiry capital-at-risk aging, and 30-day rolling stockout alerts.
* [`04_stored_procedures.sql`](04_stored_procedures.sql) — Transactional stored procedure (`sp_apply_expiry_clearance`) automating bulk clearance discounts for `<30-day` expiring batches.

---

## ⚡ Query Optimization Proof (`EXPLAIN ANALYZE`)
Eliminated full sequential scans on 500,000+ sales rows using composite B-Tree indexes (`idx_sales_date_dist`, `idx_sales_prod`, `idx_inv_expiry_prod`):

| Before Indexing (Sequential Scan) | After Indexing (Index / Bitmap Scan) |
| :---: | :---: |
| ![Before Indexing](explain_before.png) | ![After Indexing](explain_after.png) |

---

## 💡 Key Business Insights
1. **Commercial Velocity:** Tracks **₹9.07B** cumulative portfolio revenue (**₹388.85M** latest month, **+3.3% MoM**) across 5 therapeutic classes and 4 Indian regions using `FIXED` LOD market-share matrices.
2. **What-If Clearance Simulator:** Models sell-through elasticity on **₹882.22M** in near-expiry inventory (`<90 days`), demonstrating **₹122.41M in net write-off savings** at a 15% clearance discount.
3. **Stockout Prevention:** Flags critical distributor-SKU pairs with `<7 days` of inventory cover using 30-day rolling sales velocity.
