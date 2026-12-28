select
    -- identifiers and location
    cast(YEAR as integer) as year,
    YEAR_TYPE as year_type,
    SMRY_CTGRY as summary_category,
    SRVC_CTGRY as service_category,
    PRVDR_ID as provider_id,
    PRVDR_NAME as provider_name,
    PRVDR_CITY as provider_city,
    STATE as state,
    PRVDR_ZIP as provider_zip,

    -- volume
    cast(BENE_DSTNCT_CNT as integer) as beneficiary_distinct_count,
    cast(TOT_EPSD_STAY_CNT as integer) as total_episode_count,
    cast(TOT_SRVC_DAYS as integer) as total_service_days,

    -- payments
    cast(TOT_CHRG_AMT as decimal(18, 2)) as total_charge_amount,
    cast(TOT_MDCR_PYMT_AMT as decimal(18, 2)) as total_medicare_payment_amount,
    cast(TOT_MDCR_STDZD_PYMT_AMT as decimal(18, 2)) as total_medicare_standardized_payment_amount,
    cast(TOT_OUTLIER_PYMT_AMT as decimal(18, 2)) as total_outlier_payment_amount,

    -- patient profile: CMS sends * or + for some values, which become null
    try_cast(BENE_DUAL_PCT as decimal(5, 2)) as beneficiary_dual_percentage,
    case when BENE_DUAL_PCT in ('*', '+') then BENE_DUAL_PCT end as beneficiary_dual_symbol,
    try_cast(BENE_RRL_PCT as decimal(5, 2)) as beneficiary_rural_percentage,
    try_cast(BENE_AVG_AGE as decimal(5, 2)) as beneficiary_average_age,
    try_cast(BENE_MALE_PCT as decimal(5, 2)) as beneficiary_male_percentage,
    try_cast(BENE_FEML_PCT as decimal(5, 2)) as beneficiary_female_percentage,
    try_cast(BENE_AVG_RISK_SCRE as decimal(5, 2)) as beneficiary_average_risk_score

from {{ source('cms', 'home_health_latest') }}