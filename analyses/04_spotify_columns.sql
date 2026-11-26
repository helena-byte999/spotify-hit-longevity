-- =============================================================
-- Q4. What do Spotify's ready-made columns mean?
-- Purpose: understand days_on_chart, consecutive_days,
--          previous_rank and entry_status before using them.
--          4a picks one long-charting song per country (UK,
--          Nigeria); 4b-4c follow each song's full history.
-- Tables:  charts.songs_daily, charts.songs
-- =============================================================

-- 4a. Longest-charting songs in the UK and Nigeria (IDs merged)
WITH uri_map AS (
  SELECT uri, track_uri, track_name, artist_names
  FROM `ena-spoticharts.charts.songs`,
  UNNEST(SPLIT(all_uris, '|')) AS uri
)
SELECT
  d.country,
  m.track_uri,
  m.track_name,
  m.artist_names,
  COUNT(DISTINCT d.date) AS chart_days
FROM `ena-spoticharts.charts.songs_daily` AS d
LEFT JOIN uri_map AS m
  ON d.uri = m.uri
WHERE d.country IN ('gb', 'ng')
GROUP BY d.country, m.track_uri, m.track_name, m.artist_names
QUALIFY ROW_NUMBER() OVER (PARTITION BY d.country ORDER BY COUNT(DISTINCT d.date) DESC) <= 5
ORDER BY d.country, chart_days DESC;

-- Findings (4a):
-- - The UK's longest-charting song is "Mr. Brightside" by The Killers:
--   3,607 of 3,611 chart days, missing only 4 days in almost 10 years.
-- - The UK top 5 are all older guitar singalongs released years before
--   the data starts (Oasis, Vance Joy, The Kooks, Arctic Monkeys):
--   catalogue songs, not new hits.
-- - Nigeria's longest is "Terminator" by Asake: 1,547 of 1,735 chart days
--   (89%). Asake is on 3 of Nigeria's top 5.
-- - Two of Nigeria's top 5 are cross-border collaborations:
--   "WAIT FOR U" (Future, Drake, Tems) and "Location" (Dave, Burna Boy).
-- - No song is in both countries' top 5.
-- - The UK's top songs were already charting on day 1 and still are, so
--   their real chart life is longer than the data shows (censoring).
-- - Note: Nigeria's chart starts in Feb 2022, so its maximum is 1,735
--   days vs 3,611 for the UK.

-- 4b. Full chart history of one song (all its IDs) - UK
SELECT d.date, d.uri, d.rank, d.previous_rank, d.days_on_chart,
       d.consecutive_days, d.entry_status, d.streams
FROM `ena-spoticharts.charts.songs_daily` AS d
WHERE d.country = 'gb'
  AND d.uri IN (
    SELECT uri
    FROM `ena-spoticharts.charts.songs`,
    UNNEST(SPLIT(all_uris, '|')) AS uri
    WHERE track_uri = 'spotify:track:003vvx7Niy0yvhvHt4a68B'
  )
ORDER BY d.date;

-- Findings (4b, Mr. Brightside, UK):
-- - days_on_chart starts at 1 on 1 Jan 2017 (marked NEW_ENTRY), even though
--   the song was released years earlier, so it understates chart life for
--   older songs. I calculate chart life myself instead.
-- - days_on_chart = total days on the chart: it continues after a gap.
--   consecutive_days = current unbroken run: it resets to 1 after a gap.
-- - previous_rank = -1 means the song wasn't on the chart the day before
--   (NEW_ENTRY or RE_ENTRY).
-- - The song dropped off on 24-25 Dec 2018 and re-entered on 26 Dec at #105,
--   and fell to #192 on 25 Dec 2017: Christmas songs push even evergreens
--   off the chart.
-- - The chart uses a different ID (7oK9VyNz...) from the songs table's main
--   ID (003vvx7N...), confirming IDs must be merged through all_uris.
-- - Streams usually run 65k-100k a day, jump on Fridays, and peaked at
--   165,005 on New Year's Eve 2018 (in the rows checked).
-- - Note: this export covers 1 Jan 2017 to 6 Jun 2019 (885 of 3,607 days).

-- 4c. Full chart history of one song (all its IDs) - Nigeria
SELECT d.date, d.uri, d.rank, d.previous_rank, d.days_on_chart,
       d.consecutive_days, d.entry_status, d.streams
FROM `ena-spoticharts.charts.songs_daily` AS d
WHERE d.country = 'ng'
  AND d.uri IN (
    SELECT uri
    FROM `ena-spoticharts.charts.songs`,
    UNNEST(SPLIT(all_uris, '|')) AS uri
    WHERE track_uri = 'spotify:track:4vI2KCvXTAPR3vfiWg1J78'
  )
ORDER BY d.date;

-- Findings (4c, Terminator, Nigeria):
-- - Debuted at #37 on 18 Aug 2022 (7,789 streams), hit #1 the next day
--   (157,522 streams, the highest in the rows checked) and held #1 for 19
--   of its first 20 full days (23 days at #1 in total).
-- - On 8 Sep 2022 the chart switched from the single's ID (4vI2KCvX...) to
--   the album version's (5ycsqezu...), and streams jumped to 107,474.
--   days_on_chart and consecutive_days carried on, so the dataset tracks
--   the song, but counting by raw uri would split this hit in two.
-- - It never left the chart between Aug 2022 and Jan 2025 (889 days in a
--   row); it was top 10 until early Feb 2023, then mostly #30-#60.
-- - At similar ranks, daily streams roughly doubled from 2023 to mid-2024,
--   probably because Nigeria's Spotify market grew. Rank is fairer than
--   streams for comparing across years.
-- - No Christmas drop in Nigeria: streams rose on 25 Dec 2024 (52,433),
--   unlike the UK, where Christmas songs pushed Mr. Brightside off.
-- - Note: this export covers 18 Aug 2022 to 22 Jan 2025 (889 of 1,547 days).

-- 4d. What entry_status means, compared across the UK and Nigeria
SELECT country, entry_status, COUNT(*) AS rows_count
FROM `ena-spoticharts.charts.songs_daily`
WHERE country IN ('gb', 'ng')
GROUP BY country, entry_status
ORDER BY country, rows_count DESC;

-- Findings (4d):
-- - TODO: run the query and write up what it shows.
