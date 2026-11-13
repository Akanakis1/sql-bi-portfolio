"""Load the raw CSV into SQLite, run the SQL files in order and export CSVs for Tableau.

Usage:  python fetch_data.py   (once, downloads the data)
        python build_db.py     (builds sp500.db and data/export/*.csv)
Standard library only (window functions need SQLite 3.25+, POWER/LN need math functions, SQLite 3.35+;
current Python 3.11+ builds include both).
"""
import csv
import glob
import os
import re
import sqlite3

HERE = os.path.dirname(os.path.abspath(__file__))
DB = os.path.join(HERE, "sp500.db")
EXPORTS = {
    "forward_returns": "monthly_forward_returns.csv",
    "cape_quintiles": "cape_quintiles.csv",
    "valuation_correlation": "valuation_correlation.csv",
    "drawdown": "drawdown.csv",
    "decade_summary": "decade_summary.csv",
}


def load_csv(con, table, path):
    with open(path, newline="", encoding="utf-8") as f:
        reader = csv.reader(f)
        header = [re.sub(r"\W+", "_", h).strip("_") for h in next(reader)]
        con.execute(f"DROP TABLE IF EXISTS {table}")
        cols = ", ".join(f"{c} TEXT" if c == "Date" else f"{c} NUMERIC" for c in header)
        con.execute(f"CREATE TABLE {table} ({cols})")
        marks = ", ".join("?" * len(header))
        con.executemany(
            f"INSERT INTO {table} VALUES ({marks})",
            ([None if v == "" else v for v in row] for row in reader),
        )


def main():
    con = sqlite3.connect(DB)
    load_csv(con, "sp500_raw", os.path.join(HERE, "data", "raw", "sp500_raw.csv"))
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
