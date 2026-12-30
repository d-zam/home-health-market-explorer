-- One row per county, disability measure, and estimate type.
-- The national total comes in the same file, so it's left out here.
select
    locationid as county_code,
    locationname as county_name,
    stateabbr as state,
    cast(year as integer) as survey_year,
    measureid as measure_id,
    short_question_text as measure_name,
    case datavaluetypeid
        when 'CrdPrv' then 'crude'
        when 'AgeAdjPrv' then 'age_adjusted'
    end as estimate_type,
    cast(data_value as decimal(5, 2)) as adult_percentage,
    cast(low_confidence_limit as decimal(5, 2)) as adult_percentage_low,
    cast(high_confidence_limit as decimal(5, 2)) as adult_percentage_high,
    cast(totalpop18plus as integer) as adult_population,
    cast(totalpopulation as integer) as total_population
from {{ source('cdc', 'places_county') }}
where stateabbr <> 'US'
