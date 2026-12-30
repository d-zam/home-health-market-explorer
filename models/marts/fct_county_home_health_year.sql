-- One row per county and year: who gets home health care.
-- Leaves out the UNKNOWN rows, which hold people whose county isn't known.
select
    county_code || '-' || year as county_year_key,
    county_code,
    year,
    make_date(year, 1, 1) as year_start_date,
    medicare_beneficiary_count,
    original_medicare_beneficiary_count,
    medicare_advantage_beneficiary_count,
    beneficiary_average_age,
    beneficiary_dual_percentage,
    is_home_health_hidden,
    home_health_user_count,
    home_health_user_percentage,
    home_health_episodes_per_1000,
    home_health_visits_per_1000
from {{ ref('stg_cms__county_home_health') }}
where county_name <> 'UNKNOWN'
