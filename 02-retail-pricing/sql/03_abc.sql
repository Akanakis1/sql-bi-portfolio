-- 03_abc.sql
-- ABC (Pareto) classification of products by revenue.
-- A = products that together make the first 80% of revenue, B = the next 15%, C = the last 5%.
-- A running total over products sorted by revenue (SUM() OVER) gives each product's cumulative share.

DROP TABLE IF EXISTS product_abc;

CREATE TABLE product_abc AS
WITH p AS (
    SELECT
        stock_code,
        MAX(description)                AS description,
        ROUND(SUM(revenue), 0)          AS revenue,
        SUM(quantity)                   AS units,
        ROUND(SUM(revenue) / SUM(quantity), 3) AS avg_unit_price
    FROM sales
    GROUP BY stock_code
),
ranked AS (
    SELECT
        p.*,
        RANK() OVER (ORDER BY revenue DESC)                                                    AS revenue_rank,
        SUM(revenue) OVER (ORDER BY revenue DESC, stock_code ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_revenue,
        SUM(revenue) OVER ()                                                                   AS total_revenue
    FROM p
)
SELECT
    stock_code,
    description,
    revenue,
    units,
    avg_unit_price,
    revenue_rank,
    ROUND(100.0 * cumulative_revenue / total_revenue, 2) AS cumulative_share_pct,
    CASE
        WHEN 100.0 * (cumulative_revenue - revenue) / total_revenue < 80 THEN 'A'
        WHEN 100.0 * (cumulative_revenue - revenue) / total_revenue < 95 THEN 'B'
        ELSE 'C'
    END AS abc_class
FROM ranked
ORDER BY revenue_rank;

DROP TABLE IF EXISTS abc_summary;

CREATE TABLE abc_summary AS
SELECT
    abc_class,
    COUNT(*)                                                         AS products,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM product_abc), 1)  AS share_of_products_pct,
    ROUND(SUM(revenue), 0)                                           AS revenue,
    ROUND(100.0 * SUM(revenue) / (SELECT SUM(revenue) FROM product_abc), 1) AS share_of_revenue_pct
FROM product_abc
GROUP BY abc_class
ORDER BY abc_class;
