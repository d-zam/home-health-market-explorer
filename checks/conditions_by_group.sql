-- Do agencies with more episodes per patient treat different conditions?
-- Uses the same agencies and the same four groups as care_and_outcomes.sql.
-- Averages skip hidden values. The last column shows how much is hidden.
with agencies as (
    select
        f.*,
        1.0 * f.total_episode_count / f.beneficiary_distinct_count as episodes_per_patient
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

-- One row per agency and condition, so each average is written only once
conditions as (
    unpivot (
        select
            episode_group,
            beneficiary_distinct_count as patients,
            total_episode_count as episodes,
            coalesce(beneficiary_dementia_percentage, -1) as dementia,
            coalesce(beneficiary_heart_failure_percentage, -1) as heart_failure,
            coalesce(beneficiary_stroke_percentage, -1) as stroke,
            coalesce(episode_skin_musculoskeletal_percentage, -1) as skin_musculoskeletal,
            coalesce(episode_injury_percentage, -1) as injury,
            coalesce(episode_circulatory_percentage, -1) as circulatory
        from grouped
    )
    on dementia, heart_failure, stroke, skin_musculoskeletal, injury, circulatory
    into name condition value pct
),

weighted as (
    select
        *,
        -- Conditions are a percent of patients. Reasons for care are a percent of episodes.
        case when condition in ('dementia', 'heart_failure', 'stroke') then patients else episodes end as weight
    from conditions
)

select
    case when condition in ('dementia', 'heart_failure', 'stroke') then 'Patients with' else 'Episodes for' end as measure,
    condition,
    round(sum(pct * weight) filter (episode_group = 1 and pct >= 0) / sum(weight) filter (episode_group = 1 and pct >= 0), 1) as group_1,
    round(sum(pct * weight) filter (episode_group = 2 and pct >= 0) / sum(weight) filter (episode_group = 2 and pct >= 0), 1) as group_2,
    round(sum(pct * weight) filter (episode_group = 3 and pct >= 0) / sum(weight) filter (episode_group = 3 and pct >= 0), 1) as group_3,
    round(sum(pct * weight) filter (episode_group = 4 and pct >= 0) / sum(weight) filter (episode_group = 4 and pct >= 0), 1) as group_4,
    round(100.0 * sum(weight) filter (pct < 0) / sum(weight), 1) as hidden_pct
from weighted
group by measure, condition
order by measure desc, condition
