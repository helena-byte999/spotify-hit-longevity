-- One row per song per country: how long it lasted on the chart.
-- This is the final table for the dashboard and survival analysis.

WITH runs AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY track_id, region ORDER BY run_start
    ) AS run_number  -- 1 = the song's debut run
  FROM {{ ref('int_chart_runs') }}
)

SELECT
  CONCAT(track_id, '|', region)             AS song_region_key,
  track_id,
  region,
  ANY_VALUE(title)                          AS title,
  ANY_VALUE(artist)                         AS artist,
  ARRAY_LENGTH(SPLIT(ANY_VALUE(artist), '|')) AS artist_count,
  ANY_VALUE(artist) LIKE '%|%'              AS has_featured_artist,
  ANY_VALUE(release_date)                   AS release_date,
  MIN(run_start)                            AS first_chart_date,
  MAX(run_end)                              AS last_chart_date,
  COUNT(*)                                  AS number_of_runs,
  SUM(run_days)                             AS total_chart_days,
  MAX(run_days)                             AS longest_run_days,
  MAX(IF(run_number = 1, run_days, NULL))   AS debut_run_days,
  MAX(IF(run_number = 1, start_rank, NULL)) AS debut_rank,
  MIN(best_rank)                            AS best_rank,
  MIN(best_rank) <= 10                      AS reached_top10,
  SUM(run_streams)                          AS total_streams,
  LOGICAL_OR(run_number = 1 AND started_before_data) AS debut_before_data,
  LOGICAL_OR(run_number = 1 AND still_charting)      AS debut_still_running,
  LOGICAL_OR(still_charting)                AS still_charting
FROM runs
GROUP BY track_id, region