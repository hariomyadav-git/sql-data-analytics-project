/*
===============================================================================
Performance Analysis - Gold Layer (dw_gold)
===============================================================================
Purpose:
    Evaluate each product's yearly sales performance against its prior-year
    sales (YoY) and its historical yearly average using window functions.

Prerequisite:
    Requires 'dw_gold' views (fact_sales, dim_customers, dim_products) from:
    https://github.com/hariomyadav-git/sql-data-warehouse-project
===============================================================================
*/

USE dw_gold;

-- ----------------------------------------------------------------------------
-- Yearly Product Sales vs. Previous Year & Historical Average
-- ----------------------------------------------------------------------------
WITH yearly_product_sales AS (
    SELECT
        YEAR(s.order_date)  AS order_year,
        p.product_name      AS product_name,
        SUM(s.sales_amount) AS current_sales
    FROM fact_sales AS s
    LEFT JOIN dim_products AS p
        ON s.product_key = p.product_key
    WHERE s.order_date IS NOT NULL
    GROUP BY
        YEAR(s.order_date),
        p.product_name
)
SELECT
    order_year,
    product_name,
    current_sales,
    LAG(current_sales) OVER (
        PARTITION BY product_name
        ORDER BY order_year ASC
    ) AS prev_year_sales,
    ROUND(AVG(current_sales) OVER (
        PARTITION BY product_name
    ), 2) AS avg_sales,
    current_sales - ROUND(AVG(current_sales) OVER (
        PARTITION BY product_name
    ), 2) AS diff_from_avg
FROM yearly_product_sales
ORDER BY product_name, order_year;
