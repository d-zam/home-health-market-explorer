-- One row per state: what care is for, how many agencies there are, and what Medicare pays.
with diagnoses as (
    select
        state,
        year,
        max_by(diagnosis, episode_percentage) as top_diagnosis,
        max(episode_percentage) as top_pct
    from {{ ref('stg_cms__diagnoses') }}
    where summary_category = 'STATE'
    group by state, year
),

agencies as (
    select state, year, count(*) as agencies
    from {{ ref('fct_agency_year') }}
    group by state, year
)

select
    s.state,
    d.top_diagnosis,
    d.top_pct,
    a.agencies,
    round(10000.0 * a.agencies / s.beneficiary_distinct_count, 1) as per_10k,
    round(s.total_medicare_standardized_payment_amount / s.beneficiary_distinct_count) as pay_per_patient,
    s.beneficiary_dual_percentage as dual_pct
from {{ ref('fct_state_year') }} as s
join diagnoses as d on s.state = d.state and s.year = d.year
join agencies as a on s.state = a.state and s.year = a.year
order by pay_per_patient desc
