"""Download one year of CMS home health data and save it as raw JSON Lines."""

import logging
from pathlib import Path

from api_helpers import fetch_page, save_rows

BASE_URL = "https://data.cms.gov/data-api/v1/dataset"
DATASET_ID = "43ef03ce-2b60-40a8-958e-146195b5fec7"  # always the latest year
PAGE_SIZE = 5000  # the most rows CMS returns per request
OUTPUT_FILE = Path("data/raw/home_health_latest.jsonl")

log = logging.getLogger(__name__)


def fetch_all(url, page_size=PAGE_SIZE):
    """Request pages until one comes back short, and return every row."""
    rows = []
    offset = 0

    while True:
        page = fetch_page(url, {"size": page_size, "offset": offset})
        rows.extend(page)
        log.info("offset %s: got %s rows, %s total", offset, len(page), len(rows))
        if len(page) < page_size:
            return rows
        offset += page_size


def main():
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    rows = fetch_all(f"{BASE_URL}/{DATASET_ID}/data")
    if not rows:
        raise RuntimeError("CMS returned no rows, so nothing was saved")
    save_rows(rows, OUTPUT_FILE)
    log.info("saved %s rows to %s", len(rows), OUTPUT_FILE)


if __name__ == "__main__":
    main()
