-- One row per agency that had Medicare home health patients.
-- Descriptions come from the agency's most recent year. Quality ratings are the current ones.
with latest_year as (
    select *
    from {{ ref('fct_agency_year') }}
    qualify row_number() over (partition by provider_id order by year desc) = 1
)

select
    a.provider_id,
    a.provider_name,
    a.provider_city,
    a.state,
    a.provider_zip,
    q.provider_id is not null as has_quality_record,
    q.ownership_type,
    q.certification_date,
    q.star_rating,
    q.star_rating_footnote,
    q.timely_start_percentage,
    q.improved_walking_percentage,
    q.improved_bed_transfer_percentage,
    q.improved_bathing_percentage,
    q.improved_breathing_percentage,
    q.improved_medication_percentage
from latest_year as a
left join {{ ref('stg_cms__agency_quality') }} as q
    on a.provider_id = q.provider_id
