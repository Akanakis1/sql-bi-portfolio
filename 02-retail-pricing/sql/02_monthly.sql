-- 02_monthly.sql
-- Monthly revenue, orders and average order value, with month-on-month growth (LAG)
-- and a 3-month moving average (window frame).
-- December 2011 holds only the first days of the month (data ends 9 Dec 2011), so it is flagged.

DROP TABLE IF EXISTS monthly;

CREATE TABLE monthly AS
WITH m AS (
    SELECT
        month,
        ROUND(SUM(revenue), 0)              AS revenue,
        COUNT(DISTINCT invoice)             AS orders,
        SUM(quantity)                       AS units,
        COUNT(DISTINCT stock_code)          AS products_sold
    FROM sales
    GROUP BY month
)
SELECT
    month,
    revenue,
    orders,
    units,
    products_sold,
    ROUND(1.0 * revenue / orders, 2)                                                    AS avg_order_value,
    ROUND(1.0 * revenue / units, 3)                                                     AS avg_unit_price,
    ROUND(100.0 * (revenue / LAG(revenue) OVER (ORDER BY month) - 1), 1)                AS revenue_mom_pct,
    ROUND(AVG(revenue) OVER (ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 0) AS revenue_3m_avg,
    CASE WHEN month = '2011-12' THEN 'partial month' ELSE 'full month' END              AS month_flag
FROM m
ORDER BY month;
