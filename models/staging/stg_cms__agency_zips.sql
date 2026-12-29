-- One row per agency and ZIP code it is listed as serving.
-- Being listed doesn't mean the agency has staff available there.
select
    "CMS Certification Number (CCN)" as provider_id,
    "ZIP Code" as zip_code,
    "State" as agency_state
from {{ source('cms', 'home_health_zips') }}
