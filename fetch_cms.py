"""Download one year of CMS home health data and save it as raw JSON Lines."""

import json
import logging
import time
from pathlib import Path

import requests

BASE_URL = "https://data.cms.gov/data-api/v1/dataset"
DATASET_ID = "43ef03ce-2b60-40a8-958e-146195b5fec7"  # always the latest year
PAGE_SIZE = 5000  # the most rows CMS returns per request
MAX_ATTEMPTS = 4
OUTPUT_FILE = Path("data/raw/home_health_latest.jsonl")

log = logging.getLogger(__name__)


def fetch_page(url, offset, page_size=PAGE_SIZE):
    """Return one page of rows, retrying if the problem looks temporary."""
    params = {"size": page_size, "offset": offset}

    for attempt in range(1, MAX_ATTEMPTS + 1):
        try:
            response = requests.get(url, params=params, timeout=30)
            temporary = response.status_code == 429 or response.status_code >= 500
            if not temporary:
                response.raise_for_status()  # a 404, for example, stops here
                return response.json()
            problem = f"status {response.status_code}"
        except (requests.ConnectionError, requests.Timeout) as error:
            problem = type(error).__name__

        if attempt < MAX_ATTEMPTS:
            wait = 2 ** attempt  # 2, 4, 8 seconds
            log.warning("%s on attempt %s, waiting %ss", problem, attempt, wait)
            time.sleep(wait)

    raise RuntimeError(f"Gave up at offset {offset}: {problem}")


def fetch_all(url, page_size=PAGE_SIZE):
    """Request pages until one comes back short, and return every row."""
    rows = []
    offset = 0

    while True:
        page = fetch_page(url, offset, page_size)
        rows.extend(page)
        log.info("offset %s: got %s rows, %s total", offset, len(page), len(rows))
        if len(page) < page_size:
            return rows
        offset += page_size


def save_rows(rows, path):
    """Write one JSON object per line."""
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8") as file:
        for row in rows:
            file.write(json.dumps(row) + "\n")


def main():
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    rows = fetch_all(f"{BASE_URL}/{DATASET_ID}/data")
    if not rows:
        raise RuntimeError("CMS returned no rows, so nothing was saved")
    save_rows(rows, OUTPUT_FILE)
    log.info("saved %s rows to %s", len(rows), OUTPUT_FILE)


if __name__ == "__main__":
    main()
