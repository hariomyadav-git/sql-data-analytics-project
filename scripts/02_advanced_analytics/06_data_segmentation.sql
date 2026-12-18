/*
===============================================================================
Data Segmentation - Gold Layer (dw_gold)
===============================================================================
Purpose:
    Group products into standardized cost brackets and classify customers into
    behavioral tiers (VIP, Regular, New) based on lifespan and total spending.

Prerequisite:
    Requires 'dw_gold' views (fact_sales, dim_customers, dim_products) from:
    https://github.com/hariomyadav-git/sql-data-warehouse-project
===============================================================================
*/

USE dw_gold;

-- ----------------------------------------------------------------------------
-- 1. Product Segmentation by Cost Range
--    Buckets active products into cost tiers and counts products per bracket
-- ----------------------------------------------------------------------------
WITH product_cost_range AS (
    SELECT
        product_key,
        product_name,
        cost,
        CASE
            WHEN cost < 100 THEN 'Below 100'
            WHEN cost BETWEEN 100 AND 500 THEN '100-500'
            WHEN cost BETWEEN 500 AND 1000 THEN '500-1000'
            ELSE 'Above 1000'
        END AS cost_range
    FROM dim_products
)
SELECT
    cost_range,
    COUNT(product_key) AS total_products
FROM product_cost_range
GROUP BY cost_range
ORDER BY total_products DESC;


-- ----------------------------------------------------------------------------
-- 2. Customer Segmentation by Spending & Lifespan
--    - VIP     : >= 12 months lifespan AND > 5,000 total sales
--    - Regular : >= 12 months lifespan AND <= 5,000 total sales
--    - New     : < 12 months lifespan
-- ----------------------------------------------------------------------------
WITH customer_segments AS (
    SELECT
        s.customer_key,
        CONCAT(c.first_name, ' ', c.last_name)                     AS full_name,
        TIMESTAMPDIFF(MONTH, MIN(s.order_date), MAX(s.order_date)) AS lifespan_months,
        SUM(s.sales_amount)                                        AS total_sales,
        CASE
            WHEN TIMESTAMPDIFF(MONTH, MIN(s.order_date), MAX(s.order_date)) >= 12
             AND SUM(s.sales_amount) > 5000  THEN 'VIP'
            WHEN TIMESTAMPDIFF(MONTH, MIN(s.order_date), MAX(s.order_date)) >= 12
             AND SUM(s.sales_amount) <= 5000 THEN 'Regular'
            ELSE 'New'
        END                                                        AS customer_segment
    FROM fact_sales AS s
    LEFT JOIN dim_customers AS c
        ON s.customer_key = c.customer_key
    WHERE s.order_date IS NOT NULL
    GROUP BY
        s.customer_key,
        c.first_name,
        c.last_name
)
SELECT
    customer_segment,
    COUNT(customer_key) AS total_customers
FROM customer_segments
GROUP BY customer_segment
ORDER BY total_customers DESC;
