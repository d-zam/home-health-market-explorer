"""Download how many people 65 and over have trouble dressing or bathing, by county.

Needs a free Census API key, saved on your computer as CENSUS_API_KEY.
"""

import os
from pathlib import Path

import requests

from api_helpers import fetch_page, save_rows

# American Community Survey, five years of answers pooled together: 2020 to 2024
URL = "https://api.census.gov/data/2024/acs/acs5"
OUTPUT_FILE = Path("data/raw/census_self_care_county.jsonl")

# Table B18106. Each group has a total and the number who said yes.
COLUMNS = {
    "B18106_012": "male_65_to_74_total",
    "B18106_013": "male_65_to_74_difficulty",
    "B18106_015": "male_75_plus_total",
    "B18106_016": "male_75_plus_difficulty",
    "B18106_028": "female_65_to_74_total",
    "B18106_029": "female_65_to_74_difficulty",
    "B18106_031": "female_75_plus_total",
    "B18106_032": "female_75_plus_difficulty",
}


def read_key():
    """Get the key from your computer's settings, so it never goes in the code."""
    key = os.environ.get("CENSUS_API_KEY")
    if not key:
        raise RuntimeError("Set CENSUS_API_KEY first. Get a free key at api.census.gov/data/key_signup.html")
    return key


def fetch_table(key):
    """Get every county in one request. The Census API doesn't use pages."""
    # E is the estimate and M is its margin of error
    codes = [code + suffix for code in COLUMNS for suffix in ("E", "M")]
    params = {"get": ",".join(["NAME"] + codes), "for": "county:*", "key": key}
    try:
        return fetch_page(URL, params)
    except ValueError:
        problem = "Census didn't send data. Check that your key is activated and typed correctly."
    except (requests.HTTPError, RuntimeError) as error:
        problem = str(error).replace(key, "[key hidden]")
    raise RuntimeError(problem)


def to_rows(table):
    """Turn the table into one dictionary per county. The first line holds the column names."""
    header, *lines = table
    rows = []
    for line in lines:
        raw = dict(zip(header, line))
        row = {"county_name": raw["NAME"], "county_code": raw["state"] + raw["county"]}
        for code, name in COLUMNS.items():
            row[name] = raw[code + "E"]
            row[name + "_margin"] = raw[code + "M"]
        rows.append(row)
    return rows


if __name__ == "__main__":
    county_rows = to_rows(fetch_table(read_key()))
    save_rows(county_rows, OUTPUT_FILE)
    print(f"Saved {len(county_rows)} counties to {OUTPUT_FILE}")
