/*
===============================================================================
Part-to-Whole Analysis - Gold Layer (dw_gold)
===============================================================================
Purpose:
    Measure how much each product category contributes to overall revenue,
    showing both raw sales totals and percentage share of total sales.

Prerequisite:
    Requires 'dw_gold' views (fact_sales, dim_customers, dim_products) from:
    https://github.com/hariomyadav-git/sql-data-warehouse-project
===============================================================================
*/

USE dw_gold;

-- ----------------------------------------------------------------------------
-- Category Contribution to Total Sales
-- ----------------------------------------------------------------------------
WITH category_sales AS (
    SELECT
        p.category          AS category,
        SUM(s.sales_amount) AS total_sales
    FROM fact_sales AS s
    LEFT JOIN dim_products AS p
        ON s.product_key = p.product_key
    GROUP BY p.category
)
SELECT
    category,
    total_sales,
    SUM(total_sales) OVER ()                                 AS overall_sales,
    ROUND((total_sales / SUM(total_sales) OVER ()) * 100, 2) AS pct_of_total
FROM category_sales
ORDER BY total_sales DESC;
