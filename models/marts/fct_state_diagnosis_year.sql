-- One row per state, year, and main reason for care.
-- CMS publishes each reason as a percent of episodes, rounded to a whole number, so the counts here are estimates.
select
    d.state || '-' || d.year || '-' || d.diagnosis as state_diagnosis_year_key,
    d.year,
    d.state,
    d.diagnosis,
    d.episode_percentage,
    round(s.total_episode_count * d.episode_percentage / 100) as estimated_episode_count,
    round(s.total_episode_count * d.episode_percentage / s.beneficiary_distinct_count, 1) as episodes_per_100_patients
from {{ ref('stg_cms__diagnoses') }} as d
join {{ ref('fct_state_year') }} as s
    on d.state = s.state
    and d.year = s.year
where d.summary_category = 'STATE'
