"""Download CDC PLACES estimates of adults who need help with daily life, by ZIP code area."""

from pathlib import Path

from api_helpers import fetch_page, save_rows

URL = "https://data.cdc.gov/resource/qnzd-25i4.json"
MEASURES = "measureid in ('SELFCARE', 'INDEPLIVE')"
PAGE_SIZE = 5000
OUTPUT_FILE = Path("data/raw/cdc_places.jsonl")


def count_rows():
    """Ask how many rows to expect. This API sends the number as text."""
    result = fetch_page(URL, {"$select": "count(*) as total", "$where": MEASURES})
    return int(result[0]["total"])


def fetch_all():
    """Request pages until we have every row."""
    expected = count_rows()
    rows = []
    while True:
        params = {
            "$where": MEASURES,
            "$order": "locationname, measureid",
            "$limit": PAGE_SIZE,
            "$offset": len(rows),
        }
        page = fetch_page(URL, params)
        if not page:
            raise RuntimeError(f"Stopped early with {len(rows)} of {expected} rows")
        rows.extend(page)
        print(f"{len(rows)} of {expected}")

        if len(rows) >= expected:
            return rows


if __name__ == "__main__":
    save_rows(fetch_all(), OUTPUT_FILE)