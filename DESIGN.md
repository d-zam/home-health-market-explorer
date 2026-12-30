# Design decisions

The main choices in this project, why I made them, and what would change my mind.

# The county comparison

## 1. Counties are compared with their own state

Home health use ranges from 3.4% of people on Original Medicare in Montana to 11.9% in Florida. Medicaid rules and other policies differ by state too. Against a national average, a county could stand out just for being in a low-use state.

So `county_need_vs_use` compares each county with its state's rate.

**Trade-off:** a state that is low everywhere doesn't stand out. The table keeps the national rates too, so that question can still be asked.

## 2. A county stands out at 20% above and 20% below

Difficulty has to be at least 20% above the state's rate, and use at least 20% below it. The cutoff is a judgment call, so I checked how much it matters:

| Cutoff | Counties that stand out |
|---|---|
| 10% | 276 |
| 20% | 126 |
| 30% | 53 |

At 20%, both differences are big enough to matter, and the list is short enough to act on. The cutoff is one setting in `dbt_project.yml`, so it can change without editing the SQL.

## 3. The score is a ratio of two ratios

The map needs one number per county. The score divides how use compares with the state by how difficulty compares with the state, times 100. At 100, use is in line with difficulty. At 50, it's about half of what you'd expect.

The score and the 20% rule answer different questions. In Philadelphia, use is above the state's rate, but difficulty is nearly double it, so the county scores 62 and doesn't stand out.

## 4. Uncertain counties are left out, not guessed

Difficulty comes from a survey, and small counties have few answers. A county isn't compared when the margin of error is more than half the estimate. CMS also hides use in some counties.

| Status | Counties |
|---|---|
| Compared | 2,445 |
| Survey estimate too uncertain | 546 |
| Use hidden by CMS | 152 |
| No use data (DC and Puerto Rico) | 79 |
| No difficulty data (U.S. Virgin Islands) | 3 |

Every county stays in the table with its status, so nothing disappears without a reason. Counties that stand out also have an `evidence` column. It says "stronger" when difficulty is above the state's rate even after the margin of error, which is true for 45 of the 126.

## 5. Need is not the same as unmet need

The survey says how many people have difficulty. CMS says how many used home health. Nothing connects the two for any one person, and they cover different groups: everyone 65 and over, and people of any age on Original Medicare.

So the website says "difficulty," and describes a low score as a reason to look closer. The data can't show that anyone is going without care.

**What would change this:** person-level data, such as claims linked to assessments.

## 6. Difficulty comes from the Census Bureau, not the CDC

I started with CDC PLACES, which estimates the same kind of difficulty for all adults. I switched to the American Community Survey for two reasons:

- **The CDC release has no data for Pennsylvania or Kentucky.** The Census covers both.
- **The Census breaks results out by age.** I could limit it to people 65 and over, who are most of Medicare.

**Trade-off:** the Census pools five years of answers, 2020 to 2024, so it can miss a recent change. The use data covers 2024 only.

# The data model

## 7. Agencies and states are separate tables

The source mixes agency, state, and national rows in one table. An agency is a provider, and each state has many of them. Querying that table safely means filtering on the level every time, and one missed filter counts the same care more than once.

I split it into `fct_agency_year` and `fct_state_year`, so each table has one consistent grain. A `unique` test on each key enforces it.

**Trade-off:** two tables to maintain, with mostly the same columns.

## 8. Patient counts are never added up across agencies

CMS counts distinct patients at each agency. Someone who uses two agencies is counted at both, and there are no patient IDs to remove the duplicates.

I compared the sum of agencies with the CMS state totals (`checks/reconcile_agency_to_state.sql`):

| | Sum of agencies, as a percent of the state total |
|---|---|
| Episodes and payments | 99.1% to 100% |
| Patients | 101.9% to 116.1% |

Episodes and payments can be summed. Patients can't, so state patient counts come from the CMS state rows.

**Known gap:** the semantic layer doesn't block someone from summing patients across states. The metric descriptions warn against it.

## 9. Hidden values become NULL, not 0

Some percentages arrive as `*` or `+` instead of a number. `NULL` means the value isn't available. A 0 is a real data point, and it would skew averages and report something CMS never said.

For the dual-eligible percentage, about 27% of rows are affected, so I keep the original symbol in its own column. The CMS data dictionary doesn't define either symbol, so I record them without guessing what they mean.

Counts and payments use `cast`, which fails on bad data. Only the columns likely to hold symbols use `try_cast`.

## 10. Diagnoses are rows, not columns

CMS sends the main reason for care as 15 separate percent columns. I turned them into rows in `stg_cms__diagnoses`, so reasons can be ranked and compared without naming all 15 every time.

`fct_state_diagnosis_year` then converts each percent into episodes per 100 patients. The conversion matters. The injury *share* of episodes falls sharply in states with more care, which looks like those states neglect injuries. The number of injury episodes per patient barely changes. The share only shrinks because there is more of everything else.

**Trade-off:** CMS rounds the percents to whole numbers, so the episode counts are estimates.

## 11. Metrics are defined in a semantic layer

A semantic layer gives each metric one source of truth. The definition lives upstream, so everyone who needs payment per patient gets the same number, whichever report they use.

The ratios aren't stored in the fact tables, because averaging a stored ratio gives the wrong answer at a higher level. MetricFlow divides the totals when the query runs.

The website's metric queries are generated by MetricFlow, so the site and the definitions can't drift apart between exports.

**Known gap:** the metrics cover states only. The county comparison is a table, because its cutoff and status rules don't fit a single ratio.

## 12. The website uses exported files, not a live database

The data is small, public, and updated about once a year. The site loads CSV files into DuckDB in the visitor's browser, so there is no server to pay for or secure.

**What would change this:** private data, larger tables, or frequent updates. Then the site should query a warehouse, with logins and access controls.

## 13. Quality ratings are loaded, but left out of the findings

I joined CMS quality ratings to the agencies to ask whether more care goes with better results. I left the comparison out for three reasons:

- **The years don't match.** The ratings cover 2025, and the care data covers 2024.
- **The differences were small.** Walking scores differed by a few points between groups of agencies.
- **It raised a question this data can't answer.** Something would have to explain *why* quality differs, such as staffing or how agencies are run, and neither source has that.

The model and queries are still in the project, so the work can continue with ratings from the right year.

## 14. The fetch scripts share a helper, not each other

The CMS, Census, and CDC APIs each send data differently, but all of them need the same retry logic. I put that in `api_helpers.py`, and each fetch script imports it.

I could have had one script import from the other. That would make it depend on code written for a different API, so a change to one could break the other for no good reason. With a helper, each script owns what is specific to its API.

**Trade-off:** a mistake in the helper affects every script, so it should stay small and only hold what they truly share.

## Naming

Columns are renamed once, in staging, to full words. Names say what a value is: `_count`, `_amount`, `_percentage`, `_id`.

## What's next

- **Look closer at one cluster,** starting with eastern Kentucky: how many agencies serve it, and how far they travel.
- **Add Medicare Advantage** if CMS publishes home health use by county for it. In counties where most people have those plans, this data shows a small part of the picture.
- **Find quality ratings that cover 2024,** then ask whether quality varies with the number of agencies per patient, or with the conditions an agency treats.
- **Load 2014 to 2023** to show how care has changed. The definition of an episode needs checking first, because a change in Medicare's payment periods could look like growth.
- **Schedule the pipeline** with GitHub Actions. The API address always points to the latest year, so the year shown on the site needs to come from the data.
- **Turn the reconciliation query into a test** once there is more than one year.
