"""Download CDC PLACES estimates of adults who need help with daily life, by ZIP code area and county."""

from pathlib import Path

from api_helpers import fetch_page, save_rows

BASE_URL = "https://data.cdc.gov/resource"
MEASURES = "measureid in ('SELFCARE', 'INDEPLIVE')"
PAGE_SIZE = 5000

# Each area type is its own CDC dataset. County data has two rows per measure:
# crude (CrdPrv) and age-adjusted (AgeAdjPrv). ZIP code data only has crude.
DATASETS = {
    "qnzd-25i4": Path("data/raw/cdc_places.jsonl"),
    "swc5-untb": Path("data/raw/cdc_places_county.jsonl"),
}


def count_rows(url):
    """Ask how many rows to expect. This API sends the number as text."""
    result = fetch_page(url, {"$select": "count(*) as total", "$where": MEASURES})
    return int(result[0]["total"])


def fetch_all(url):
    """Request pages until we have every row."""
    expected = count_rows(url)
    rows = []
    while True:
        params = {
            "$where": MEASURES,
            "$order": "locationid, measureid, datavaluetypeid",
            "$limit": PAGE_SIZE,
            "$offset": len(rows),
        }
        page = fetch_page(url, params)
        if not page:
            raise RuntimeError(f"Stopped early with {len(rows)} of {expected} rows")
        rows.extend(page)
        print(f"{len(rows)} of {expected}")

        if len(rows) >= expected:
            return rows


if __name__ == "__main__":
    for dataset_id, output_file in DATASETS.items():
        print(f"Downloading {output_file.name}")
        save_rows(fetch_all(f"{BASE_URL}/{dataset_id}.json"), output_file)
