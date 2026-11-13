"""Load the raw CSV into SQLite, run the SQL files in order and export CSVs for Tableau.

Usage:  python fetch_data.py   (once, downloads and converts the data, about one minute)
        python build_db.py     (builds retail.db and data/export/*.csv)
Standard library only (window functions need SQLite 3.25+, LN needs the SQLite math functions, 3.35+;
current Python 3.11+ builds include both).
"""
import csv
import glob
import os
import sqlite3

HERE = os.path.dirname(os.path.abspath(__file__))
DB = os.path.join(HERE, "retail.db")
EXPORTS = {
    "monthly": "monthly_revenue.csv",
    "product_abc": "product_abc.csv",
    "abc_summary": "abc_summary.csv",
    "price_volume_bucket": "price_volume_buckets.csv",
    "top_products_price_range": "top_products_price_range.csv",
}


def load_raw(con):
    con.execute("DROP TABLE IF EXISTS online_retail_raw")
    con.execute(
        "CREATE TABLE online_retail_raw (invoice TEXT, stock_code TEXT, description TEXT, quantity INTEGER, "
        "invoice_date TEXT, price REAL, customer_id TEXT, country TEXT)"
    )
    path = os.path.join(HERE, "data", "raw", "online_retail_ii.csv")
    with open(path, newline="", encoding="utf-8") as f:
        reader = csv.reader(f)
        next(reader)
        con.executemany(
            "INSERT INTO online_retail_raw VALUES (?,?,?,?,?,?,?,?)",
            ([None if v == "" else v for v in row] for row in reader),
        )


def main():
    con = sqlite3.connect(DB)
    load_raw(con)
    for sql_file in sorted(glob.glob(os.path.join(HERE, "sql", "*.sql"))):
        with open(sql_file, encoding="utf-8") as f:
            con.executescript(f.read())
        print("ran", os.path.basename(sql_file))
    out_dir = os.path.join(HERE, "data", "export")
    os.makedirs(out_dir, exist_ok=True)
    for table, filename in EXPORTS.items():
        cur = con.execute(f"SELECT * FROM {table}")
        cols = [d[0] for d in cur.description]
        with open(os.path.join(out_dir, filename), "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(cols)
            w.writerows(cur.fetchall())
        print(f"exported {table} -> data/export/{filename}")
    con.commit()
    con.close()


if __name__ == "__main__":
    main()
