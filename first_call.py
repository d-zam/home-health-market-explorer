import requests

url = "https://data.cms.gov/data-api/v1/dataset/43ef03ce-2b60-40a8-958e-146195b5fec7/data"
response = requests.get(url, params={"size": 2, "offset": 0}, timeout=30)

print(response.status_code)
rows = response.json()
print(type(rows), len(rows))
print(rows[0])