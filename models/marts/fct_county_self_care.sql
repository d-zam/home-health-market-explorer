-- One row per county: how many people 65 and over have difficulty dressing or bathing.
-- Census publishes men and women separately, so they are added together here.
-- Margins of error can't be added. The Census method is to square them, add, and take the square root.
select
    county_code,
    '2020-2024' as survey_period,

    male_65_to_74_count + female_65_to_74_count
        + male_75_plus_count + female_75_plus_count as population_65_plus_count,
    male_65_to_74_difficulty + female_65_to_74_difficulty
        + male_75_plus_difficulty + female_75_plus_difficulty as self_care_difficulty_65_plus_count,
    round(sqrt(
        power(male_65_to_74_difficulty_margin, 2) + power(female_65_to_74_difficulty_margin, 2)
        + power(male_75_plus_difficulty_margin, 2) + power(female_75_plus_difficulty_margin, 2)
    )) as self_care_difficulty_65_plus_margin,

    male_65_to_74_count + female_65_to_74_count as population_65_to_74_count,
    male_65_to_74_difficulty + female_65_to_74_difficulty as self_care_difficulty_65_to_74_count,

    male_75_plus_count + female_75_plus_count as population_75_plus_count,
    male_75_plus_difficulty + female_75_plus_difficulty as self_care_difficulty_75_plus_count
from {{ ref('stg_census__self_care') }}
