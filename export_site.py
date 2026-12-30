"""Export the tables and preset queries that the website uses.

Run this after dbt build. It writes everything the page needs to docs/data/.
"""

import json
import subprocess
from pathlib import Path

import duckdb

DATABASE = "data/home_health.duckdb"
OUTPUT = Path("docs/data")
TABLES = ["fct_state_year", "fct_agency_year", "fct_state_diagnosis_year", "county_need_vs_use"]

# "metric" presets get their SQL from MetricFlow, so the site always matches the semantic layer.
# "sql" presets are written by hand, for questions that don't use a metric.
PRESETS = [
    {
        "question": "What is the extra care for?",
        "note": "Compares the 13 states with the least care per patient and the 13 with the most. Numbers are episodes per 100 patients.",
        "sql": """WITH states AS (
    SELECT
        state,
        year,
        beneficiary_distinct_count AS patients,
        NTILE(4) OVER (ORDER BY 1.0 * total_episode_count / beneficiary_distinct_count) AS state_group
    FROM fct_state_year
),

groups AS (
    SELECT
        d.diagnosis,
        s.state_group,
        100.0 * SUM(d.estimated_episode_count) / SUM(s.patients) AS per_100_patients
    FROM states AS s
    JOIN fct_state_diagnosis_year AS d ON s.state = d.state AND s.year = d.year
    GROUP BY d.diagnosis, s.state_group
)

SELECT
    diagnosis,
    ROUND(MAX(per_100_patients) FILTER (state_group = 1)) AS least_care,
    ROUND(MAX(per_100_patients) FILTER (state_group = 4)) AS most_care
FROM groups
GROUP BY diagnosis
ORDER BY most_care - least_care DESC""",
    },
    {
        "question": "How does care differ between two states?",
        "note": "Change 'OK' and 'NJ' to any two state codes and run it again. Numbers are episodes per 100 patients.",
        "sql": """SELECT
    diagnosis,
    MAX(episodes_per_100_patients) FILTER (state = 'OK') AS first_state,
    MAX(episodes_per_100_patients) FILTER (state = 'NJ') AS second_state
FROM fct_state_diagnosis_year
GROUP BY diagnosis
ORDER BY first_state DESC""",
    },
    {
        "question": "Where do patients get the most episodes of care?",
        "note": "An episode is one billed period of home health care.",
        "metric": "episodes_per_patient",
    },
    {
        "question": "Where does Medicare pay the most per patient?",
        "note": "Payments are standardized, which removes regional differences in rates.",
        "metric": "standardized_payment_per_patient",
    },
    {
        "question": "Where does each episode cost the most?",
        "note": "Compare this with the first question. A high cost per patient doesn't always mean a high cost per episode.",
        "metric": "standardized_payment_per_episode",
    },
    {
        "question": "Which are the largest agencies in Pennsylvania?",
        "note": "Change 'PA' to any other state code and run it again.",
        "sql": """SELECT
    provider_name,
    provider_city,
    beneficiary_distinct_count AS patients,
    total_medicare_payment_amount AS medicare_paid
FROM fct_agency_year
WHERE state = 'PA'
ORDER BY patients DESC
LIMIT 20""",
    },
    {
        "question": "Why can't you add up patients across agencies?",
        "note": "Some patients use more than one agency, so adding agencies together counts them more than once.",
        "sql": """WITH agencies AS (
    SELECT state, year, SUM(beneficiary_distinct_count) AS added_up
    FROM fct_agency_year
    GROUP BY state, year
)

SELECT
    s.state,
    a.added_up,
    s.beneficiary_distinct_count AS actual_patients,
    ROUND(100.0 * a.added_up / s.beneficiary_distinct_count - 100, 1) AS percent_over
FROM fct_state_year AS s
JOIN agencies AS a ON s.state = a.state AND s.year = a.year
ORDER BY percent_over DESC""",
    },
]


def metric_sql(metric):
    """Ask MetricFlow for the SQL behind a metric, by state and year."""
    command = [
        "mf", "query",
        "--metrics", metric,
        "--group-by", "state_year__state,metric_time__year",
        "--order", f"-{metric}",
        "--explain",
    ]
    result = subprocess.run(command, capture_output=True, text=True)
    start = result.stdout.find("SELECT")
    if result.returncode != 0 or start == -1:
        raise RuntimeError(f"MetricFlow failed for {metric}:\n{result.stdout}{result.stderr}")
    return result.stdout[start:].strip()


def export_table(connection, table):
    """Write one table to CSV and return its column names and types."""
    connection.sql(f"SELECT * FROM {table}").write_csv(str(OUTPUT / f"{table}.csv"))
    columns = connection.sql(f"DESCRIBE {table}").fetchall()
    return {name: column_type for name, column_type, *_ in columns}


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)

    with duckdb.connect(DATABASE, read_only=True) as connection:
        tables = {table: export_table(connection, table) for table in TABLES}

    queries = []
    for preset in PRESETS:
        sql = metric_sql(preset["metric"]) if "metric" in preset else preset["sql"]
        queries.append({
            "question": preset["question"],
            "note": preset["note"],
            "from_metric": preset.get("metric"),
            "sql": sql,
        })

    site = {"tables": tables, "queries": queries}
    (OUTPUT / "site.json").write_text(json.dumps(site, indent=2))
    print(f"Exported {len(tables)} tables and {len(queries)} queries to {OUTPUT}")


if __name__ == "__main__":
    main()
