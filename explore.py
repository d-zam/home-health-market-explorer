import json
from collections import Counter

with open("data/raw/home_health_latest.jsonl") as file:
    rows = [json.loads(line) for line in file]

print("rows:", len(rows))
print(Counter(row["SMRY_CTGRY"] for row in rows))

for column in ["BENE_DSTNCT_CNT", "TOT_MDCR_PYMT_AMT", "BENE_DUAL_PCT"]:
    values = [str(row[column]) for row in rows]
    not_numbers = [v for v in values if not v.replace(".", "", 1).isdigit()]
    print(column, Counter(not_numbers).most_common(3))