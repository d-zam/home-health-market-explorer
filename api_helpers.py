"""Shared helpers for downloading data from CMS APIs."""

import json
import logging
import time

import requests

MAX_ATTEMPTS = 4

log = logging.getLogger(__name__)


def fetch_page(url, params):
    """Return one response as Python data, retrying if the problem looks temporary."""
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

    raise RuntimeError(f"Gave up on {params}: {problem}")


def save_rows(rows, path):
    """Write one JSON object per line."""
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8") as file:
        for row in rows:
            file.write(json.dumps(row) + "\n")
