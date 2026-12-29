-- One row per provider, state, or nation for each main reason for care.
-- CMS sends 15 separate columns. This turns them into rows, so they can be ranked and compared.
with diagnoses as (
    select
        cast(YEAR as integer) as year,
        SMRY_CTGRY as summary_category,
        PRVDR_ID as provider_id,
        STATE as state,
        coalesce(PRMRY_DX_INFCTN_PCT, '') as infection,
        coalesce(PRMRY_DX_NEOBLD_PCT, '') as cancer_blood,
        coalesce(PRMRY_DX_ENDONUTRMET_PCT, '') as diabetes_endocrine_nutrition,
        coalesce(PRMRY_DX_MNTBEHNEUDIS_PCT, '') as mental_behavioral,
        coalesce(PRMRY_DX_NERVSYSTM_PCT, '') as nervous_system,
        coalesce(PRMRY_DX_ENTSYS_PCT, '') as eye_ear,
        coalesce(PRMRY_DX_CIRCSYSTM_PCT, '') as circulatory,
        coalesce(PRMRY_DX_RSPSYSTM_PCT, '') as respiratory,
        coalesce(PRMRY_DX_DIGSYSTM_PCT, '') as digestive,
        coalesce(PRMRY_DX_SKNMUSSYSTM_PCT, '') as skin_musculoskeletal,
        coalesce(PRMRY_DX_GUSYSTM_PCT, '') as genitourinary,
        coalesce(PRMRY_DX_PRGPERICONG_PCT, '') as pregnancy_congenital,
        coalesce(PRMRY_DX_SXILLDEF_PCT, '') as symptoms_ill_defined,
        coalesce(PRMRY_DX_INJPOIS_PCT, '') as injury,
        coalesce(PRMRY_DX_HLTHSRV_PCT, '') as aftercare_health_services
    from {{ source('cms', 'home_health_latest') }}
),

unpivoted as (
    unpivot diagnoses
    on
    infection, cancer_blood, diabetes_endocrine_nutrition, mental_behavioral,
    nervous_system, eye_ear, circulatory, respiratory, digestive,
    skin_musculoskeletal, genitourinary, pregnancy_congenital, symptoms_ill_defined,
    injury, aftercare_health_services
    into name diagnosis value raw_percentage
)

select
    year,
    summary_category,
    provider_id,
    state,
    diagnosis,
    -- CMS sends * or + when it hides a value
    case when raw_percentage not in ('*', '+', '') then cast(raw_percentage as decimal(5, 2)) end as episode_percentage
from unpivoted
