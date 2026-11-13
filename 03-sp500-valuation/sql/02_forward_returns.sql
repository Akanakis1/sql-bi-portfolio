-- 02_forward_returns.sql
-- Do high valuations go with lower later returns?
-- For each month: the annualised REAL PRICE return over the following 10 years (LEAD over 120 months),
-- then months are sorted into five groups (NTILE) by valuation and the groups are compared.
-- Price return only: dividends are not added, so the numbers understate total return.

DROP TABLE IF EXISTS forward_returns;

CREATE TABLE forward_returns AS
SELECT
    month,
    year,
    cape,
    price_dividend_ratio,
    dividend_yield_pct,
    real_price,
    LEAD(real_price, 120) OVER (ORDER BY month)                                    AS real_price_10y_later,
    ROUND(100.0 * (POWER(LEAD(real_price, 120) OVER (ORDER BY month) / real_price, 1.0 / 10) - 1), 2)
                                                                                    AS fwd_10y_real_ann_pct
FROM sp500
ORDER BY month;

-- Five valuation groups by CAPE (1 = cheapest, 5 = most expensive), only months with a known 10-year outcome.
DROP TABLE IF EXISTS cape_quintiles;

CREATE TABLE cape_quintiles AS
WITH ranked AS (
    SELECT
        month, cape, fwd_10y_real_ann_pct,
        NTILE(5) OVER (ORDER BY cape) AS cape_quintile
    FROM forward_returns
    WHERE fwd_10y_real_ann_pct IS NOT NULL
)
SELECT
    cape_quintile,
    COUNT(*)                              AS months,
    ROUND(MIN(cape), 1)                   AS cape_min,
    ROUND(MAX(cape), 1)                   AS cape_max,
    ROUND(AVG(fwd_10y_real_ann_pct), 2)   AS avg_fwd_10y_real_ann_pct,
    ROUND(MIN(fwd_10y_real_ann_pct), 2)   AS worst_fwd_10y_real_ann_pct,
    ROUND(MAX(fwd_10y_real_ann_pct), 2)   AS best_fwd_10y_real_ann_pct
FROM ranked
GROUP BY cape_quintile
ORDER BY cape_quintile;

-- Pearson correlation between log valuation and the 10-year outcome, from aggregates
-- (SQLite has no built-in CORR). A negative value means: the higher the valuation, the lower the later return.
-- Monthly windows overlap by 119 months, so the observations are not independent and the figure is descriptive only.
DROP TABLE IF EXISTS valuation_correlation;

CREATE TABLE valuation_correlation AS
WITH x AS (
    SELECT LN(price_dividend_ratio) AS pd, LN(cape) AS ca, fwd_10y_real_ann_pct AS r
    FROM forward_returns
    WHERE fwd_10y_real_ann_pct IS NOT NULL
)
SELECT
    COUNT(*) AS months,
    ROUND((COUNT(*) * SUM(pd * r) - SUM(pd) * SUM(r))
        / SQRT((COUNT(*) * SUM(pd * pd) - SUM(pd) * SUM(pd)) * (COUNT(*) * SUM(r * r) - SUM(r) * SUM(r))), 3)
        AS corr_log_pd_vs_fwd_10y_real_return,
    ROUND((COUNT(*) * SUM(ca * r) - SUM(ca) * SUM(r))
        / SQRT((COUNT(*) * SUM(ca * ca) - SUM(ca) * SUM(ca)) * (COUNT(*) * SUM(r * r) - SUM(r) * SUM(r))), 3)
        AS corr_log_cape_vs_fwd_10y_real_return
FROM x;
