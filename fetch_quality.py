from pathlib import Path

from api_helpers import fetch_page, save_rows

URL = "https://data.cms.gov/provider-data/api/1/datastore/query/6jpm-sxkc/0"
PAGE_SIZE = 500
OUTPUT_FILE = Path("data/raw/home_health_quality.jsonl")


def fetch_all():
    rows = []
    while True:
        params = {"limit": PAGE_SIZE, "offset": len(rows)}
        data = fetch_page(URL, params)

        page = data["results"]
        if not page:
            raise RuntimeError(f"Stopped early with {len(rows)} rows")
        rows.extend(page)
        print(f"{len(rows)} of {data['count']}")

        if len(rows) >= data['count']:
            return rows


if __name__ == "__main__":
    save_rows(fetch_all(), OUTPUT_FILE)