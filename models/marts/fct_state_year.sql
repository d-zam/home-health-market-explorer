select
    state || '-' || year as state_year_key,
    year,
    year_type,
    make_date(year, 1, 1) as year_start_date,
    service_category,
    state,
    beneficiary_distinct_count,
    total_episode_count,
    total_service_days,
    nursing_visit_count,
    aide_visit_count,
    social_work_visit_count,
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
where summary_category = 'STATE'