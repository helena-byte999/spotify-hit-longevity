-- =============================================================
-- Q2. How many distinct songs are there?
-- Purpose: check how songs are identified, and whether one
--          song can have several IDs (uris).
-- Tables:  charts.songs_daily, charts.songs
-- =============================================================

-- 2a. Distinct song IDs that appear in the charts
SELECT COUNT(DISTINCT uri) AS distinct_uris
FROM `ena-spoticharts.charts.songs_daily`;

-- 2b. Songs in the songs table (one row per song)
SELECT COUNT(*) AS songs
FROM `ena-spoticharts.charts.songs`;

-- 2c. Examples of songs with more than one ID
SELECT track_name, artist_names, all_uris
FROM `ena-spoticharts.charts.songs`
WHERE all_uris LIKE '%|%'
LIMIT 10;

-- 2d. How many songs have more than one ID
SELECT
  COUNT(*)                                           AS songs,
  COUNTIF(all_uris LIKE '%|%')                       AS songs_with_several_ids,
  ROUND(COUNTIF(all_uris LIKE '%|%') / COUNT(*) * 100, 1) AS pct_several_ids
FROM `ena-spoticharts.charts.songs`;

-- Findings:
-- - The charts contain 255,703 distinct uris, but the songs table has 218,502 songs.
-- - 30,622 songs (14%) have more than one ID, e.g. Shooter by Qlas & Blacka.
-- - So songs must be matched through all_uris before measuring chart life.
