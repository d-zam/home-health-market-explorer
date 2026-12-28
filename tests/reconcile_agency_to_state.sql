with agencies as (
    select
        state,
        year,
        sum(beneficiary_distinct_count) as beneficiaries,
        sum(total_episode_count) as episodes,
        sum(total_medicare_payment_amount) as payments
    from {{ ref('fct_agency_year') }}
    group by state, year
)

select
    s.state,
    round(100.0 * a.beneficiaries / s.beneficiary_distinct_count, 1) as beneficiaries_pct,
    round(100.0 * a.episodes / s.total_episode_count, 1) as episodes_pct,
    round(100.0 * a.payments / s.total_medicare_payment_amount, 1) as payments_pct
from {{ ref('fct_state_year') }} as s
left join agencies as a
    on s.state = a.state
    and s.year = a.year
order by beneficiaries_pct desc

-- DZ NOTES
-- expected to have episodes_pct and payments_pct less than or equal to 100% for each state-year combination
-- expected to have benficieries_pct over 100% for patients who used more than one agency
