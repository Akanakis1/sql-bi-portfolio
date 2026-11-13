"""Download the monthly S&P 500 / Shiller dataset to data/raw/sp500_raw.csv.

Source: github.com/datasets/s-and-p-500 (data from Robert Shiller's Irrational Exuberance dataset),
licensed as ODC Public Domain Dedication and License (PDDL) by the datasets project.
Standard library only.
"""
import os
import urllib.request

URL = "https://raw.githubusercontent.com/datasets/s-and-p-500/main/data/data.csv"
HERE = os.path.dirname(os.path.abspath(__file__))


def main():
    out_dir = os.path.join(HERE, "data", "raw")
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, "sp500_raw.csv")
    with urllib.request.urlopen(URL, timeout=60) as resp:
        data = resp.read()
    with open(path, "wb") as f:
        f.write(data)
    print(f"{data.count(10)} lines -> {path}")


if __name__ == "__main__":
    main()
