-- One row per county: does home health use keep up with need?
-- Each county is compared with its own state, because Medicaid rules and other policies differ by state.
-- The cutoff is set in dbt_project.yml.
{% set cutoff = var('need_vs_use_cutoff') %}

with counties as (
    select
        d.county_code,
        d.county_name,
        d.state,
        n.population_65_plus_count,
        n.self_care_difficulty_65_plus_count,
        n.self_care_difficulty_65_plus_margin,
        h.year as use_year,
        h.is_home_health_hidden,
        h.home_health_user_count,
        -- Hidden counties are left out of the use rates completely
        case when not h.is_home_health_hidden then h.original_medicare_beneficiary_count end as use_base_count
    from {{ ref('dim_county') }} as d
    left join {{ ref('fct_county_self_care') }} as n
        on d.county_code = n.county_code
    left join {{ ref('fct_county_home_health_year') }} as h
        on d.county_code = h.county_code
        and h.year = (select max(year) from {{ ref('fct_county_home_health_year') }})
),

rates as (
    select
        *,
        100.0 * self_care_difficulty_65_plus_count / nullif(population_65_plus_count, 0) as need_pct,
        100.0 * self_care_difficulty_65_plus_margin / nullif(population_65_plus_count, 0) as need_margin_pct,
        100.0 * home_health_user_count / use_base_count as use_pct,

        100.0 * sum(self_care_difficulty_65_plus_count) over (partition by state)
            / sum(population_65_plus_count) over (partition by state) as state_need_pct,
        100.0 * sum(home_health_user_count) over (partition by state)
            / sum(use_base_count) over (partition by state) as state_use_pct,

        100.0 * sum(self_care_difficulty_65_plus_count) over ()
            / sum(population_65_plus_count) over () as national_need_pct,
        100.0 * sum(home_health_user_count) over ()
            / sum(use_base_count) over () as national_use_pct
    from counties
),

compared as (
    select
        *,
        case
            when need_pct is null then 'no need data'
            when is_home_health_hidden is null then 'no use data'
            when is_home_health_hidden then 'use hidden by CMS'
            when self_care_difficulty_65_plus_count = 0
                or self_care_difficulty_65_plus_margin > 0.5 * self_care_difficulty_65_plus_count
                then 'need too uncertain'
            else 'compared'
        end as comparison_status
    from rates
),

flagged as (
    select
        *,
        comparison_status = 'compared'
            and need_pct >= state_need_pct * (1 + {{ cutoff }})
            and use_pct <= state_use_pct * (1 - {{ cutoff }}) as is_high_need_low_use
    from compared
)

select
    county_code,
    county_name,
    state,
    use_year,
    population_65_plus_count,
    self_care_difficulty_65_plus_count,

    round(need_pct, 1) as need_percentage,
    round(need_margin_pct, 1) as need_margin_percentage,
    round(state_need_pct, 1) as state_need_percentage,
    round(national_need_pct, 1) as national_need_percentage,

    round(use_pct, 1) as use_percentage,
    round(state_use_pct, 1) as state_use_percentage,
    round(national_use_pct, 1) as national_use_percentage,

    -- 25 means 25 percent above the state's rate, and -25 means 25 percent below
    round(100 * (need_pct / state_need_pct - 1)) as need_vs_state_percentage,
    round(100 * (use_pct / state_use_pct - 1)) as use_vs_state_percentage,

    -- 100 means use is in line with need, compared with the state. 50 means about half as much use
    -- as need would suggest, and 200 means about twice as much.
    case
        when comparison_status = 'compared'
            then round(100 * (use_pct / state_use_pct) / (need_pct / state_need_pct))
    end as use_for_need_score,

    comparison_status,
    is_high_need_low_use,
    case
        when not is_high_need_low_use then null
        -- Still above the state's rate after allowing for the margin of error
        when need_pct - need_margin_pct > state_need_pct then 'stronger'
        else 'weaker'
    end as evidence
from flagged
