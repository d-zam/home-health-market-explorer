-- One row per county in either the Census or the CMS county data.
-- Census has Puerto Rico and DC. CMS has the US Virgin Islands.
with census as (
    select county_code, county_name
    from {{ ref('stg_census__self_care') }}
),

cms as (
    select county_code, county_name, state
    from {{ ref('stg_cms__county_home_health') }}
    where county_name <> 'UNKNOWN'
)

select
    county_code,
    -- Census names look like "Bucks County, Pennsylvania"
    coalesce(split_part(census.county_name, ', ', 1), cms.county_name) as county_name,
    coalesce(
        cms.state,
        case left(county_code, 2)
            when '11' then 'DC'
            when '72' then 'PR'
        end
    ) as state,
    coalesce(split_part(census.county_name, ', ', 2), 'U.S. Virgin Islands') as state_name
from census
full join cms using (county_code)
