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

    -- visits by type of help: CMS sends * when it hides a small number
    cast(nullif(NRSNG_VISITS_CNT, '*') as integer) as nursing_visit_count,
    cast(nullif(AIDE_VISITS_CNT, '*') as integer) as aide_visit_count,
    cast(nullif(MSW_VISITS_CNT, '*') as integer) as social_work_visit_count,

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
    try_cast(BENE_AVG_RISK_SCRE as decimal(5, 2)) as beneficiary_average_risk_score,

    -- long-term conditions, as a percent of patients
    try_cast(BENE_CC_BH_ALZ_NONALZDEM_V2_PCT as decimal(5, 2)) as beneficiary_dementia_percentage,
    try_cast(BENE_CC_PH_HF_NONIHD_V2_PCT as decimal(5, 2)) as beneficiary_heart_failure_percentage,
    try_cast(BENE_CC_PH_STROKE_TIA_V2_PCT as decimal(5, 2)) as beneficiary_stroke_percentage,

    -- main reason for care, as a percent of episodes
    try_cast(PRMRY_DX_SKNMUSSYSTM_PCT as decimal(5, 2)) as episode_skin_musculoskeletal_percentage,
    try_cast(PRMRY_DX_INJPOIS_PCT as decimal(5, 2)) as episode_injury_percentage,
    try_cast(PRMRY_DX_CIRCSYSTM_PCT as decimal(5, 2)) as episode_circulatory_percentage

from {{ source('cms', 'home_health_latest') }}
