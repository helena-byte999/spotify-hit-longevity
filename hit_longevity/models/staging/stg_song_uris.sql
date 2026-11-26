-- One row per Spotify ID (uri), linked to its song's main ID (track_uri).
-- A song released as a single and on an album has several IDs;
-- this lets every chart row be matched to one song.

SELECT
  uri,
  track_uri,
  track_name,
  artist_names,
  DATE(release_date) AS release_date
FROM {{ source('charts', 'songs') }},
UNNEST(SPLIT(all_uris, '|')) AS uri
