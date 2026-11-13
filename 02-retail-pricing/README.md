# Retail pricing and product mix: two years of invoices (SQL + Tableau Public)

A small portfolio project that looks at a UK online gift retailer's sales with SQL: **which products carry the revenue, how revenue moves by month, and what happens to volume when a product's average price changes.**

## Data (public, no login)

UCI Machine Learning Repository, "Online Retail II" (dataset 502), licence CC BY 4.0. About 1.07 million invoice lines from December 2009 to 9 December 2011, with product code, description, quantity, invoice date, unit price, customer and country. There is **no cost data**, so this is a pricing and mix analysis, not a margin analysis.

`fetch_data.py` downloads the Excel file (about 45 MB) and converts it to CSV with the standard library (about one minute). The raw CSV is about 95 MB and is not committed to git.

## What the SQL does

| File | Technique | Result tables |
|---|---|---|
| `sql/01_clean.sql` | Removing cancellations, non-product lines (postage, fees, adjustments), zero prices; `GLOB` pattern for valid product codes | `sales` |
| `sql/02_monthly.sql` | `GROUP BY`, `COUNT(DISTINCT)`, `LAG` for month-on-month growth, 3-month moving average | `monthly` |
| `sql/03_abc.sql` | Pareto/ABC classification with a running total (`SUM() OVER`), `RANK`, `CASE` | `product_abc`, `abc_summary` |
| `sql/04_price_volume.sql` | `LAG` by product, consecutive-month check, log changes, `AVG() OVER (PARTITION BY month)` to remove the monthly pattern, bucketing | `price_volume_bucket` |
| `sql/05_price_range.sql` | CTE for the top 20 products, min/max/average price and number of distinct prices | `top_products_price_range` |

## Findings (computed by the queries)

After cleaning, 1,036,877 lines and about GBP 20.1 million of revenue remain.

- **Revenue is concentrated.** 1,036 products (21% of the 4,878 sold) make 80% of revenue (class A). The 2,564 products in class C (53% of the range) make 5%.
- **Seasonality is strong.** Revenue in November 2011 was GBP 1.46 million, +31.7% on the month; January 2011 fell 43.4% after the December peak. December 2011 holds only nine days of data and is flagged as a partial month.
- **The best seller by revenue** is the Regency Cakestand 3 Tier (about GBP 344,600, 1.7% of revenue). Its selling price ranges from GBP 4.00 to GBP 32.04 across 13 different prices, which points to very different order types (single pieces and bulk).
- **Price and volume move in opposite directions** (monthly product data, 2,000 or more observations per bucket, excess of the monthly average):

| Product's price change vs previous month | Product-months | Average volume change vs all products that month |
|---|---|---|
| down 10% or more | 4,253 | +73.7% |
| down 2% to 10% | 6,445 | +26.6% |
| within 2% | 7,777 | +0.9% |
| up 2% to 10% | 6,800 | -22.6% |
| up 10% or more | 5,212 | -64.7% |

**Do not read this as price elasticity.** The product's *average* price per month falls when large wholesale orders (sold at lower unit prices) make up a bigger share of its sales, so part of the pattern is order mix, not customers reacting to a price change. The method does not separate those two effects.

## How to run

```
python fetch_data.py      # downloads and converts the data (about one minute, about 95 MB)
python build_db.py        # builds retail.db and writes data/export/*.csv
```

Python 3.11 or newer recommended (window functions and the math function `LN`). No packages to install.

## Tableau Public dashboard

Data sources in `data/export/`: `monthly_revenue.csv`, `product_abc.csv`, `abc_summary.csv`, `price_volume_buckets.csv`, `top_products_price_range.csv`. Suggested views: monthly revenue with the 3-month average, a Pareto chart from `product_abc.csv` (cumulative share by rank), and the price-change buckets as a bar chart.

Dashboard: *link to be added after publishing on Tableau Public.*

## Limits

- No cost data: revenue and price only, no margin.
- The price-volume table is descriptive and mixes order types, as explained above.
- Product-months with fewer than 20 units, and the partial month of December 2011, are left out of the price-volume analysis.
- One retailer over two years, so the results describe this dataset only.
