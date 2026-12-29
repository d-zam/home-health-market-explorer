-- How much of the home health population has quality data?
-- Patients are summed across agencies here, so use the percentages, not the counts.
select
    case
        when not d.has_quality_record then '1. Not in the quality list'
        when d.star_rating is null then '2. In the list, but no star rating'
        else '3. Rated'
    end as coverage,
    count(*) as agencies,
    round(avg(f.beneficiary_distinct_count)) as avg_patients,
    round(100.0 * sum(f.beneficiary_distinct_count) / sum(sum(f.beneficiary_distinct_count)) over (), 1) as pct_of_patients
from {{ ref('fct_agency_year') }} as f
join {{ ref('dim_agency') }} as d on f.provider_id = d.provider_id
group by coverage
order by coverage
