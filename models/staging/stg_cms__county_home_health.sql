-- One row per county. Home health use among people on Original Medicare in 2024.
-- CMS sends * when it hides a value. Plain casts are used, so any other surprise fails.
-- Each state also has an UNKNOWN row for people whose county isn't known.
select
    -- county
    cast(YEAR as integer) as year,
    BENE_GEO_CD as county_code,
    left(BENE_GEO_DESC, 2) as state,
    substr(BENE_GEO_DESC, 4) as county_name,

    -- people on Medicare
    cast(nullif(BENES_TOTAL_CNT, '*') as integer) as medicare_beneficiary_count,
    cast(nullif(BENES_OM_CNT, '*') as integer) as original_medicare_beneficiary_count,
    cast(nullif(BENES_MA_CNT, '*') as integer) as medicare_advantage_beneficiary_count,
    cast(nullif(BENE_AVG_AGE, '*') as decimal(5, 2)) as beneficiary_average_age,
    -- CMS sends these as fractions, such as 0.2044
    100 * cast(nullif(BENE_DUAL_PCT, '*') as decimal(7, 4)) as beneficiary_dual_percentage,

    -- home health use, among people on Original Medicare
    BENES_HH_CNT = '*' as is_home_health_hidden,
    cast(nullif(BENES_HH_CNT, '*') as integer) as home_health_user_count,
    100 * cast(nullif(BENES_HH_PCT, '*') as decimal(7, 4)) as home_health_user_percentage,
    cast(nullif(HH_EPISODES_PER_1000_BENES, '*') as decimal(12, 2)) as home_health_episodes_per_1000,
    cast(nullif(HH_VISITS_PER_1000_BENES, '*') as decimal(12, 2)) as home_health_visits_per_1000

from {{ source('cms', 'medicare_geography_county') }}
