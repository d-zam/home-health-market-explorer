"""Export the tables and preset queries that the website uses.

Run this after dbt build. It writes everything the page needs to docs/data/.
"""

import json
import subprocess
from pathlib import Path

import duckdb

DATABASE = "data/home_health.duckdb"
OUTPUT = Path("docs/data")
TABLES = [
    "county_need_vs_use",
    "dim_county",
    "fct_county_self_care",
    "fct_county_home_health_year",
    "dim_agency",
    "fct_agency_year",
    "fct_state_year",
    "fct_state_diagnosis_year",
]

# "metric" presets get their SQL from MetricFlow, so the site always matches the semantic layer.
# "sql" presets are written by hand, for questions that don't use a metric.
PRESETS = [
    {
        "question": "Which counties stand out?",
        "note": "Difficulty is at least 20% above the state's rate, and home health use is at least 20% below it. Evidence is weaker when the survey's margin of error could explain the difference.",
        "sql": """SELECT
    county_name,
    state,
    need_percentage AS difficulty,
    state_need_percentage AS state_difficulty,
    use_percentage AS home_health_use,
    state_use_percentage AS state_use,
    use_for_need_score AS score,
    evidence
FROM county_need_vs_use
WHERE is_high_need_low_use
ORDER BY score, county_name""",
    },
    {
        "question": "How do the counties in one state compare?",
        "note": "A score of 100 means use is in line with difficulty. Lower means less use than you'd expect. Change 'PA' to any other state code.",
        "sql": """SELECT
    county_name,
    need_percentage AS difficulty,
    need_margin_percentage AS margin_of_error,
    use_percentage AS home_health_use,
    use_for_need_score AS score,
    comparison_status
FROM county_need_vs_use
WHERE state = 'PA'
ORDER BY score, county_name""",
    },
    {
        "question": "Which states have the most counties that stand out?",
        "note": "States with many small counties have more that can't be compared, so look at both columns.",
        "sql": """SELECT
    state,
    COUNT(*) FILTER (is_high_need_low_use) AS stand_out,
    COUNT(*) FILTER (comparison_status = 'compared') AS compared,
    COUNT(*) AS counties
FROM county_need_vs_use
GROUP BY state
ORDER BY stand_out DESC, state""",
    },
    {
        "question": "Why can't some counties be compared?",
        "note": "Most of them are small, so the survey's margin of error is too wide.",
        "sql": """SELECT
    comparison_status,
    COUNT(*) AS counties,
    MEDIAN(population_65_plus_count) AS typical_population_65_plus
FROM county_need_vs_use
GROUP BY comparison_status
ORDER BY counties DESC""",
    },
    {
        "question": "What is home health care for in two states?",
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
        "note": "Compare this with payment per patient. A high cost per patient doesn't always mean a high cost per episode.",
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

# One example for each line in the data model diagram. The page finds them by name.
JOINS = {
    "self_care": {
        "question": "Join difficulty to county names",
        "note": "Both tables have one row per county, so the join can't add rows.",
        "sql": """SELECT
    c.county_name,
    c.state,
    n.population_65_plus_count,
    n.self_care_difficulty_65_plus_count
FROM fct_county_self_care AS n
JOIN dim_county AS c ON n.county_code = c.county_code
ORDER BY n.self_care_difficulty_65_plus_count DESC
LIMIT 20""",
    },
    "county_home_health": {
        "question": "Join home health use to county names",
        "note": "The fact table has one row per county and year, and dim_county has one row per county.",
        "sql": """SELECT
    c.county_name,
    c.state,
    h.year,
    h.home_health_user_count,
    h.home_health_user_percentage
FROM fct_county_home_health_year AS h
JOIN dim_county AS c ON h.county_code = c.county_code
WHERE NOT h.is_home_health_hidden
ORDER BY h.home_health_user_count DESC
LIMIT 20""",
    },
    "agency": {
        "question": "Join agencies to their details",
        "note": "The quality ratings are from 2025 and the care is from 2024, so don't compare the two.",
        "sql": """SELECT
    a.provider_name,
    a.state,
    a.ownership_type,
    a.certification_date,
    f.total_episode_count
FROM fct_agency_year AS f
JOIN dim_agency AS a ON f.provider_id = a.provider_id
ORDER BY f.total_episode_count DESC
LIMIT 20""",
    },
    "agency_state": {
        "question": "Join agencies to their state's total",
        "note": "Shows each agency's share of the episodes in its state. The state total repeats on every agency row, so don't sum it.",
        "sql": """SELECT
    a.provider_name,
    a.state,
    a.total_episode_count AS agency_episodes,
    s.total_episode_count AS state_episodes,
    ROUND(100.0 * a.total_episode_count / s.total_episode_count, 1) AS percent_of_state
FROM fct_agency_year AS a
JOIN fct_state_year AS s ON a.state = s.state AND a.year = s.year
ORDER BY percent_of_state DESC
LIMIT 20""",
    },
    "diagnosis": {
        "question": "Join reasons for care to state totals",
        "note": "Each state has 15 rows, one for each main reason for care. The state total repeats on each one, so don't sum it.",
        "sql": """SELECT
    s.state,
    d.diagnosis,
    d.episode_percentage,
    s.total_episode_count AS state_episodes
FROM fct_state_diagnosis_year AS d
JOIN fct_state_year AS s ON d.state = s.state AND d.year = s.year
WHERE s.state = 'PA'
ORDER BY d.episode_percentage DESC""",
    },
}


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

    site = {"tables": tables, "queries": queries, "joins": JOINS}
    (OUTPUT / "site.json").write_text(json.dumps(site, indent=2))
    print(f"Exported {len(tables)} tables and {len(queries)} queries to {OUTPUT}")


if __name__ == "__main__":
    main()
