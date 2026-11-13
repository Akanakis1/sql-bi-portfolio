-- 01_clean.sql
-- Keep only real product sales. The raw file also contains:
--   * cancellations (invoice numbers starting with C, negative quantities),
--   * non-product lines (postage, bank charges, manual adjustments, Amazon fees),
--   * lines with a price of 0 (stock write-offs and give-aways).
-- Real product codes start with five digits (for example 85048 or 79323P).

DROP TABLE IF EXISTS sales;

CREATE TABLE sales AS
SELECT
    invoice,
    stock_code,
    description,
    quantity,
    price,
    ROUND(quantity * price, 2)     AS revenue,
    invoice_date,
    substr(invoice_date, 1, 7)     AS month,        -- 'YYYY-MM'
    customer_id,
    country
FROM online_retail_raw
WHERE invoice NOT LIKE 'C%'
  AND quantity > 0
  AND price > 0
  AND stock_code GLOB '[0-9][0-9][0-9][0-9][0-9]*';

CREATE INDEX idx_sales_product_month ON sales (stock_code, month);
