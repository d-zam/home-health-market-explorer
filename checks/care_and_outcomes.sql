-- Do patients at agencies with more episodes per patient do better?
-- Agencies are split into four equal groups. Averages are weighted by patients.
with agencies as (
    select
        f.beneficiary_distinct_count as patients,
        1.0 * f.total_episode_count / f.beneficiary_distinct_count as episodes_per_patient,
        d.star_rating,
        d.timely_start_percentage,
        d.improved_walking_percentage
    from {{ ref('fct_agency_year') }} as f
    join {{ ref('dim_agency') }} as d on f.provider_id = d.provider_id
    where d.star_rating is not null
        and d.timely_start_percentage is not null
        and d.improved_walking_percentage is not null
),

grouped as (
    select *, ntile(4) over (order by episodes_per_patient) as episode_group
    from agencies
)

select
    episode_group,
    count(*) as agencies,
    round(min(episodes_per_patient), 1) as from_episodes,
    round(max(episodes_per_patient), 1) as to_episodes,
    round(sum(star_rating * patients) / sum(patients), 2) as stars,
    round(sum(timely_start_percentage * patients) / sum(patients), 1) as on_time_pct,
    round(sum(improved_walking_percentage * patients) / sum(patients), 1) as better_walking_pct
from grouped
group by episode_group
order by episode_group
