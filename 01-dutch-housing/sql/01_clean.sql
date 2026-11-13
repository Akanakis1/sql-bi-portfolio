-- 01_clean.sql
-- Turn the two raw CBS tables into one tidy monthly table.
-- CBS encodes months as 1995MM01; the month is cut out and rebuilt as an ISO date.

DROP TABLE IF EXISTS monthly;

CREATE TABLE monthly AS
SELECT
    date(substr(h.Perioden, 1, 4) || '-' || substr(h.Perioden, 7, 2) || '-01') AS month,
    CAST(substr(h.Perioden, 1, 4) AS INTEGER)                                  AS year,
    h.PrijsindexVerkoopprijzen_1   AS house_price_index_2020,   -- 2020 = 100
    h.VerkochteWoningen_4          AS homes_sold,
    h.GemiddeldeVerkoopprijs_7     AS avg_sale_price_eur,
    c.NederlandHICP_1              AS hicp_nl_2025                -- 2025 = 100
FROM house_prices_raw AS h
JOIN hicp_raw         AS c
  ON c.Perioden = h.Perioden           -- same month key in both tables
WHERE h.Perioden LIKE '____MM__'          -- keep monthly rows only; CBS also ships yearly (JJ) and quarterly (KW) rows
  AND h.PrijsindexVerkoopprijzen_1 IS NOT NULL
  AND c.NederlandHICP_1 IS NOT NULL;
