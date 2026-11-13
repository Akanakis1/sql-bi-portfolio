-- 03_drawdowns.sql
-- How far below its previous high was the real S&P 500 price in each month, and how did each decade look?

DROP TABLE IF EXISTS drawdown;

CREATE TABLE drawdown AS
WITH peaks AS (
    SELECT
        month, year, real_price,
        MAX(real_price) OVER (ORDER BY month ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_peak
    FROM sp500
)
SELECT
    month, year, real_price, running_peak,
    ROUND(100.0 * (real_price / running_peak - 1), 2) AS drawdown_pct
FROM peaks
ORDER BY month;

-- Decade summary: real price change over the decade, average dividend yield, average CAPE, worst drawdown.
DROP TABLE IF EXISTS decade_summary;

CREATE TABLE decade_summary AS
SELECT
    (s.year / 10) * 10                                              AS decade,
    COUNT(*)                                                        AS months,
    ROUND(AVG(s.dividend_yield_pct), 2)                             AS avg_dividend_yield_pct,
    ROUND(AVG(s.cape), 1)                                           AS avg_cape,
    ROUND(100.0 * (MAX(CASE WHEN s.month = d.last_month  THEN s.real_price END)
                 / MAX(CASE WHEN s.month = d.first_month THEN s.real_price END) - 1), 1)
                                                                    AS real_price_change_pct,
    ROUND(MIN(dd.drawdown_pct), 1)                                  AS worst_drawdown_pct
FROM sp500 AS s
JOIN (
    SELECT (year / 10) * 10 AS decade, MIN(month) AS first_month, MAX(month) AS last_month
    FROM sp500
    GROUP BY (year / 10) * 10
) AS d ON d.decade = (s.year / 10) * 10
JOIN drawdown AS dd ON dd.month = s.month
GROUP BY (s.year / 10) * 10
ORDER BY decade;
