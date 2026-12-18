/*
===============================================================================
Product Report View - Gold Layer (dw_gold.report_products)
===============================================================================
Purpose:
    Consolidate key product attributes, performance tiers, and sales metrics
    into a single reusable analytical view for reporting and BI tools.

Highlights:
    1. Retrieves core product and sales transaction columns.
    2. Segments products by total revenue (High, Mid, or Low Performer).
    3. Aggregates product-level metrics (orders, customers, quantity, sales).
    4. Calculates key KPIs:
       - recency (months since last sale)
       - avg_order_revenue (AOR)
       - avg_monthly_revenue

Prerequisite:
    Requires 'dw_gold' views (fact_sales, dim_products) from:
    https://github.com/hariomyadav-git/sql-data-warehouse-project
===============================================================================
*/

USE dw_gold;

CREATE OR REPLACE VIEW dw_gold.report_products AS

-- ----------------------------------------------------------------------------
-- 1. Base Query: Retrieves core sales and product attributes
-- ----------------------------------------------------------------------------
WITH base_query AS (
    SELECT
        s.customer_key,
        s.order_number,
        s.product_key,
        s.order_date,
        s.quantity,
        p.product_number,
        p.product_name,
        p.category,
        p.subcategory,
        p.cost,
        s.price,
        s.sales_amount
    FROM fact_sales AS s
    LEFT JOIN dim_products AS p
        ON s.product_key = p.product_key
    WHERE s.order_date IS NOT NULL
),

-- ----------------------------------------------------------------------------
-- 2. Product Aggregation: Summarizes key metrics at the product level
-- ----------------------------------------------------------------------------
product_aggregation AS (
    SELECT
        product_key,
        product_number,
        product_name,
        category,
        subcategory,
        COUNT(DISTINCT customer_key)                        AS total_customers,
        COUNT(DISTINCT order_number)                        AS total_orders,
        SUM(quantity)                                       AS total_quantity_sold,
        SUM(sales_amount)                                   AS total_sales,
        MAX(order_date)                                     AS last_sale_date,
        TIMESTAMPDIFF(MONTH, MIN(order_date), MAX(order_date)) AS lifespan_months
    FROM base_query
    GROUP BY
        product_key,
        product_number,
        product_name,
        category,
        subcategory
)

-- ----------------------------------------------------------------------------
-- 3. Final Report: Adds performance segments, recency, and derived KPIs
-- ----------------------------------------------------------------------------
SELECT
    product_key,
    product_number,
    product_name,
    category,
    subcategory,
    last_sale_date,
    TIMESTAMPDIFF(MONTH, last_sale_date, CURDATE()) AS recency_months,
    CASE
        WHEN total_sales > 1000000 THEN 'High-Performer'
        WHEN total_sales BETWEEN 100000 AND 1000000 THEN 'Mid-Performer'
        ELSE 'Low-Performer'
    END AS product_segment,
    lifespan_months,
    total_orders,
    total_sales,
    total_quantity_sold,
    total_customers,
    ROUND(
        CASE
            WHEN total_orders = 0 THEN 0
            ELSE total_sales / total_orders
        END, 2
    ) AS avg_order_revenue,
    ROUND(
        CASE
            WHEN lifespan_months = 0 THEN total_sales
            ELSE total_sales / lifespan_months
        END, 2
    ) AS avg_monthly_revenue
FROM product_aggregation;
