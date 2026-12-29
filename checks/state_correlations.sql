-- How strongly do state measures move together? 1 = perfectly, 0 = not at all, negative = opposite.
-- Every state counts the same here, whatever its size.
with diagnoses as (
    select
        state,
        year,
        max(episode_percentage) filter (diagnosis = 'circulatory') as circulatory_pct,
        max(episode_percentage) filter (diagnosis = 'injury') as injury_pct,
        max(episode_percentage) filter (diagnosis = 'skin_musculoskeletal') as skin_musculoskeletal_pct
    from {{ ref('stg_cms__diagnoses') }}
    where summary_category = 'STATE'
    group by state, year
),

agencies as (
    select state, year, count(*) as agencies
    from {{ ref('fct_agency_year') }}
    group by state, year
),

states as (
    select
        10000.0 * a.agencies / s.beneficiary_distinct_count as agencies_per_10k,
        1.0 * s.total_episode_count / s.beneficiary_distinct_count as episodes_per_patient,
        s.total_medicare_standardized_payment_amount / s.beneficiary_distinct_count as pay_per_patient,
        s.beneficiary_dual_percentage as dual_pct,
        s.beneficiary_average_risk_score as risk_score,
        d.circulatory_pct,
        d.injury_pct,
        d.skin_musculoskeletal_pct
    from {{ ref('fct_state_year') }} as s
    join diagnoses as d on s.state = d.state and s.year = d.year
    join agencies as a on s.state = a.state and s.year = a.year
)

select
    measure,
    round(corr(value, pay_per_patient), 2) as with_pay_per_patient,
    round(corr(value, episodes_per_patient), 2) as with_episodes_per_patient,
    round(corr(value, agencies_per_10k), 2) as with_agencies_per_10k
from (
    select
        pay_per_patient,
        episodes_per_patient,
        agencies_per_10k,
        unnest(['agencies_per_10k', 'dual_pct', 'risk_score', 'circulatory_pct', 'injury_pct', 'skin_musculoskeletal_pct']) as measure,
        unnest([agencies_per_10k, dual_pct, risk_score, circulatory_pct, injury_pct, skin_musculoskeletal_pct]::double[]) as value
    from states
)
group by measure
order by abs(corr(value, pay_per_patient)) desc
