# Dutch house prices: nominal vs real (SQL + Tableau Public)

A small portfolio project that answers one question with SQL: **how did Dutch house prices move once inflation is taken out, and how deep was the fall after the 2008 peak?**

The SQL runs in SQLite (standard library only, no server). The results are exported as CSV files and visualised in Tableau Public.

## Data (public, no login)

Source: Statistics Netherlands (CBS) Open Data, licence CC BY 4.0.

| Table | Content | Used columns |
|---|---|---|
| 85773NED | Existing owner-occupied homes: price index (2020 = 100), homes sold, average sale price, monthly from 1995 | index, sales, average price |
| 86146NED | Harmonised consumer prices (HICP, 2025 = 100), Netherlands, monthly from 1996 | Netherlands HICP |

`fetch_data.py` downloads both tables through the CBS OData API into `data/raw/`.

## What the SQL does

| File | Technique | Result table |
|---|---|---|
| `sql/01_clean.sql` | Date parsing from CBS period codes, `JOIN` on month, filtering out the yearly and quarterly rows that CBS ships in the same table | `monthly` |
| `sql/02_real_prices.sql` | CTEs, scalar subqueries, `CROSS JOIN` to rebase two indices to January 2015 = 100, `LAG` for 12-month change, a 12-row moving average (window frame) | `real_prices` |
| `sql/03_cycles.sql` | Running maximum with `MAX() OVER`, drawdown from the previous peak, yearly `GROUP BY` summary with `LAG` | `drawdown`, `annual_summary` |

## Findings (computed by the queries, data up to September 2026)

- Real prices (inflation-adjusted) fell by **28.1% from their January 2008 peak to the low in June 2013**. In nominal terms the index fell 20.6% from its August 2008 peak to the same month, which is why the real view matters.
- The real index set a new high in **January 2026** (162.9, January 2015 = 100).
- In the latest month in the data (September 2026) nominal prices were up 2.9% year on year, and real prices were down 0.1%.

## How to run

```
python fetch_data.py      # downloads the CBS tables to data/raw/
python build_db.py        # builds housing.db and writes data/export/*.csv
```

Python 3.8 or newer. No packages to install.

## Tableau Public dashboard

The CSV files in `data/export/` are the data source:

- `monthly_real_prices.csv`: nominal vs real index, year-on-year changes, 12-month average of sales
- `drawdown.csv`: real index, running peak and drawdown in %
- `annual_summary.csv`: yearly averages and change vs the previous year

Dashboard: *link to be added after publishing on Tableau Public.*

## Limits

- This is an index-based view for the Netherlands as a whole. It does not model regional differences or predict prices.
- CBS publishes the house price index on a 2020 base and the HICP on a 2025 base; both are rebased to January 2015 in SQL, and the choice of base month does not change the shape of the real series.
- Real prices are computed by dividing the house price index by the HICP, not by a housing-specific deflator.
