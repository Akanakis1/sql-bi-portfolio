-- 03_cycles.sql
-- How far below its previous peak is the real house price index each month?
-- Running maximum with a window function, then drawdown = distance below that peak.

DROP TABLE IF EXISTS drawdown;

CREATE TABLE drawdown AS
WITH peaks AS (
    SELECT
        month,
        real_idx_2015,
        MAX(real_idx_2015) OVER (ORDER BY month ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_peak
    FROM real_prices
)
SELECT
    month,
    real_idx_2015,
    running_peak,
    ROUND(100.0 * (real_idx_2015 / running_peak - 1), 2) AS drawdown_pct
FROM peaks
ORDER BY month;

-- Annual summary: average real index, change vs the previous year (LAG), and the worst drawdown of the year.
DROP TABLE IF EXISTS annual_summary;

CREATE TABLE annual_summary AS
WITH yearly AS (
    SELECT
        year,
        ROUND(AVG(real_idx_2015), 2)        AS avg_real_idx,
        ROUND(AVG(nominal_idx_2015), 2)     AS avg_nominal_idx,
        SUM(homes_sold)                     AS homes_sold,
        ROUND(AVG(avg_sale_price_eur), 0)   AS avg_sale_price_eur
    FROM real_prices
    GROUP BY year
)
SELECT
    y.*,
    ROUND(100.0 * (y.avg_real_idx / LAG(y.avg_real_idx) OVER (ORDER BY y.year) - 1), 2) AS real_change_vs_prev_year_pct,
    (SELECT MIN(d.drawdown_pct) FROM drawdown AS d WHERE CAST(substr(d.month, 1, 4) AS INTEGER) = y.year) AS worst_drawdown_pct
FROM yearly AS y
ORDER BY y.year;
