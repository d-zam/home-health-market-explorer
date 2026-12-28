select
    provider_id || '-' || year as agency_year_key,
    year,
    year_type,
    service_category,
    provider_id,
    provider_name,
    provider_city,
    state,
    provider_zip,
    beneficiary_distinct_count,
    total_episode_count,
    total_service_days,
    total_charge_amount,
    total_medicare_payment_amount,
    total_medicare_standardized_payment_amount,
    total_outlier_payment_amount,
    beneficiary_dual_percentage,
    beneficiary_dual_symbol,
    beneficiary_rural_percentage,
    beneficiary_average_age,
    beneficiary_male_percentage,
    beneficiary_female_percentage,
    beneficiary_average_risk_score

from {{ ref('stg_cms__home_health') }}
where summary_category = 'PROVIDER'