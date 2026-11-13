-- 02_real_prices.sql
-- Nominal vs real (inflation-adjusted) house prices.
-- Both indices come with different base years, so each is rebased to January 2015 = 100
-- before dividing. A scalar subquery picks the base value.

DROP TABLE IF EXISTS real_prices;

CREATE TABLE real_prices AS
WITH base AS (
    SELECT
        (SELECT house_price_index_2020 FROM monthly WHERE month = '2015-01-01') AS hpi_base,
        (SELECT hicp_nl_2025           FROM monthly WHERE month = '2015-01-01') AS hicp_base
),
rebased AS (
    SELECT
        m.month,
        m.year,
        m.homes_sold,
        m.avg_sale_price_eur,
        100.0 * m.house_price_index_2020 / b.hpi_base  AS nominal_idx_2015,
        100.0 * m.hicp_nl_2025           / b.hicp_base AS prices_idx_2015
    FROM monthly AS m CROSS JOIN base AS b
)
SELECT
    month,
    year,
    homes_sold,
    avg_sale_price_eur,
    ROUND(nominal_idx_2015, 2)                           AS nominal_idx_2015,
    ROUND(prices_idx_2015, 2)                            AS consumer_prices_idx_2015,
    ROUND(100.0 * nominal_idx_2015 / prices_idx_2015, 2) AS real_idx_2015,
    -- year-on-year change in %, nominal and real, using LAG over 12 months
    ROUND(100.0 * (nominal_idx_2015 / LAG(nominal_idx_2015, 12) OVER (ORDER BY month) - 1), 2) AS nominal_yoy_pct,
    ROUND(100.0 * ((nominal_idx_2015 / prices_idx_2015)
                 / (LAG(nominal_idx_2015, 12) OVER (ORDER BY month)
                  / LAG(prices_idx_2015, 12)  OVER (ORDER BY month)) - 1), 2)                   AS real_yoy_pct,
    -- 12-month moving average of transactions (window frame of 12 rows)
    ROUND(AVG(homes_sold) OVER (ORDER BY month ROWS BETWEEN 11 PRECEDING AND CURRENT ROW), 0)   AS homes_sold_12m_avg
FROM rebased
ORDER BY month;
