-- 04_price_volume.sql
-- When a product's average price changed from one month to the next, did its sales volume move differently
-- from the rest of the range in that same month?
-- Steps: product-month table, LAG to the previous month, log change in units, then subtract the average
-- log change of ALL products in that month (PARTITION BY month) so that seasonality (for example the
-- Christmas peak) does not drive the result. The final table groups the price changes into buckets.
-- This is descriptive. It does not prove price elasticity: products are not changed at random, and
-- stock-outs, promotions and mix shifts are not controlled for.

DROP TABLE IF EXISTS price_volume_bucket;

CREATE TABLE price_volume_bucket AS
WITH pm AS (
    SELECT
        stock_code,
        month,
        SUM(quantity)                  AS units,
        SUM(revenue) / SUM(quantity)   AS avg_price
    FROM sales
    WHERE month < '2011-12'                       -- skip the partial last month
    GROUP BY stock_code, month
    HAVING SUM(quantity) >= 20                    -- ignore very thin product-months
),
chg AS (
    SELECT
        stock_code,
        month,
        units,
        avg_price,
        LAG(month)     OVER (PARTITION BY stock_code ORDER BY month) AS prev_month,
        LAG(units)     OVER (PARTITION BY stock_code ORDER BY month) AS prev_units,
        LAG(avg_price) OVER (PARTITION BY stock_code ORDER BY month) AS prev_price
    FROM pm
),
paired AS (
    SELECT
        stock_code,
        month,
        100.0 * (avg_price / prev_price - 1)  AS price_chg_pct,
        100.0 * LN(1.0 * units / prev_units)  AS log_units_chg
    FROM chg
    WHERE prev_month IS NOT NULL
      AND date(month || '-01', '-1 month') = prev_month || '-01'   -- consecutive months only
),
adjusted AS (
    SELECT
        stock_code,
        month,
        price_chg_pct,
        log_units_chg - AVG(log_units_chg) OVER (PARTITION BY month) AS excess_units_chg
    FROM paired
)
SELECT
    CASE
        WHEN price_chg_pct <= -10 THEN '1: price down 10% or more'
        WHEN price_chg_pct <  -2  THEN '2: price down 2% to 10%'
        WHEN price_chg_pct <=  2  THEN '3: price within 2%'
        WHEN price_chg_pct <  10  THEN '4: price up 2% to 10%'
        ELSE                           '5: price up 10% or more'
    END                                          AS price_change_bucket,
    COUNT(*)                                     AS product_months,
    ROUND(AVG(price_chg_pct), 1)                 AS avg_price_change_pct,
    ROUND(AVG(excess_units_chg), 1)              AS avg_excess_units_change_pct
FROM adjusted
GROUP BY price_change_bucket
ORDER BY price_change_bucket;
