-- One row per ZIP code area and disability measure.
-- CDC uses census ZIP code areas (ZCTAs), which are close to postal ZIP codes but not identical.
select
    locationname as zip_code_area,
    cast(year as integer) as survey_year,
    measureid as measure_id,
    short_question_text as measure_name,
    cast(data_value as decimal(5, 2)) as adult_percentage,
    cast(low_confidence_limit as decimal(5, 2)) as adult_percentage_low,
    cast(high_confidence_limit as decimal(5, 2)) as adult_percentage_high,
    cast(totalpop18plus as integer) as adult_population,
    cast(totalpopulation as integer) as total_population
from {{ source('cdc', 'places') }}
