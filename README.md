# Home Health Market Explorer

Where does Medicare spend the most on home health care, and why? This project answers that with public data from the Centers for Medicare & Medicaid Services (CMS).

**[Explore the data](https://www.daryazamora.com/home-health-market-explorer/)** in your browser, or read the **[design decisions](DESIGN.md)**.

## What I found

In 2024, Medicare paid about $8,080 per home health patient in Oklahoma, compared with about $5,990 nationally, after adjusting for regional differences in payment rates.

The difference comes from the number of episodes, not the cost of each one:

| | Episodes per patient | Payment per patient | Payment per episode |
|---|---|---|---|
| Oklahoma | 4.46 | $8,080 | $1,813 |
| Texas | 4.28 | $7,863 | $1,837 |
| Louisiana | 4.05 | $7,351 | $1,816 |
| US | 3.08 | $5,987 | $1,944 |

The data doesn't show why patients in these states have more episodes.

## How it works

| Step | Tool | Where |
|---|---|---|
| Pull the data from the CMS API, with paging and retries | Python | `fetch_cms.py` |
| Clean, type, and test it | dbt, DuckDB | `models/staging` |
| Build one table per grain | dbt | `models/marts` |
| Define each metric once | dbt semantic layer (MetricFlow) | `models/marts/_marts.yml` |
| Compare agency totals with CMS state totals | dbt | `checks` |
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

python fetch_cms.py      # download the raw data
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

## Data source

[Medicare Post-Acute Care Utilization, Home Health Agency](https://data.cms.gov/provider-summary-by-type-of-service/medicare-post-acute-care-hospice/medicare-post-acute-care-utilization-home-health-agency), 2024. It covers Original Medicare only, not Medicare Advantage. It is summary data and contains no patient records.
