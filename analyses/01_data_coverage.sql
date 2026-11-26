-- =============================================================
-- Q1. What does the data cover?
-- Purpose: check the date range, size and number of countries
--          before any analysis.
-- Table:   ena-spoticharts.charts.songs_daily
-- =============================================================

-- 1a. Overview: date range, total rows and number of charts
SELECT
  MIN(date)               AS first_date,
  MAX(date)               AS last_date,
  COUNT(*)                AS total_rows,
  COUNT(DISTINCT country) AS countries
FROM `ena-spoticharts.charts.songs_daily`;

-- 1b. Rows per country, to spot the worldwide chart
--     and countries that joined later
SELECT
  country,
  COUNT(*) AS rows_count
FROM `ena-spoticharts.charts.songs_daily`
GROUP BY country
ORDER BY country;

-- Findings:
-- - Data runs from 2017-01-01 to 2026-11-20: 45.3 million rows across 73 charts
--   (72 countries plus the worldwide chart).
-- - The worldwide chart's code is 'global'.
-- - Countries with far fewer rows (e.g. ng, za, eg) joined Spotify's charts later,
--   so comparisons across countries need to account for different time spans.
