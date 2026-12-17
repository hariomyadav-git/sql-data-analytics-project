/*
===============================================================================
Cumulative Analysis - Gold Layer (dw_gold)
===============================================================================
Purpose:
    Calculate monthly sales totals, running (cumulative) totals, and rolling
    averages—both overall and partitioned by year (Year-to-Date / YTD).
===============================================================================
*/

USE dw_gold;

-- ----------------------------------------------------------------------------
-- 1. Total Sales per Month
--    Seasonality view: sales summed by calendar month (1 = Jan to 12 = Dec)
-- ----------------------------------------------------------------------------
SELECT
    MONTH(order_date) AS order_month,
    SUM(sales_amount) AS total_sales
FROM fact_sales
WHERE order_date IS NOT NULL
GROUP BY order_month
ORDER BY order_month;


-- ----------------------------------------------------------------------------
-- 2. Running Total & Rolling Average (By Calendar Month)
--    Cumulative sales and expanding average across months 1 to 12
-- ----------------------------------------------------------------------------
SELECT
    order_month,
    total_sales,
    SUM(total_sales) OVER (ORDER BY order_month ASC)           AS running_total_sales,
    ROUND(AVG(total_sales) OVER (ORDER BY order_month ASC), 2) AS rolling_avg_sales
FROM (
    SELECT
        MONTH(order_date) AS order_month,
        SUM(sales_amount) AS total_sales
    FROM fact_sales
    WHERE order_date IS NOT NULL
    GROUP BY order_month
) AS t
ORDER BY order_month;


-- ----------------------------------------------------------------------------
-- 3. YTD Running Total & Rolling Average (Partitioned by Year)
--    Chronological monthly view that resets the running total every January
-- ----------------------------------------------------------------------------
SELECT
    order_month,
    total_sales,
    SUM(total_sales) OVER (
        PARTITION BY YEAR(order_month)
        ORDER BY order_month ASC
    ) AS running_total_sales,
    ROUND(AVG(total_sales) OVER (
        PARTITION BY YEAR(order_month)
        ORDER BY order_month ASC
    ), 2) AS rolling_avg_sales
FROM (
    SELECT
        DATE_FORMAT(order_date, '%Y-%m-01') AS order_month,
        SUM(sales_amount)                   AS total_sales
    FROM fact_sales
    WHERE order_date IS NOT NULL
    GROUP BY order_month
) AS t
ORDER BY order_month;
