/*
===============================================================================
Changes Over Time Analysis - Gold Layer (dw_gold)
===============================================================================
Purpose:
    Track sales performance, customer activity, items sold, and unique products
    across yearly and monthly time intervals.
===============================================================================
*/

USE dw_gold;

-- ----------------------------------------------------------------------------
-- 1. Yearly Trend
--    Overall performance aggregated by calendar year
-- ----------------------------------------------------------------------------
SELECT
    YEAR(order_date)             AS order_year,
    SUM(sales_amount)            AS total_sales,
    COUNT(DISTINCT customer_key) AS total_customers,
    SUM(quantity)                AS total_items,
    COUNT(DISTINCT product_key)  AS total_products
FROM fact_sales
WHERE order_date IS NOT NULL
GROUP BY order_year
ORDER BY order_year;


-- ----------------------------------------------------------------------------
-- 2. Monthly Seasonality
--    Combined performance by month across all years (1 = Jan to 12 = Dec)
-- ----------------------------------------------------------------------------
SELECT
    MONTH(order_date)            AS order_month,
    SUM(sales_amount)            AS total_sales,
    COUNT(DISTINCT customer_key) AS total_customers,
    SUM(quantity)                AS total_items,
    COUNT(DISTINCT product_key)  AS total_products
FROM fact_sales
WHERE order_date IS NOT NULL
GROUP BY order_month
ORDER BY order_month;


-- ----------------------------------------------------------------------------
-- 3. Year-Month Breakdown
--    Detailed monthly performance separated by year
-- ----------------------------------------------------------------------------
SELECT
    YEAR(order_date)             AS order_year,
    MONTH(order_date)            AS order_month,
    SUM(sales_amount)            AS total_sales,
    COUNT(DISTINCT customer_key) AS total_customers,
    SUM(quantity)                AS total_items,
    COUNT(DISTINCT product_key)  AS total_products
FROM fact_sales
WHERE order_date IS NOT NULL
GROUP BY order_year, order_month
ORDER BY order_year, order_month;


-- ----------------------------------------------------------------------------
-- 4. Chronological Monthly Trend (Date Truncated)
--    Single YYYY-MM-01 date column ready for time-series charts in BI tools
-- ----------------------------------------------------------------------------
SELECT
    DATE_FORMAT(order_date, '%Y-%m-01') AS order_month,
    SUM(sales_amount)                   AS total_sales,
    COUNT(DISTINCT customer_key)        AS total_customers,
    SUM(quantity)                       AS total_items,
    COUNT(DISTINCT product_key)         AS total_products
FROM fact_sales
WHERE order_date IS NOT NULL
GROUP BY order_month
ORDER BY order_month;
