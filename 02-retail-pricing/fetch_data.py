"""Download the UCI Online Retail II dataset and convert it to CSV with the standard library only.

Source: UCI Machine Learning Repository, "Online Retail II" (dataset 502), CC BY 4.0.
A UK online gift retailer, invoices from December 2009 to December 2011 (about one million lines).
The download is an Excel file (about 45 MB). It is read straight from the zip with zipfile and an XML
parser, so no extra packages are needed. The raw CSV is large and is not meant to be committed to git.
"""
import csv
import datetime as dt
import io
import os
import re
import urllib.request
import xml.etree.ElementTree as ET
import zipfile

URL = "https://archive.ics.uci.edu/static/public/502/online+retail+ii.zip"
NS = {"m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "data", "raw", "online_retail_ii.csv")
HEADER = ["invoice", "stock_code", "description", "quantity", "invoice_date", "price", "customer_id", "country"]


def col_index(ref):
    letters = re.match(r"[A-Z]+", ref).group(0)
    n = 0
    for ch in letters:
        n = n * 26 + (ord(ch) - 64)
    return n - 1


def shared_strings(xlsx):
    strings = []
    with xlsx.open("xl/sharedStrings.xml") as f:
        for _, el in ET.iterparse(f):
            if el.tag.endswith("}si"):
                strings.append("".join(t.text or "" for t in el.iter() if t.tag.endswith("}t")))
                el.clear()
    return strings


def sheet_rows(xlsx, name, strings):
    with xlsx.open(name) as f:
        for _, el in ET.iterparse(f):
            if not el.tag.endswith("}row"):
                continue
            cells = {}
            for c in el:
                v = c.find("m:v", NS)
                t = c.get("t")
                if t == "inlineStr":
                    val = "".join(x.text or "" for x in c.iter() if x.tag.endswith("}t"))
                elif v is None or v.text is None:
                    val = ""
                elif t == "s":
                    val = strings[int(v.text)]
                else:
                    val = v.text
                cells[col_index(c.get("r"))] = val
            el.clear()
            yield [cells.get(i, "") for i in range(8)]


def to_iso(serial):
    try:
        return (dt.datetime(1899, 12, 30) + dt.timedelta(days=float(serial))).strftime("%Y-%m-%d %H:%M:%S")
    except ValueError:
        return serial


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    print("downloading (about 45 MB) ...")
    with urllib.request.urlopen(URL, timeout=300) as resp:
        zdata = resp.read()
    outer = zipfile.ZipFile(io.BytesIO(zdata))
    xlsx = zipfile.ZipFile(io.BytesIO(outer.read(outer.namelist()[0])))
    strings = shared_strings(xlsx)
    sheets = sorted(n for n in xlsx.namelist() if n.startswith("xl/worksheets/sheet") and n.endswith(".xml"))
    count = 0
    with open(OUT, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(HEADER)
        for sheet in sheets:
            first = True
            for row in sheet_rows(xlsx, sheet, strings):
                if first:           # header row of each sheet
                    first = False
                    continue
                row[4] = to_iso(row[4])
                if row[6].endswith(".0"):
                    row[6] = row[6][:-2]
                w.writerow(row)
                count += 1
    print(f"{count} lines -> {OUT}")


if __name__ == "__main__":
    main()
