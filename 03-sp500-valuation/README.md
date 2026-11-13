# S&P 500: valuation and later 10-year returns (SQL + Tableau Public)

A small portfolio project that asks one question with SQL: **when the US stock market was expensive, were the following ten years worse for investors?** It is the same question as my MSc thesis (return predictability from price-dividend and price-earnings ratios), asked here with descriptive SQL instead of econometric tests.

## Data (public, no login)

`fetch_data.py` downloads the monthly S&P 500 dataset from github.com/datasets/s-and-p-500, which republishes Robert Shiller's long-run data (price, dividends, earnings, CPI, real price, 10-year smoothed P/E called CAPE). Licence of the republished dataset: ODC PDDL.

The file contains zero placeholders after June 2023 and in the earliest years of CAPE. `sql/01_clean.sql` leaves those rows out, so the analysed period is **January 1881 to June 2023**.

## What the SQL does

| File | Technique | Result tables |
|---|---|---|
| `sql/01_clean.sql` | Filtering placeholder zeros, dividend yield and price/dividend ratio | `sp500` |
| `sql/02_forward_returns.sql` | `LEAD` over 120 months for the 10-year-ahead real return, `NTILE(5)` valuation groups, Pearson correlation built from aggregates (SQLite has no `CORR`) | `forward_returns`, `cape_quintiles`, `valuation_correlation` |
| `sql/03_drawdowns.sql` | Running maximum with `MAX() OVER`, drawdown from the previous high, decade summary with joins and conditional aggregation | `drawdown`, `decade_summary` |

## Findings (computed by the queries)

Average annualised real **price** return over the following 10 years, by valuation (CAPE) group, 1,590 monthly observations:

| CAPE group | CAPE range | Avg 10-year real price return |
|---|---|---|
| 1 (cheapest) | 4.8 to 11.1 | 5.55% per year |
| 2 | 11.1 to 14.4 | 1.94% |
| 3 | 14.4 to 17.3 | 2.09% |
| 4 | 17.3 to 21.0 | 1.79% |
| 5 (most expensive) | 21.0 to 44.2 | 0.16% |

- The cheapest group had the best average later return and the most expensive group the worst, but the middle groups are close together.
- Correlation between log CAPE and the later 10-year real price return: **-0.354**. For log price/dividend it is **-0.114**, a much weaker link.
- The deepest drop in the real S&P 500 price was **-80.6% (June 1932)** from the 1929 high.

## How to run

```
python fetch_data.py      # downloads the dataset to data/raw/
python build_db.py        # builds sp500.db and writes data/export/*.csv
```

Python 3.11 or newer recommended (the SQL uses window functions and the math functions `POWER` and `LN`). No packages to install.

## Tableau Public dashboard

Data sources in `data/export/`: `monthly_forward_returns.csv`, `cape_quintiles.csv`, `drawdown.csv`, `decade_summary.csv`. Suggested views: a bar chart of average later return by CAPE group, a drawdown line chart, and a decade table.

Dashboard: *link to be added after publishing on Tableau Public.*

## Limits

- Returns are **price returns only**. Dividends are left out, so total returns are higher than shown.
- Consecutive monthly 10-year windows overlap by 119 months, so the observations are not independent. The correlations are descriptive and do not carry the statistical weight of tests such as those in a thesis.
- The decade table's "worst drawdown" is measured from the all-time previous high, so a deep drop that started in one decade also shows up in the next.
- This is a descriptive look at history, not a forecast and not investment advice.
