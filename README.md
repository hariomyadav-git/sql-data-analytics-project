# SQL Data Analytics & EDA Project (MySQL)

> **Continuation of Data Warehouse Project:** This repository is **Part 2** of my end-to-end data engineering & analytics workflow. All scripts in this project run on the **`dw_gold`** Star Schema views (`fact_sales`, `dim_customers`, `dim_products`) built in **[sql-data-warehouse-project](https://github.com/hariomyadav-git/sql-data-warehouse-project)**. Build and populate that repository first before running the scripts here.

> **AI Usage Disclosure:** All SQL logic, analytical queries, data modeling decisions, and database workflows in this repository were written and tested by me in MySQL Workbench while learning along the SQL with Bara curriculum (adapted from SQL Server/T-SQL to MySQL). AI tools were used strictly for formatting SQL indentation, cleaning up typos, rephrasing inline comments for readability, and structuring documentation/Markdown guides.

---

## Project Overview

Once raw CRM and ERP data is cleaned and modeled into a Star Schema (`dw_gold`), the next job is turning those tables into actionable answers. I kept this project in a separate repository from the Data Warehouse so data engineering (ETL & modeling) and data analytics (EDA & reporting) stay cleanly separated.

This README doubles as a **step-by-step playbook**. If I—or anyone else learning SQL analytics—want to analyze a new Star Schema from scratch later, following these 8 scripts in order covers the full progression from first look to reusable reporting views.

### Tech Stack

* **Database Engine:** MySQL 8.0+
* **Source Layer:** `dw_gold` Star Schema (`fact_sales`, `dim_customers`, `dim_products`)
* **Tools:** MySQL Workbench, VS Code, Git/GitHub

---

## Analytics Workflow Overview

```mermaid
flowchart LR
    A["sql-data-warehouse-project\n(dw_gold Star Schema)"] --> B["Phase 1: EDA\n01_eda.sql"]
    B --> C["Phase 2: Time & Cumulative\n02_changes_over_time.sql\n03_cumulative_analysis.sql"]
    C --> D["Phase 3: Comparisons & Grouping\n04_performance_analysis.sql\n05_part_to_whole_analysis.sql\n06_data_segmentation.sql"]
    D --> E["Phase 4: Reporting Views\n07_report_customers.sql\n08_report_products.sql"]
    E --> F["BI Dashboards & Ad-Hoc Queries\n(Power BI / Excel / SQL)"]
```

---

## Repository Structure

```text
sql-data-analytics-project/
├── scripts/
│   ├── 01_eda.sql                      # Schema, dimensions, dates, KPIs, magnitude, ranking
│   ├── 02_changes_over_time.sql        # Yearly, monthly seasonality, and truncated time trends
│   ├── 03_cumulative_analysis.sql      # Running totals & rolling/expanding averages (overall + YTD)
│   ├── 04_performance_analysis.sql     # YoY comparison (LAG) & product sales vs. historical avg
│   ├── 05_part_to_whole_analysis.sql   # Category revenue share (% of overall sales)
│   ├── 06_data_segmentation.sql        # Cost brackets & VIP / Regular / New customer tiers
│   ├── 07_report_customers.sql         # Reusable view: dw_gold.report_customers
│   └── 08_report_products.sql          # Reusable view: dw_gold.report_products
└── README.md
```

---

## Step-by-Step Guide: How to Approach EDA & Advanced Analytics

Before jumping into complex window functions, work through the dataset in order—each step builds context for the next.

### Quick Mental Model: Dimensions vs. Measures (SQL vs. Power BI)

When reviewing any column in `dw_gold`, ask: *"Does it make sense to sum or average this column?"*

* **Measures (Numeric values to aggregate):** `sales_amount`, `quantity`, `price`, `cost`. (In Power BI, these raw numeric columns act as implicit measures, while saved DAX formulas like `Total Sales = SUM(...)` are explicit measures.)
* **Dimensions (Context to group or slice by):** `country`, `gender`, `category`, `subcategory`, `product_name`, `order_date`, plus numeric IDs/keys (`customer_id`, `customer_key`, `product_key`) that you should not sum.

---

### Part 1: Exploratory Data Analysis (EDA)

#### Step 1 — `01_eda.sql`

The goal of EDA is to learn what data exists, check its boundaries, confirm headline numbers, and spot obvious outliers before making claims. Run these 7 checks in order:

1. **Database Exploration:** Query `INFORMATION_SCHEMA.TABLES` (`dw_gold`, `dw_silver`, `dw_bronze`) and `INFORMATION_SCHEMA.COLUMNS` (`dw_gold.dim_customers`) to inspect objects, column names, and data types.
2. **Dimension Exploration:** Use `SELECT DISTINCT` on `country` and `(category, subcategory, product_name)` to see unique categories and hierarchy depth.
3. **Date Exploration:** Check `MIN()` and `MAX()` on `birthdate`, `create_date`, and `order_date` to establish data timespans and catch odd date ranges early.
4. **Measure Exploration:** Compute core standalone KPIs—`total_sales`, `total_items_sold`, `total_orders` (`COUNT(DISTINCT order_number)`), `avg_price`, `total_products`, `total_customers`, and customers who placed at least one order.
5. **Big Numbers Summary:** Combine headline metrics into one vertical key-value table using `UNION ALL` (`measure_name`, `measure_value`) for a quick snapshot.
6. **Magnitude Analysis:** Compare measures across single dimensions using `GROUP BY` and `ORDER BY DESC`—customers by country/gender, products and average cost by category, total revenue by category/customer, and items sold by country.
7. **Ranking Analysis:** Identify top or bottom performers (e.g., bottom 5 products by total sales using `ORDER BY total_sales ASC LIMIT 5`, or `DENSE_RANK()` when you want to handle ties explicitly).

---

### Part 2: Advanced Data Analytics

Once you know the baseline numbers from EDA, move into trends, benchmarks, contributions, segmentation, and reporting views.

#### Step 2 — Changes Over Time (`02_changes_over_time.sql`)

* **Question answered:** *How are sales, customers, quantity, and active products evolving over time?*
* **What to run:**
  * **Yearly trend** (`YEAR(order_date)`) for macro growth/decline.
  * **Monthly seasonality** (`MONTH(order_date)`) combining all years (1–12) to spot recurring peak months.
  * **Year-Month breakdown** (`YEAR`, `MONTH`) for granular comparison.
  * **Chronological date-truncated trend** (`DATE_FORMAT(order_date, '%Y-%m-01')`) to produce one sortable date column ready for BI line charts.
* **Key filter:** Exclude rows `WHERE order_date IS NOT NULL`.

#### Step 3 — Cumulative Analysis (`03_cumulative_analysis.sql`)

* **Question answered:** *How is revenue accumulating over time, and is the trend moving faster or slower than past periods?*
* **What to run:**
  * Base monthly sales per calendar month (`1`–`12`).
  * Running total and expanding average across calendar months.
  * Chronological Year-to-Date (YTD) running total and average using `PARTITION BY YEAR(order_month)` so the cumulative total resets every January.
* **Important pattern:** Aggregate with `GROUP BY` inside a subquery or CTE **first**, then apply `SUM(...) OVER (ORDER BY ...)` outside. Applying a window function directly to `fact_sales` keeps every line item instead of collapsing rows into one row per month.
* **Note on moving averages:** `AVG(total_sales) OVER (ORDER BY order_month)` produces an expanding average from the first row up to the current row. To convert it to a fixed 3-month rolling average, add `ROWS BETWEEN 2 PRECEDING AND CURRENT ROW` inside `OVER (...)`.

#### Step 4 — Performance Analysis (`04_performance_analysis.sql`)

* **Question answered:** *Is each product doing better or worse than last year and better or worse than its historical average?*
* **How it works:**
  * Build a `yearly_product_sales` CTE aggregating `SUM(sales_amount)` by `(order_year, product_name)`.
  * Use `LAG(current_sales) OVER (PARTITION BY product_name ORDER BY order_year ASC)` for year-over-year comparison (`prev_year_sales`).
  * Use `AVG(current_sales) OVER (PARTITION BY product_name)` for the product's historical yearly benchmark and subtract it (`diff_from_avg`).

#### Step 5 — Part-to-Whole Analysis (`05_part_to_whole_analysis.sql`)

* **Question answered:** *Which categories drive the business?*
* **How it works:**
  * Build a `category_sales` CTE summing `sales_amount` per `category`.
  * Divide each category's total by `SUM(total_sales) OVER ()` and multiply by `100` (`ROUND(..., 2)`) to compute `pct_of_total` alongside raw sales.

#### Step 6 — Data Segmentation (`06_data_segmentation.sql`)

* **Question answered:** *How do products and customers group into meaningful business buckets?*
* **Segments defined:**
  * **Products by Cost Range:** `Below 100`, `100-500`, `500-1000`, `Above 1000` (counting `product_key` per tier). *(Note: SQL `CASE` evaluates top-to-bottom, so exact boundaries `500` and `1000` land in `'100-500'` and `'500-1000'`. Use `>` and `<=` if working with decimal labels.)*
  * **Customers by Spending & Lifespan:** Based on `TIMESTAMPDIFF(MONTH, MIN(order_date), MAX(order_date))` and total spend:
    * **`VIP`:** `>= 12` months lifespan AND `> 5,000` total sales
    * **`Regular`:** `>= 12` months lifespan AND `<= 5,000` total sales
    * **`New`:** `< 12` months lifespan

---

### Part 3: Reusable Gold Reporting Views

Instead of rewriting multi-CTE joins every time you open Power BI or answer an ad-hoc question, consolidate core metrics into reusable views inside `dw_gold`. Both scripts follow the same 3-stage CTE pattern: **`base_query` → `aggregation` → final KPI & segment `SELECT`**.

#### Step 7 — `07_report_customers.sql` (`dw_gold.report_customers`)

* **Grain:** One row per customer (with valid orders).
* **Attributes & Segments:** `age`, `age_group` (`Under 20`, `20-39`, `40-49`, `50 and Above`), `customer_segment` (`VIP`, `Regular`, `New`).
* **Metrics & KPIs:** `last_order_date`, `recency_months`, `total_orders`, `total_sales`, `total_quantity`, `total_products`, `lifespan_months`, `avg_order_value` (AOV), and `avg_monthly_spend`.

#### Step 8 — `08_report_products.sql` (`dw_gold.report_products`)

* **Grain:** One row per sold product.
* **Attributes & Segments:** `category`, `subcategory`, `product_segment` (`High-Performer` > 1,000,000; `Mid-Performer` 100,000–1,000,000; `Low-Performer` < 100,000).
* **Metrics & KPIs:** `last_sale_date`, `recency_months`, `lifespan_months`, `total_orders`, `total_sales`, `total_quantity_sold`, `total_customers`, `avg_order_revenue` (AOR), and `avg_monthly_revenue`.

---

## MySQL vs. SQL Server Cheatsheet (Used in This Repo)

Because many tutorials (including Bara's) use SQL Server (T-SQL), keep these syntax swaps handy when translating analytical queries to MySQL:

| Purpose | SQL Server (T-SQL) | MySQL 8.0+ (This Repo) |
| :--- | :--- | :--- |
| Limit rows | `SELECT TOP 5 ...` | `SELECT ... LIMIT 5` |
| Truncate date to month start | `DATETRUNC(month, order_date)` | `DATE_FORMAT(order_date, '%Y-%m-01')` |
| Date difference (months/years) | `DATEDIFF(month, start_dt, end_dt)` | `TIMESTAMPDIFF(MONTH, start_dt, end_dt)` |
| Current date | `GETDATE()` | `CURDATE()` |
| Recreate a view | `DROP VIEW ...; CREATE VIEW ...` | `CREATE OR REPLACE VIEW ...` |

---

## Common Gotchas to Remember Next Time

* **Always add `USE dw_gold;` at the top** of analytical scripts so they run cleanly without relying on a pre-selected default schema in Workbench.
* **Guard against division by zero** in reporting KPIs using `CASE WHEN total_orders = 0 THEN 0 ...` and `CASE WHEN lifespan_months = 0 THEN total_sales ...` (a customer who only ordered once has a lifespan of `0` months).
* **Remember view dependencies:** If a dimension view in `dw_gold` is renamed or dropped (like switching `dim_product` to `dim_products`), dependent views like `fact_sales` will raise `Error Code: 1356` until recreated with the updated name.
* **Write explicit `GROUP BY` columns:** Include non-aggregated source columns (`c.first_name, c.last_name`) rather than relying only on aliases so queries stay compatible with strict SQL modes (`ONLY_FULL_GROUP_BY`).

---

## How to Run This Project Locally

1. **Prerequisite:** Clone and execute **[sql-data-warehouse-project](https://github.com/hariomyadav-git/sql-data-warehouse-project)** first so `dw_gold.fact_sales`, `dw_gold.dim_customers`, and `dw_gold.dim_products` exist and pass quality checks.
2. **Clone this repository** and open the SQL files in MySQL Workbench (MySQL 8.0+).
3. **Run scripts in numerical order:**
   * `scripts/01_eda.sql` through `scripts/06_data_segmentation.sql` (read-only exploration and analysis).
   * `scripts/07_report_customers.sql` and `scripts/08_report_products.sql` (creates `dw_gold.report_customers` and `dw_gold.report_products`).
4. **Query or connect BI tools** directly to the reporting views:

   ```sql
   SELECT * FROM dw_gold.report_customers LIMIT 10;
   SELECT * FROM dw_gold.report_products LIMIT 10;
   ```

---

## Companion Repository

* **Part 1 — Data Warehouse (ETL, Bronze/Silver/Gold, Quality Tests):** [sql-data-warehouse-project](https://github.com/hariomyadav-git/sql-data-warehouse-project)
