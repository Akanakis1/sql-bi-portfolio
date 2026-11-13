"""Download two public CBS (Statistics Netherlands) Open Data tables to data/raw/ as CSV.

  85773NED  Bestaande koopwoningen; verkoopprijzen prijsindex 2020=100 (monthly, 1995 onwards)
  86146NED  Consumentenprijzen; HICP 2025=100, Nederland en Europa (monthly, 1996 onwards)

Standard library only. CBS Open Data is published under CC BY 4.0 (source: Statistics Netherlands).
"""
import csv
import json
import os
import urllib.request

BASE = "https://opendata.cbs.nl/ODataApi/odata/{table}/TypedDataSet"
TABLES = {"85773NED": "house_prices_raw.csv", "86146NED": "hicp_raw.csv"}
HERE = os.path.dirname(os.path.abspath(__file__))


def fetch_all(table):
    url = BASE.format(table=table) + "?$format=json"
    rows = []
    while url:
        with urllib.request.urlopen(url, timeout=60) as resp:
            payload = json.load(resp)
        rows.extend(payload["value"])
        url = payload.get("odata.nextLink")
    return rows


def main():
    out_dir = os.path.join(HERE, "data", "raw")
    os.makedirs(out_dir, exist_ok=True)
    for table, filename in TABLES.items():
        rows = fetch_all(table)
        path = os.path.join(out_dir, filename)
        with open(path, "w", newline="", encoding="utf-8") as f:
            writer = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
            writer.writeheader()
            writer.writerows(rows)
        print(f"{table}: {len(rows)} rows -> {path}")


if __name__ == "__main__":
    main()
