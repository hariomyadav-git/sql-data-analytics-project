/*
===============================================================================
Customer Report View - Gold Layer (dw_gold.report_customers)
===============================================================================
Purpose:
    Consolidate key customer demographics, behavior segments, and transactional
    KPIs into a single reusable analytical view for reporting and BI tools.

Highlights:
    1. Retrieves core columns (names, ages, order & product details).
    2. Segments customers into VIP, Regular, or New tiers and age brackets.
    3. Aggregates customer-level metrics (orders, sales, quantity, lifespan).
    4. Calculates key KPIs:
       - recency (months since last order)
       - avg_order_value (AOV)
       - avg_monthly_spend

Prerequisite:
    Requires 'dw_gold' views (fact_sales, dim_customers) from:
    https://github.com/hariomyadav-git/sql-data-warehouse-project
===============================================================================
*/

USE dw_gold;

CREATE OR REPLACE VIEW dw_gold.report_customers AS

-- ----------------------------------------------------------------------------
-- 1. Base Query: Retrieves core transaction and customer columns
-- ----------------------------------------------------------------------------
WITH base_query AS (
    SELECT
        s.order_number,
        s.product_key,
        s.order_date,
        s.sales_amount,
        s.quantity,
        c.customer_key,
        c.customer_number,
        CONCAT(c.first_name, ' ', c.last_name)       AS customer_name,
        TIMESTAMPDIFF(YEAR, c.birthdate, CURDATE())  AS age
    FROM fact_sales AS s
    LEFT JOIN dim_customers AS c
        ON s.customer_key = c.customer_key
    WHERE s.order_date IS NOT NULL
),

-- ----------------------------------------------------------------------------
-- 2. Customer Aggregation: Summarizes key metrics at the customer level
-- ----------------------------------------------------------------------------
customer_aggregation AS (
    SELECT
        customer_key,
        customer_number,
        customer_name,
        age,
        COUNT(DISTINCT order_number)                        AS total_orders,
        SUM(sales_amount)                                   AS total_sales,
        SUM(quantity)                                       AS total_quantity,
        COUNT(DISTINCT product_key)                         AS total_products,
        MAX(order_date)                                     AS last_order_date,
        TIMESTAMPDIFF(MONTH, MIN(order_date), MAX(order_date)) AS lifespan_months
    FROM base_query
    GROUP BY
        customer_key,
        customer_number,
        customer_name,
        age
)

-- ----------------------------------------------------------------------------
-- 3. Final Report: Adds segments, recency, and derived KPIs
-- ----------------------------------------------------------------------------
SELECT
    customer_key,
    customer_number,
    customer_name,
    age,
    CASE
        WHEN age < 20 THEN 'Under 20'
        WHEN age BETWEEN 20 AND 39 THEN '20-39'
        WHEN age BETWEEN 40 AND 49 THEN '40-49'
        ELSE '50 and Above'
    END AS age_group,
    CASE
        WHEN lifespan_months >= 12 AND total_sales > 5000  THEN 'VIP'
        WHEN lifespan_months >= 12 AND total_sales <= 5000 THEN 'Regular'
        ELSE 'New'
    END AS customer_segment,
    last_order_date,
    TIMESTAMPDIFF(MONTH, last_order_date, CURDATE()) AS recency_months,
    total_orders,
    total_sales,
    ROUND(
        CASE
            WHEN total_orders = 0 THEN 0
            ELSE total_sales / total_orders
        END, 2
    ) AS avg_order_value,
    ROUND(
        CASE
            WHEN lifespan_months = 0 THEN total_sales
            ELSE total_sales / lifespan_months
        END, 2
    ) AS avg_monthly_spend,
    total_quantity,
    total_products,
    lifespan_months
FROM customer_aggregation;
