-- =============================================================
-- Q1a. How long does a typical UK hit last?
-- Purpose: see how total chart days are spread across UK songs.
--          Uses total days across all runs, not just the debut
--          run, because the question is about a song's whole
--          chart life. Songs already charting on 1 Jan 2017 are
--          excluded.
-- Table:   dbt_ena.mart_song_longevity
--
-- How to read it:
--   APPROX_QUANTILES(x, 100) splits songs into 100 equal slices
--   (percentiles).
--   [OFFSET(50)] = 50th percentile, the median: half of songs
--                  last less than this.
--   [OFFSET(75)] = 75% of songs last less than this.
--   [OFFSET(90)] = only the top 10% last longer than this. These
--                  are the real long-runners.
-- =============================================================

SELECT
  COUNT(*) AS songs,
  APPROX_QUANTILES(total_chart_days, 100)[OFFSET(50)] AS median_days,
  APPROX_QUANTILES(total_chart_days, 100)[OFFSET(75)] AS p75_days,
  APPROX_QUANTILES(total_chart_days, 100)[OFFSET(90)] AS p90_days
FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
WHERE region = 'gb'
  AND NOT debut_before_data;

-- FINDINGS (UK, 10,900 songs debuting since 2017)
-- Median: 6 days. 75th percentile: 38 days. 90th percentile: 168 days.
-- Most songs are short-lived; only 1 in 10 lasts more than ~5.5 months.
-- Caveat: songs still charting are counted up to 20 Nov 2026, so these are minimums.


-- Q1b. Median song lifespan by country, longest first
SELECT
  region,
  COUNT(*) AS songs,
  APPROX_QUANTILES(total_chart_days, 100)[OFFSET(50)] AS median_days,
  APPROX_QUANTILES(total_chart_days, 100)[OFFSET(90)] AS p90_days
FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
WHERE region != 'global'
  AND NOT debut_before_data
GROUP BY region
ORDER BY median_days DESC;

-- Q1b FINDINGS
-- Median song lifespan varies 10x by country: Paraguay 32 days, Luxembourg 3.
-- Longest: Latin America and South/Southeast Asia (py, id, ar, in, ph).
-- Shortest: Europe and big English-speaking markets (lu, ee, lv, ch, is; gb/us/de at 6).
-- UK ranks 61st of 70 (median 6 days). Nigeria is mid-table, ~41st (median 9 days).


-- Q1b (fair version). Lifespan vs how many new songs a chart gets per year
SELECT
  region,
  COUNT(*) AS songs,
  ROUND(DATE_DIFF(MAX(last_chart_date), MIN(first_chart_date), DAY) / 365.25, 1) AS years_of_data,
  ROUND(COUNT(*) / (DATE_DIFF(MAX(last_chart_date), MIN(first_chart_date), DAY) / 365.25)) AS new_songs_per_year,
  APPROX_QUANTILES(total_chart_days, 100)[OFFSET(50)] AS median_days
FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
WHERE region != 'global'
  AND NOT debut_before_data
GROUP BY region
ORDER BY new_songs_per_year DESC;

-- Q1b (fair version) FINDINGS
-- Strong link between churn and lifespan (Spearman correlation -0.78 across 70 countries).
-- Busiest quarter of charts: median 7 days. Quietest quarter: median 20 days.
-- Nigeria: only 4.7 years of data, but 1,045 new songs/year, almost as busy as the UK (1,103),
--   yet songs last longer (9 vs 6 days).
-- Exceptions: Luxembourg (625/yr, 3 days) and Nicaragua (436/yr, 7 days), both small markets.
-- Correlation, not cause: market size or local scenes may drive both.


-- Q1c. Share of songs in each chart-life bucket, UK vs Nigeria
SELECT
  region,
  CASE
    WHEN total_chart_days <= 7   THEN '1. 1 week or less'
    WHEN total_chart_days <= 28  THEN '2. 1-4 weeks'
    WHEN total_chart_days <= 90  THEN '3. 1-3 months'
    WHEN total_chart_days <= 365 THEN '4. 3-12 months'
    ELSE '5. Over a year'
  END AS chart_life,
  COUNT(*) AS songs,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY region) * 100, 1) AS pct
FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
WHERE region IN ('gb', 'ng')
  AND NOT debut_before_data
GROUP BY region, chart_life
ORDER BY region, chart_life;

-- Q1c FINDINGS
-- Most songs are one-week wonders: 54.4% of UK songs and 47.8% of Nigerian songs
--   last a week or less.
-- Nigeria's edge is in the middle: more songs last 1-4 weeks (20.8% vs 17.6%),
--   1-3 months (13.8% vs 11.9%) and 3-12 months (13.6% vs 12.2%).
-- Evergreens are equally rare: ~4% last over a year in both countries.
