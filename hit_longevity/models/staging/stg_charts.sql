-- One row per song, per country, per chart date.
-- Cleans the raw chart data and links every row to its song.

WITH charts AS (
  SELECT *
  FROM {{ source('charts', 'songs_daily') }}
  WHERE uri IS NOT NULL
    AND country NOT IN ('by', 'il')  -- only ~3 weeks of data (see analyses/03)
),

song_uris AS (
  SELECT *
  FROM {{ ref('stg_song_uris') }}
)

SELECT
  DATE(c.date)                     AS chart_date,
  c.country                        AS region,
  c.rank                           AS chart_rank,
  c.uri,
  COALESCE(s.track_uri, c.uri)     AS track_id,
  s.track_name                     AS title,
  s.artist_names                   AS artist,
  s.release_date,
  SUM(c.streams) OVER (
    PARTITION BY COALESCE(s.track_uri, c.uri), c.country, DATE(c.date)
  )                                AS streams,  -- add both versions' streams
  c.peak_rank,
  c.previous_rank,
  c.days_on_chart,
  c.consecutive_days,
  c.entry_status,
  CONCAT(COALESCE(s.track_uri, c.uri), '|', c.country, '|',
         CAST(DATE(c.date) AS STRING)) AS chart_row_key
FROM charts AS c
LEFT JOIN song_uris AS s
  ON c.uri = s.uri
WHERE TRUE  -- BigQuery wants a WHERE before QUALIFY
QUALIFY ROW_NUMBER() OVER (
  PARTITION BY COALESCE(s.track_uri, c.uri), c.country, DATE(c.date)
  ORDER BY c.rank
) = 1  -- if a song charted twice that day, keep its better-ranked version