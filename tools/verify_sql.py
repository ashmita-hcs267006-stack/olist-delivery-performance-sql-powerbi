"""Re-run the SQL in ../sql against the raw Olist CSVs with Python's built-in sqlite3
and compare each result with the committed CSV in ../data/results.

Cross-platform alternative to scripts/run_analysis.ps1 (no Windows needed, no packages).

Usage:
    python tools/verify_sql.py path/to/olist/csv/folder

The folder must contain the eight CSV files downloaded from Kaggle (see data/README.md).
Needs SQLite 3.25+ (window functions).
"""
import csv
import sqlite3
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TABLES = {
    "orders": "olist_orders_dataset.csv",
    "order_items": "olist_order_items_dataset.csv",
    "payments": "olist_order_payments_dataset.csv",
    "reviews": "olist_order_reviews_dataset.csv",
    "customers": "olist_customers_dataset.csv",
    "products": "olist_products_dataset.csv",
    "sellers": "olist_sellers_dataset.csv",
    "categories": "product_category_name_translation.csv",
}


def load(con, table, path):
    with open(path, newline="", encoding="utf-8-sig") as f:
        reader = csv.reader(f)
        head = next(reader)
        con.execute(f"DROP TABLE IF EXISTS {table}")
        con.execute(f"CREATE TABLE {table} ({','.join(head)})")
        marks = ",".join("?" * len(head))
        con.executemany(
            f"INSERT INTO {table} VALUES ({marks})",
            ([v if v != "" else None for v in row] for row in reader),
        )
    return con.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]


def fmt(v):
    """Render a value the way the PowerShell runner writes it (SQLite text form)."""
    if v is None:
        return ""
    if isinstance(v, float):
        return repr(v)
    return str(v)


def main(raw_dir):
    raw = Path(raw_dir)
    con = sqlite3.connect(":memory:")
    for table, name in TABLES.items():
        print(f"{table:<12}{load(con, table, raw / name):>8} rows")

    failures = 0
    for sql_file in sorted((ROOT / "sql").glob("*.sql")):
        cur = con.cursor()
        script = sql_file.read_text(encoding="utf-8")
        # run all statements; keep the rows of the last SELECT
        rows, header = None, None
        for stmt in split_statements(con, script):
            cur.execute(stmt)
            if cur.description:
                header = [d[0] for d in cur.description]
                rows = cur.fetchall()
        if rows is None:
            print(f"{sql_file.name}: ok (no result set)")
            continue
        expected_path = ROOT / "data" / "results" / f"{sql_file.stem}.csv"
        if not expected_path.exists():
            print(f"{sql_file.name}: ran, {len(rows)} rows (no committed CSV to compare)")
            continue
        with open(expected_path, newline="", encoding="utf-8") as f:
            exp = list(csv.reader(f))
        got = [header] + [[fmt(v) for v in r] for r in rows]
        if got == exp:
            print(f"{sql_file.name}: MATCH ({len(rows)} rows)")
        else:
            failures += 1
            print(f"{sql_file.name}: DIFFERENT (got {len(got)-1} rows, expected {len(exp)-1})")
            for a, b in zip(got, exp):
                if a != b:
                    print("   got     ", a)
                    print("   expected", b)
                    break
    sys.exit(1 if failures else 0)


def split_statements(con, script):
    """Split a script into complete statements using sqlite3.complete_statement."""
    buf = ""
    for line in script.splitlines(keepends=True):
        buf += line
        if sqlite3.complete_statement(buf):
            if buf.strip():
                yield buf
            buf = ""
    if buf.strip():
        yield buf


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
