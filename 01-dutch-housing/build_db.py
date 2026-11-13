"""Load the raw CSVs into SQLite, run the SQL files in order and export CSVs for Tableau.

Usage:  python fetch_data.py   (once, downloads the data)
        python build_db.py     (builds housing.db and data/export/*.csv)
Standard library only (window functions need SQLite 3.25+, which Python 3.8+ ships).
"""
import csv
import glob
import os
import sqlite3

HERE = os.path.dirname(os.path.abspath(__file__))
DB = os.path.join(HERE, "housing.db")
EXPORTS = {
    "real_prices": "monthly_real_prices.csv",
    "annual_summary": "annual_summary.csv",
    "drawdown": "drawdown.csv",
}


def load_csv(con, table, path):
    with open(path, newline="", encoding="utf-8") as f:
        reader = csv.reader(f)
        header = next(reader)
        con.execute(f"DROP TABLE IF EXISTS {table}")
        cols = ", ".join(f"{c} TEXT" if c == "Perioden" else f"{c} NUMERIC" for c in header)
        con.execute(f"CREATE TABLE {table} ({cols})")
        marks = ", ".join("?" * len(header))
        con.executemany(
            f"INSERT INTO {table} VALUES ({marks})",
            ([None if v == "" else v for v in row] for row in reader),
        )


def main():
    con = sqlite3.connect(DB)
    load_csv(con, "house_prices_raw", os.path.join(HERE, "data", "raw", "house_prices_raw.csv"))
    load_csv(con, "hicp_raw", os.path.join(HERE, "data", "raw", "hicp_raw.csv"))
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
