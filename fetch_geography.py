"""Download how much home health care people on Original Medicare used, by county."""

from pathlib import Path

from api_helpers import fetch_page, save_rows

URL = "https://data.cms.gov/data-api/v1/dataset/6219697b-8f6c-4164-bed4-cd9317c58ebc/data"
YEAR = "2024"  # matches the home health agency data
PAGE_SIZE = 5000
OUTPUT_FILE = Path("data/raw/medicare_geography_county.jsonl")


def fetch_all():
    """Request pages until one comes back short, and return every row."""
    rows = []
    while True:
        params = {
            "filter[BENE_GEO_LVL]": "County",
            "filter[YEAR]": YEAR,
            "size": PAGE_SIZE,
            "offset": len(rows),
        }
        page = fetch_page(URL, params)
        rows.extend(page)
        print(f"{len(rows)} rows so far")
        if len(page) < PAGE_SIZE:
            return rows


def check_rows(rows):
    """Stop if the API sent nothing, or ignored the filters."""
    if not rows:
        raise RuntimeError("CMS returned no rows, so nothing was saved")
    for row in rows:
        if row["BENE_GEO_LVL"] != "County" or row["YEAR"] != YEAR:
            raise RuntimeError(f"Unexpected row: {row['BENE_GEO_LVL']} {row['YEAR']}")


if __name__ == "__main__":
    all_rows = fetch_all()
    check_rows(all_rows)
    save_rows(all_rows, OUTPUT_FILE)
    print(f"Saved {len(all_rows)} rows to {OUTPUT_FILE}")
