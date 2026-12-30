# Home Health Market Explorer

Where do many older people have trouble dressing or bathing, but few use home health care? This project compares the two in every U.S. county where public data allows it.

**[Explore the map](https://www.daryazamora.com/home-health-market-explorer/map.html)**, **[query the data](https://www.daryazamora.com/home-health-market-explorer/)** in your browser, or read the **[design decisions](DESIGN.md)**.

## What I found

**126 counties in 33 states stand out.** The share of older people with difficulty is at least 20% above the state's rate, and home health use is at least 20% below it. About 56,600 older people in these counties have difficulty.

**Eastern Kentucky has a cluster of them.** Kentucky has 13 counties that stand out, and most are next to each other. In Pike County, 11.3% of older people have difficulty, compared with 8.0% across the state. But 4.2% of people on Original Medicare used home health, compared with 7.9%.

### What this can't tell you

- **It shows where to look, not who is going without.** Need and use come from different sources, so nothing links a person who has difficulty to the care they did or didn't get. Family, Medicaid, or other care may be helping.
- **Some counties are less certain than others.** In 45 of the 126, difficulty is above the state's rate even after the survey's margin of error. In the other 81, the margin could explain the difference.
- **Not every county can be compared.** 2,445 can. Most of the rest are too small for a reliable survey estimate.
- **A state that is low everywhere won't stand out,** because counties are compared with their own state.

## How it works

| Step | Tool | Where |
|---|---|---|
| Pull data from CMS, Census Bureau, and CDC APIs, with retries | Python | `fetch_*.py`, `api_helpers.py` |
| Clean, type, and test it | dbt, DuckDB | `models/staging` |
| Build one table per grain | dbt | `models/marts` |
| Compare need with use, by county | dbt | `models/marts/county_need_vs_use.sql` |
| Define each state metric once | dbt semantic layer (MetricFlow) | `models/marts/_marts.yml` |
| Check totals and explore patterns | dbt | `checks` |
| Export the tables and queries for the website | Python | `export_site.py` |
| Draw the map and run queries in the browser | JavaScript, DuckDB-WASM | `docs` |

## Run it yourself

You need Python 3.11 to 3.14 and a free [Census API key](https://api.census.gov/data/key_signup.html).

```bash
git clone https://github.com/d-zam/home-health-market-explorer.git
cd home-health-market-explorer
python3.13 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
export CENSUS_API_KEY="your key"

python fetch_cms.py        # home health care by agency and state
python fetch_geography.py  # home health use by county
python fetch_census.py     # difficulty dressing or bathing, by county
python fetch_quality.py    # agency quality ratings
python fetch_places.py     # CDC estimates, staged but not used in the findings
dbt build                  # build and test the tables
python export_site.py      # export the data for the website
```

List the counties that stand out:

```bash
dbt show --inline "select county_name, state, use_for_need_score from {{ ref('county_need_vs_use') }} where is_high_need_low_use order by 3"
```

Query a metric:

```bash
mf query --metrics episodes_per_patient --group-by state_year__state --order -episodes_per_patient
```

Open the website locally at `http://localhost:8000`:

```bash
python -m http.server 8000 -d docs
```

## Data sources

| Source | Used for |
|---|---|
| [Census Bureau, American Community Survey](https://api.census.gov/data/2024/acs/acs5.html), table B18106, 2020 to 2024 | People 65 and over with difficulty dressing or bathing |
| [CMS, Medicare Geographic Variation](https://data.cms.gov/summary-statistics-on-use-and-payments/medicare-geographic-comparisons/medicare-geographic-variation-by-national-state-county), 2024 | Home health use by county |
| [CMS, Medicare Post-Acute Care Utilization, Home Health Agency](https://data.cms.gov/provider-summary-by-type-of-service/medicare-post-acute-care-hospice/medicare-post-acute-care-utilization-home-health-agency), 2024 | Care and payments by agency and state |
| Census Bureau, Cartographic Boundary Files, 2024 | County outlines on the map |
| [CMS, Home Health Care Agencies](https://data.cms.gov/provider-data/dataset/6jpm-sxkc) | Quality ratings. Loaded, but not in the findings |
| [CDC PLACES](https://data.cdc.gov/resource/swc5-untb.json) | Estimates of difficulty. Staged, but replaced by the Census data |

[DESIGN.md](DESIGN.md) explains why the last two were left out. The CMS care data covers Original Medicare only, not Medicare Advantage. None of the sources contain patient records.

## How I built it

I built this project with Claude. I chose the questions, made the modeling decisions, and tested the results.
