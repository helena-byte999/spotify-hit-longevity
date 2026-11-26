-- =============================================================
-- Q3. Does every country have a chart every day?
-- Purpose: find missing chart days before measuring chart life.
-- Table:   charts.songs_daily
-- =============================================================

SELECT
  country,
  MIN(date)                                   AS first_date,
  MAX(date)                                   AS last_date,
  COUNT(DISTINCT date)                        AS chart_days,
  DATE_DIFF(MAX(date), MIN(date), DAY) + 1    AS days_in_range,
  DATE_DIFF(MAX(date), MIN(date), DAY) + 1
    - COUNT(DISTINCT date)                    AS missing_days,
  ROUND(COUNT(*) / COUNT(DISTINCT date), 1)   AS avg_songs_per_day
FROM `ena-spoticharts.charts.songs_daily`
GROUP BY country
ORDER BY missing_days DESC;

-- Findings:
-- - 71 of 73 charts have no missing days. Only by (Belarus) and il (Israel)
--   have gaps, and both only cover ~3 weeks in Feb-Mar 2026, so they'll
--   be excluded.
-- - All other charts are complete, so gaps won't break a song's run.
-- - Most charts have ~200 songs a day, but small markets have shorter
--   charts: lu 46.7, ee 117.9, bg 129.1, is 130.3, ni 137.2, lv 139.1,
--   lt 144.8. So rank comparisons across countries need care.
-- - Start dates differ (e.g. ng and kz from Feb 2022, za from Apr 2018,
--   in from Feb 2019), so each country needs its own start date when
--   handling censoring.
