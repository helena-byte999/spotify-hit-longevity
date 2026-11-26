-- =============================================================
-- Q6. How long do debut runs last in the UK vs Nigeria?
-- Purpose: compare the length of each song's first chart run,
--          and how many songs reach the top 10, in each country.
--          Songs already charting on 1 Jan 2017 are excluded.
-- Table:   dbt_ena.mart_song_longevity
-- =============================================================

SELECT
  region,
  COUNT(*) AS songs,
  APPROX_QUANTILES(debut_run_days, 2)[OFFSET(1)] AS median_debut_days,
  ROUND(AVG(debut_run_days), 1) AS avg_debut_days,
  COUNTIF(reached_top10) AS top10_songs
FROM `ena-spoticharts.dbt_ena.mart_song_longevity`
WHERE region IN ('gb', 'ng')
  AND NOT debut_before_data
GROUP BY region;

-- FINDINGS (songs debuting since 2017; excludes songs already charting on 1 Jan 2017)
-- UK: 10,900 songs, median debut run 2 days, average 24.4, 1,112 reached top 10 (10.2%).
-- NG: 4,957 songs, median debut run 6 days, average 43.4, 754 reached top 10 (15.2%).
-- Most debuts are short blips (album drops); a few long-runners pull the average up,
--   so the median is the fairer measure.
-- Nigeria's chart has less turnover: fewer songs get in, but they stay ~3x longer (median 6 vs 2 days).
-- Caveat: debuts still running are undercounted; survival curves (Part 6) fix this.
