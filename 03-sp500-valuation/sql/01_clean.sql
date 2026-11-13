-- 01_clean.sql
-- Tidy monthly S&P 500 table with valuation ratios.
-- The source file carries zero placeholders for months where dividends, earnings and CPI are not yet
-- published (after June 2023) and for the first years of the 10-year smoothed P/E (PE10). Those rows
-- are excluded rather than treated as real zeros.

DROP TABLE IF EXISTS sp500;

CREATE TABLE sp500 AS
SELECT
    Date                                   AS month,
    CAST(substr(Date, 1, 4) AS INTEGER)    AS year,
    SP500                                  AS price,
    Dividend                               AS dividend_annual,
    Earnings                               AS earnings_annual,
    Consumer_Price_Index                   AS cpi,
    Real_Price                             AS real_price,
    Real_Dividend                          AS real_dividend,
    PE10                                   AS cape,                  -- price / 10-year average real earnings
    ROUND(100.0 * Dividend / SP500, 3)     AS dividend_yield_pct,
    ROUND(SP500 / Dividend, 2)             AS price_dividend_ratio
FROM sp500_raw
WHERE Dividend > 0
  AND Consumer_Price_Index > 0
  AND Real_Price > 0
  AND PE10 > 0;
