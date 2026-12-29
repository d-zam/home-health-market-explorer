# Home Health Market Explorer

About 2.6 million people on Medicare got care at home in 2024. This project uses public data from the Centers for Medicare & Medicaid Services (CMS) to ask how that care differs from state to state.

**[Explore the data](https://www.daryazamora.com/home-health-market-explorer/)** in your browser, or read the **[design decisions](DESIGN.md)**.

## What I found

**States give similar amounts of home health care for injuries. For heart disease and diabetes, the amount depends on where you live.**

Episodes of care per 100 patients, by main reason:

| | 13 states with the least care | 13 states with the most |
|---|---|---|
| Heart and circulatory disease | 46 | 91 |
| Skin, muscle, and joint problems | 34 | 60 |
| Diabetes and other metabolic conditions | 13 | 43 |
| Aftercare | 46 | 41 |
| Injury | 30 | 34 |

These are the five most common reasons in the states with the most care. States include DC and Puerto Rico.

The data shows where care differs, not why, or which amount is right. Some states may have more people with these conditions, or give each person more episodes. This data can't separate the two.

## How it works

| Step | Tool | Where |
|---|---|---|
| Pull data from two CMS APIs, with paging and retries | Python | `fetch_cms.py`, `fetch_quality.py`, `cms_api.py` |
| Clean, type, and test it | dbt, DuckDB | `models/staging` |
| Build one table per grain | dbt | `models/marts` |
| Define each metric once | dbt semantic layer (MetricFlow) | `models/marts/_marts.yml` |
| Check totals and explore patterns | dbt | `checks` |
| Export the tables and metric queries for the website | Python | `export_site.py` |
| Run queries in the browser | DuckDB-WASM | `docs` |

## Run it yourself

You need Python 3.11 to 3.14.

```bash
git clone https://github.com/d-zam/home-health-market-explorer.git
cd home-health-market-explorer
python3.13 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt

python fetch_cms.py      # download home health care data
python fetch_quality.py  # download agency quality ratings
dbt build                # build and test the tables
python export_site.py    # export the data for the website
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

- **[Medicare Post-Acute Care Utilization, Home Health Agency](https://data.cms.gov/provider-summary-by-type-of-service/medicare-post-acute-care-hospice/medicare-post-acute-care-utilization-home-health-agency)**, 2024. All of the findings come from this one. It covers Original Medicare only, not Medicare Advantage.
- **[Home Health Care Agencies](https://data.cms.gov/provider-data/dataset/6jpm-sxkc)**, quality ratings. Loaded, but not used in the findings, because it covers a different year. [DESIGN.md](DESIGN.md) explains why.

Both are summary data and contain no patient records.

## How I built it

I built this project with Claude. I chose the questions, made the modeling decisions, and tested the results.
