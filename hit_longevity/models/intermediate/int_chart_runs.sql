-- One row per chart run: an unbroken stretch of days a song spent
-- on one country's chart. Dropping off and coming back = a new run.

WITH numbered AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY track_id, region ORDER BY chart_date
    ) AS day_number
  FROM {{ ref('stg_charts') }}
),

grouped AS (
  SELECT
    *,
    DATE_SUB(chart_date, INTERVAL day_number DAY) AS run_group  -- same value = same run
  FROM numbered
),

region_dates AS (
  SELECT region,
         MIN(chart_date) AS first_data_date,
         MAX(chart_date) AS last_data_date
  FROM {{ ref('stg_charts') }}
  GROUP BY region
)

SELECT
  g.track_id,
  g.region,
  ANY_VALUE(g.title)        AS title,
  ANY_VALUE(g.artist)       AS artist,
  ANY_VALUE(g.release_date) AS release_date,
  MIN(g.chart_date)         AS run_start,
  MAX(g.chart_date)         AS run_end,
  COUNT(*)                  AS run_days,
  MIN(g.chart_rank)         AS best_rank,
  ARRAY_AGG(g.chart_rank ORDER BY g.chart_date LIMIT 1)[OFFSET(0)] AS start_rank,
  SUM(g.streams)            AS run_streams,
  MIN(g.chart_date) = r.first_data_date AS started_before_data,  -- left-censored
  MAX(g.chart_date) = r.last_data_date  AS still_charting,       -- right-censored
  CONCAT(g.track_id, '|', g.region, '|', CAST(MIN(g.chart_date) AS STRING)) AS run_key
FROM grouped AS g
JOIN region_dates AS r
  ON g.region = r.region
GROUP BY g.track_id, g.region, g.run_group, r.first_data_date, r.last_data_date