-- One row per home health agency. CMS sends a dash (-) when there is no value.
select
    cms_certification_number_ccn as provider_id,
    type_of_ownership as ownership_type,
    cast(strptime(nullif(certification_date, '-'), '%m/%d/%Y') as date) as certification_date,

    -- overall rating, from 1 to 5 stars
    cast(nullif(quality_of_patient_care_star_rating, '-') as decimal(2, 1)) as star_rating,
    nullif(footnote_for_quality_of_patient_care_star_rating, '-') as star_rating_footnote,

    -- how often care started on time
    cast(nullif(how_often_the_home_health_team_began_their_patients_care_in_d440, '-') as decimal(5, 2)) as timely_start_percentage,

    -- how often patients got better
    cast(nullif(how_often_patients_got_better_at_walking_or_moving_around, '-') as decimal(5, 2)) as improved_walking_percentage,
    cast(nullif(how_often_patients_got_better_at_getting_in_and_out_of_bed, '-') as decimal(5, 2)) as improved_bed_transfer_percentage,
    cast(nullif(how_often_patients_got_better_at_bathing, '-') as decimal(5, 2)) as improved_bathing_percentage,
    cast(nullif(how_often_patients_breathing_improved, '-') as decimal(5, 2)) as improved_breathing_percentage,
    cast(nullif(how_often_patients_got_better_at_taking_their_drugs_correct_bd88, '-') as decimal(5, 2)) as improved_medication_percentage

from {{ source('cms', 'home_health_quality') }}