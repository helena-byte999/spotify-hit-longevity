-- =============================================================
-- Bonus. Which songs have charted longest worldwide?
-- Purpose: find the top 10 songs by total days on the global
--          chart, with each song's IDs merged through all_uris.
-- Tables:  charts.songs_daily, charts.songs
-- =============================================================

-- Top 10 longest-running songs on the worldwide chart (IDs merged)
WITH uri_map AS (
  SELECT uri, track_uri, track_name, artist_names, release_date
  FROM `ena-spoticharts.charts.songs`,
  UNNEST(SPLIT(all_uris, '|')) AS uri
)
SELECT
  m.track_name,
  m.artist_names,
  m.release_date,
  COUNT(DISTINCT d.date) AS chart_days
FROM `ena-spoticharts.charts.songs_daily` AS d
LEFT JOIN uri_map AS m
  ON d.uri = m.uri
WHERE d.country = 'global'
GROUP BY m.track_uri, m.track_name, m.artist_names, m.release_date
ORDER BY chart_days DESC
LIMIT 10;

-- Findings:
-- - TODO: run the query and write up what it shows.
