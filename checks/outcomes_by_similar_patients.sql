-- Among agencies with similar patients, does more care still go with lower walking scores?
-- Agencies are first split into three groups by dementia share, then compared by episodes per patient.
-- Averages are weighted by patients.
with agencies as (
    select
        f.beneficiary_distinct_count as patients,
        1.0 * f.total_episode_count / f.beneficiary_distinct_count as episodes_per_patient,
        f.beneficiary_dementia_percentage as dementia_pct,
        d.improved_walking_percentage as walking_pct
    from {{ ref('fct_agency_year') }} as f
    join {{ ref('dim_agency') }} as d on f.provider_id = d.provider_id
    where d.star_rating is not null
        and d.timely_start_percentage is not null
        and d.improved_walking_percentage is not null
),

grouped as (
    select *, ntile(4) over (order by episodes_per_patient) as episode_group
    from agencies
),

-- Agencies with a hidden dementia share can't be compared, so they drop out here
comparable as (
    select *, ntile(3) over (order by dementia_pct) as dementia_group
    from grouped
    where dementia_pct is not null
)

select
    case dementia_group when 1 then 'low' when 2 then 'middle' else 'high' end as dementia_share,
    episode_group,
    count(*) as agencies,
    round(sum(dementia_pct * patients) / sum(patients), 1) as dementia_pct,
    round(sum(walking_pct * patients) / sum(patients), 1) as better_walking_pct
from comparable
group by dementia_group, episode_group
order by dementia_group, episode_group
