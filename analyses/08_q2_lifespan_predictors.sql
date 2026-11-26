-- =============================================================
-- Q2. What predicts how long a song lasts?
-- Purpose: compare total chart life, UK vs Nigeria, by debut
--          rank (2a), reaching the top 10 (2b), featured
--          artists (2c), comebacks (2d) and instant hits vs
--          slow burners (2e). Songs already charting on
--          1 Jan 2017 are excluded.
-- Table:   dbt_ena.mart_song_longevity
-- =============================================================

-- Q2a. Does debuting high mean lasting longer?
SELECT
  region,
  CASE
    WHEN debut_rank <= 10 THEN '1. Top 10'
    WHEN debut_rank <= 50 THEN '2. 11-50'
    ELSE '3. 51-200'
  END AS debut_group,
  COUNT(*) AS songs,
  APPROX_QUANTILES(total_chart_days, 100)[OFFSET(50)] AS median_days
FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
WHERE region IN ('gb', 'ng')
  AND NOT debut_before_data
GROUP BY region, debut_group
ORDER BY region, debut_group;

-- Q2a FINDINGS
-- Debut position is the strongest signal: UK songs debuting in the top 10 last a median
--   of 69 days vs 3 days for 51-200 (~23x). Nigeria: 120 vs 5 days (~24x).
-- Nigeria's top-10 debuts last almost twice as long as the UK's (120 vs 69 days).
-- Correlation, not cause: big artists both debut high and last long.


-- Q2b. Reached the top 10 at any point, or not
SELECT region, reached_top10,
  COUNT(*) AS songs,
  APPROX_QUANTILES(total_chart_days, 100)[OFFSET(50)] AS median_days
FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
WHERE region IN ('gb', 'ng') AND NOT debut_before_data
GROUP BY region, reached_top10
ORDER BY region, reached_top10;

-- Q2b RESULTS
-- region | reached_top10 | songs | median_days
-- gb     | false         | 9,788 |   5
-- gb     | true          | 1,112 | 166
-- ng     | false         | 4,203 |   6
-- ng     | true          |   754 | 162

-- Q2b FINDINGS
-- Reaching the top 10 is a huge divide: UK top-10 songs last a median of 166 days
--   vs 5 for the rest (~33x). Nigeria: 162 vs 6 days (~27x).
-- Once a song reaches the top 10, the UK and Nigeria look the same (166 vs 162 days),
--   even though Nigeria's top-10 debuts last much longer (Q2a: 120 vs 69).
-- Caveat: this runs both ways. Songs that chart longer get more chances to reach the
--   top 10, so lasting long helps cause reaching the top 10, not only the reverse.


-- Q2c. Featured artist vs solo
SELECT region, has_featured_artist,
  COUNT(*) AS songs,
  APPROX_QUANTILES(total_chart_days, 100)[OFFSET(50)] AS median_days
FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
WHERE region IN ('gb', 'ng') AND NOT debut_before_data
GROUP BY region, has_featured_artist
ORDER BY region, has_featured_artist;

-- Q2c FINDINGS
-- Featured artists barely change lifespan: UK 7 days (featured) vs 6 (solo);
--   Nigeria 9 vs 8. Not a meaningful factor compared with debut position.
-- Nigeria's chart is far more collaborative: 46% of songs have more than one artist,
--   vs 34% in the UK.
-- 12 songs (8 UK, 4 NG) have no artist because their ID wasn't in the songs table.


-- Q2d. One run vs comeback songs (charted, dropped off, came back)
SELECT region,
  IF(number_of_runs = 1, '1. One run', '2. Came back') AS run_type,
  COUNT(*) AS songs,
  APPROX_QUANTILES(total_chart_days, 100)[OFFSET(50)] AS median_days
FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
WHERE region IN ('gb', 'ng') AND NOT debut_before_data
GROUP BY region, run_type
ORDER BY region, run_type;

-- Q2d FINDINGS
-- Songs that chart once are mostly blips: UK median 1 day, Nigeria 3.
-- Songs that came back last far longer: UK 37 days, Nigeria 49.
-- Comebacks are common: 46% of UK songs and 43% of Nigerian songs returned at least once.
-- Caveats: partly circular (more runs = more days), and even a one-day drop-off
--   counts as a new run under the current rule.


-- Q2e. Instant hits vs slow burners (top-10 songs only)
SELECT region,
  IF(debut_rank <= 10,
     '1. Instant hit (debuted top 10)',
     '2. Slow burner (climbed into top 10)') AS hit_type,
  COUNT(*) AS songs,
  APPROX_QUANTILES(total_chart_days, 100)[OFFSET(50)] AS median_days
FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
WHERE region IN ('gb', 'ng')
  AND NOT debut_before_data
  AND reached_top10
GROUP BY region, hit_type
ORDER BY region, hit_type;

-- Q2e RESULTS
-- region | hit_type                             | songs | median_days
-- gb     | 1. Instant hit (debuted top 10)      |   559 |  69
-- gb     | 2. Slow burner (climbed into top 10) |   553 | 277
-- ng     | 1. Instant hit (debuted top 10)      |   332 | 120
-- ng     | 2. Slow burner (climbed into top 10) |   422 | 193

-- Q2e FINDINGS
-- Slow burners outlast instant hits: UK 277 vs 69 days (~4x); Nigeria 193 vs 120 (~1.6x).
-- The UK splits evenly (50% instant); Nigeria has more slow burners (56%).
-- The countries flip: Nigeria's instant hits last longer (120 vs 69), but the UK's
--   slow burners do (277 vs 193).
-- Caveat: partly built in. A slow burner must stay on the chart long enough to climb,
--   so short-lived songs can only ever be instant hits.


-- =============================================================
-- Q2 ANSWER
-- Where a song enters the chart, and how it gets to the top, matters far more
-- than who's on it. Top-10 debuts last about 23 times longer than songs entering
-- below 50. Songs that climb into the top 10 last 4 times longer than songs that
-- debut there. Featured artists make almost no difference.
--
-- Median total chart days:
-- Factor                     | UK           | Nigeria       | Matters?
-- Debut top 10 vs 51-200     | 69 vs 3 days | 120 vs 5 days | A lot
-- Reached top 10 vs never    | 166 vs 5     | 162 vs 6      | A lot
-- Slow burner vs instant hit | 277 vs 69    | 193 vs 120    | Yes
-- Came back vs one run       | 37 vs 1      | 49 vs 3       | Yes, but partly circular
-- Featured artist vs solo    | 7 vs 6       | 9 vs 8        | No
-- =============================================================
