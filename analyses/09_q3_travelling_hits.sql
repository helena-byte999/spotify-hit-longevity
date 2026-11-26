-- =============================================================
-- Q3. How do hits travel between countries?
-- Purpose: for songs that chart in many countries, find which
--          countries get them first. Songs already charting on
--          1 Jan 2017 are excluded.
-- Table:   dbt_ena.mart_song_longevity
-- =============================================================

-- Q3a. Which countries get travelling hits first?
WITH song_country AS (
  -- one row per song per country, with the date it first charted there
  SELECT track_id, title, artist, region, first_chart_date
  FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
  WHERE region != 'global'
    AND NOT debut_before_data
),

lags AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY track_id) AS countries,
    DATE_DIFF(first_chart_date,
              MIN(first_chart_date) OVER (PARTITION BY track_id), DAY) AS lag_days
  FROM song_country
),

travelling AS (
  SELECT *,
    COUNTIF(lag_days = 0) OVER (PARTITION BY track_id) AS first_countries
  FROM lags
  WHERE countries >= 10
  QUALIFY MAX(lag_days) OVER (PARTITION BY track_id) > 0  -- drop same-day global releases
)

SELECT
  region,
  COUNTIF(lag_days = 0) AS times_first,
  COUNTIF(lag_days = 0 AND first_countries = 1) AS times_only_first,
  COUNT(*) AS travelling_songs_charted
FROM travelling
GROUP BY region
ORDER BY times_only_first DESC
LIMIT 15;

-- Q3a FINDINGS (songs charting in 10+ countries, excluding same-day global releases)
-- The US is the biggest launchpad: first or tied first for 60% of travelling songs it
--   charted, and first on its own 195 times.
-- UK is 3rd for solo firsts (104); first or tied first for 53% of its travelling songs.
-- Latin hubs start their own trends: Mexico, Spain, Dominican Republic, Chile, Colombia.
-- New Zealand is 2nd for solo firsts (144): possibly time zones, needs checking.
-- Most hits launch in several countries at once; a single country starting a trend is rare.

-- Q3b. How late do travelling hits reach the UK and Nigeria?
WITH song_country AS (
  SELECT track_id, title, artist, region, first_chart_date
  FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
  WHERE region != 'global'
    AND NOT debut_before_data
),

lags AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY track_id) AS countries,
    DATE_DIFF(first_chart_date,
              MIN(first_chart_date) OVER (PARTITION BY track_id), DAY) AS lag_days
  FROM song_country
),

travelling AS (
  SELECT *,
    COUNTIF(lag_days = 0) OVER (PARTITION BY track_id) AS first_countries
  FROM lags
  WHERE countries >= 10
  QUALIFY MAX(lag_days) OVER (PARTITION BY track_id) > 0  -- drop same-day global releases
)

SELECT
  region,
  COUNT(*) AS travelling_songs,
  ROUND(COUNTIF(lag_days = 0) / COUNT(*) * 100, 1) AS pct_first_or_tied,
  -- median and p90 delay, counting only songs that arrived late
  APPROX_QUANTILES(IF(lag_days > 0, lag_days, NULL), 100)[OFFSET(50)] AS median_lag_when_late,
  APPROX_QUANTILES(IF(lag_days > 0, lag_days, NULL), 100)[OFFSET(90)] AS p90_lag_when_late
FROM travelling
WHERE region IN ('gb', 'ng')
GROUP BY region;

-- Q3b FINDINGS (songs charting in 10+ countries, excluding same-day global releases)
-- Nigeria's chart is mostly local: only 415 of its 4,957 songs (8%) travelled to 10+
--   countries, vs 39% of UK chart songs.
-- When a travelling hit charts in Nigeria, it often charts there on day one (59% first
--   or tied first, UK 52.8%), but these are mostly big global releases (US pop, K-pop),
--   not Nigerian exports (see Q3c).
-- Late arrivals: median 13 days to reach the UK, 29 days to reach Nigeria.
-- The 90th percentiles (UK 451, NG 1,956 days) reflect viral revivals and Nigeria
--   joining the data in 2022, not real travel times.

-- Q3c. Which hits started in Nigeria and travelled?
WITH song_country AS (
  SELECT track_id, title, artist, region, first_chart_date
  FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
  WHERE region != 'global'
    AND NOT debut_before_data
),

lags AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY track_id) AS countries,
    DATE_DIFF(first_chart_date,
              MIN(first_chart_date) OVER (PARTITION BY track_id), DAY) AS lag_days
  FROM song_country
),

travelling AS (
  SELECT *,
    COUNTIF(lag_days = 0) OVER (PARTITION BY track_id) AS first_countries
  FROM lags
  WHERE countries >= 10
  QUALIFY MAX(lag_days) OVER (PARTITION BY track_id) > 0  -- drop same-day global releases
)

SELECT
  title,
  artist,
  MAX(countries) AS countries_reached,
  MIN(first_chart_date) AS first_charted
FROM travelling
WHERE track_id IN (
  -- songs where Nigeria was first or tied first
  SELECT track_id FROM travelling
  WHERE region = 'ng' AND lag_days = 0
)
GROUP BY title, artist
ORDER BY countries_reached DESC
LIMIT 15;

-- Q3c FINDINGS
-- Songs where Nigeria was first or tied first are mostly global releases (The Weeknd,
--   Kendrick Lamar, Doja Cat, Jimin) landing in many countries on day one.
-- Among these, Nigerian artists' biggest travellers came through global collaborations:
--   Rema & Selena Gomez "Calm Down" (65 countries), Shakira & Burna Boy "Dai Dai" (65).
-- Lesson: "tied first" inflates; "first on its own" is the fairer test (Q3d).

-- Q3d. Songs that charted in Nigeria before anywhere else, then travelled
WITH song_country AS (
  SELECT track_id, title, artist, region, first_chart_date
  FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
  WHERE region != 'global'
    AND NOT debut_before_data
),

lags AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY track_id) AS countries,
    DATE_DIFF(first_chart_date,
              MIN(first_chart_date) OVER (PARTITION BY track_id), DAY) AS lag_days
  FROM song_country
),

travelling AS (
  SELECT *,
    COUNTIF(lag_days = 0) OVER (PARTITION BY track_id) AS first_countries
  FROM lags
  WHERE countries >= 10
  QUALIFY MAX(lag_days) OVER (PARTITION BY track_id) > 0  -- drop same-day global releases
)

SELECT
  title,
  artist,
  MAX(countries) AS countries_reached,
  MIN(first_chart_date) AS first_charted
FROM travelling
WHERE track_id IN (
  -- songs where Nigeria was the only first country
  SELECT track_id FROM travelling
  WHERE region = 'ng' AND lag_days = 0 AND first_countries = 1
)
GROUP BY title, artist
ORDER BY countries_reached DESC
LIMIT 15;

-- Q3d FINDINGS (songs that charted in Nigeria before any other country)
-- 13 of the top 15 are by African artists: the travelling hits Nigeria launches are
--   almost all Afrobeats and African music.
-- Biggest: Rema & Selena Gomez "Calm Down" (65 countries). Burna Boy has 5 of the 15.
-- Nigeria also launched South African Tyla's "Water" (49 countries): a launchpad for
--   African music, not just Nigerian artists.
-- Global collaborations travel furthest (Selena Gomez, Justin Bieber, Ed Sheeran);
--   solo songs reach ~19-23 countries.
-- Oddities: Lil Uzi Vert and NF songs also charted in Nigeria first (likely a release-time quirk).

-- =============================================================
-- Q3 ANSWER
-- Most global hits launch in several countries on the same day. When one country leads
-- on its own, it's usually the US, then New Zealand (possibly a time-zone effect) and
-- the UK, with Latin hubs like Mexico starting their own trends. When a hit reaches the
-- UK late, the median wait is 13 days. Nigeria is mostly a local chart, but it's a
-- launchpad for African music: songs like Rema's "Calm Down" and Tyla's "Water"
-- charted there first before reaching 49-65 countries.
-- =============================================================
