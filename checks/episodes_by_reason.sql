-- Where do the extra episodes come from in states with more care?
-- States are ranked by episodes per patient and split into four groups of 13.
-- Shows episodes per 100 patients for each reason, so the reasons can be compared directly.
with states as (
    select
        state,
        year,
        beneficiary_distinct_count as patients,
        total_episode_count as episodes,
        ntile(4) over (order by 1.0 * total_episode_count / beneficiary_distinct_count) as state_group
    from {{ ref('fct_state_year') }}
),

reasons as (
    select
        s.state_group,
        s.state,
        s.patients,
        s.episodes,
        d.diagnosis,
        -- Turn the percent of episodes back into a number of episodes
        s.episodes * d.episode_percentage / 100 as reason_episodes
    from states as s
    join {{ ref('stg_cms__diagnoses') }} as d on s.state = d.state and s.year = d.year
    where d.summary_category = 'STATE'
),

per_100 as (
    select
        diagnosis,
        state_group,
        100.0 * sum(reason_episodes) / sum(patients) as episodes_per_100
    from reasons
    group by diagnosis, state_group
)

select
    diagnosis,
    round(max(episodes_per_100) filter (state_group = 1)) as fewest,
    round(max(episodes_per_100) filter (state_group = 2)) as group_2,
    round(max(episodes_per_100) filter (state_group = 3)) as group_3,
    round(max(episodes_per_100) filter (state_group = 4)) as most,
    round(max(episodes_per_100) filter (state_group = 4) - max(episodes_per_100) filter (state_group = 1)) as extra
from per_100
group by diagnosis
order by extra desc
