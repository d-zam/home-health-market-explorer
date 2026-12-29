import requests

url = "https://data.cms.gov/provider-data/api/1/datastore/query/6jpm-sxkc/0"
response = requests.get(url, params={"limit": 2, "offset": 0}, timeout=30)

print(response.status_code)
data = response.json()
print(type(data), data.keys())
print(data["count"])
print(data["results"][0]["provider_name"])