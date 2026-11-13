-- 05_price_range.sql
-- For the 20 biggest products by revenue: lowest, highest and average selling price over the two years,
-- and how many different prices were charged. A wide range for the same code points to price changes,
-- bulk discounts or different customer types, and is a place to look before drawing conclusions.

DROP TABLE IF EXISTS top_products_price_range;

CREATE TABLE top_products_price_range AS
WITH top AS (
    SELECT stock_code
    FROM sales
    GROUP BY stock_code
    ORDER BY SUM(revenue) DESC
    LIMIT 20
)
SELECT
    s.stock_code,
    MAX(s.description)                            AS description,
    ROUND(SUM(s.revenue), 0)                      AS revenue,
    MIN(s.price)                                  AS min_price,
    MAX(s.price)                                  AS max_price,
    ROUND(SUM(s.revenue) / SUM(s.quantity), 3)    AS avg_price,
    COUNT(DISTINCT s.price)                       AS distinct_prices,
    ROUND(100.0 * (MAX(s.price) / MIN(s.price) - 1), 0) AS max_vs_min_pct
FROM sales AS s
JOIN top USING (stock_code)
GROUP BY s.stock_code
ORDER BY revenue DESC;
