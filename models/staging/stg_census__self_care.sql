-- One row per county. People 65 and over, and how many have difficulty dressing or bathing.
-- "count" is everyone in the group. "difficulty" is how many said yes.
-- Each number is a survey estimate, and "margin" is its margin of error.
select
    county_code,
    county_name,

    -- men, 65 to 74
    cast(male_65_to_74_total as integer) as male_65_to_74_count,
    cast(male_65_to_74_total_margin as integer) as male_65_to_74_count_margin,
    cast(male_65_to_74_difficulty as integer) as male_65_to_74_difficulty,
    cast(male_65_to_74_difficulty_margin as integer) as male_65_to_74_difficulty_margin,

    -- men, 75 and over
    cast(male_75_plus_total as integer) as male_75_plus_count,
    cast(male_75_plus_total_margin as integer) as male_75_plus_count_margin,
    cast(male_75_plus_difficulty as integer) as male_75_plus_difficulty,
    cast(male_75_plus_difficulty_margin as integer) as male_75_plus_difficulty_margin,

    -- women, 65 to 74
    cast(female_65_to_74_total as integer) as female_65_to_74_count,
    cast(female_65_to_74_total_margin as integer) as female_65_to_74_count_margin,
    cast(female_65_to_74_difficulty as integer) as female_65_to_74_difficulty,
    cast(female_65_to_74_difficulty_margin as integer) as female_65_to_74_difficulty_margin,

    -- women, 75 and over
    cast(female_75_plus_total as integer) as female_75_plus_count,
    cast(female_75_plus_total_margin as integer) as female_75_plus_count_margin,
    cast(female_75_plus_difficulty as integer) as female_75_plus_difficulty,
    cast(female_75_plus_difficulty_margin as integer) as female_75_plus_difficulty_margin

from {{ source('census', 'self_care_county') }}
