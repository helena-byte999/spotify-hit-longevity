# How long does a hit last on Spotify?

**How many days does a typical song stay in Spotify's daily Top 200, what makes some songs last longer, and how do hits travel between countries?**

I answered this with ten years of Spotify chart data (44M+ rows, 70 countries, Jan 2017 – Nov 2026), using the same tools Spotify's data teams use: **BigQuery SQL, dbt, Python and a dashboard**. I compare the **UK** and **Nigeria** throughout.

📊 **[Open the interactive dashboard](https://datastudio.google.com/reporting/04a7805d-f604-4fbb-85a2-b96f764b2ff3)**

![Survival of UK songs by debut position](images/survival_by_debut_uk.png)

---

## Key findings

1. **Most hits are gone within a week.** Half of UK chart songs drop out within **6 days**, and **54%** last a week or less. Only **1 in 10** lasts longer than **168 days**.
2. **Nigerian songs hold on longer.** Nigeria's chart gets almost as many new songs a year as the UK's (1,045 vs 1,103), yet its median song lasts **9 days vs 6**, and Nigerian songs stay **8–10 percentage points** above the UK in their first weeks.
3. **Slow burners outlast instant hits.** UK songs that **climb** into the top 10 last a median of **277 days**, **4x longer** than songs that **debut** there (69 days).
4. **Where a song enters matters far more than who's on it.** Top-10 debuts last **23x longer** than songs entering at 51–200 (69 vs 3 days). Featured artists make almost no difference (7 vs 6 days).
5. **Busier charts mean shorter lives.** Across 70 countries, the more new songs a chart gets per year, the shorter each one lasts (Spearman correlation **−0.78**). Hits last longest in Paraguay (32 days) and shortest in Luxembourg (3).
6. **Nigeria is a launchpad for African music.** 13 of the 15 biggest songs that charted in Nigeria *before anywhere else* are by African artists, including Rema & Selena Gomez's "Calm Down" (**65 countries**) and Tyla's "Water" (**49**).

---

## Data

- **Source:** [Spotify Charts Daily Updated](https://www.kaggle.com/datasets/gonzalopezgil/spotify-charts-daily-updated) on Kaggle, by Gonzalo López Gil (CC BY-SA 4.0)
- **Coverage:** the daily Top 200 for 72 country charts plus Global, 1 Jan 2017 – 20 Nov 2026
- **Excluded:** Belarus and Israel (only about 3 weeks of data each), and songs already charting on 1 Jan 2017, because their real debut can't be seen

---

## Method

```
Kaggle → Python (Colab) → BigQuery → dbt models → SQL analysis, Python survival curves, Data Studio dashboard
```

**1. Load** ([`notebooks/01_load_data.ipynb`](notebooks/01_load_data.ipynb))
Downloaded the 11 GB CSV and loaded it into BigQuery in 2-million-row chunks, keeping only the columns needed so it fits the free sandbox.

**2. Explore** ([`analyses/01`–`05`](analyses/))
Checked date coverage, missing chart days and song IDs. **14% of songs have more than one Spotify ID** (single and album versions), so IDs had to be merged before measuring anything.

**3. Model with dbt** ([`hit_longevity/`](hit_longevity/))

| Layer | Model | What it does |
|---|---|---|
| Staging | `stg_song_uris` | Maps every Spotify ID to its song's main ID |
| Staging | `stg_charts` | Cleans and renames the daily chart, merges IDs, and removes **4,202** duplicate song-days (keeping the better rank and adding both versions' streams) |
| Intermediate | `int_chart_runs` | Splits each song's chart life into unbroken **runs** using a gaps-and-islands method, with censoring flags |
| Mart | `mart_song_longevity` | One row per song per country: total days, debut rank, peak, runs, buckets and censoring flags |

**13 data tests** (unique and not-null) check the keys at every layer.

![dbt lineage graph](images/lineage.png)

**4. Analyse** ([`analyses/06`–`09`](analyses/))
SQL queries answering each question, with findings written as comments under each query.

**5. Survival analysis** ([`notebooks/02_analysis.ipynb`](notebooks/02_analysis.ipynb))
Survival curves in Python, plus a **Kaplan–Meier** estimate (lifelines) so that songs still charting count as unfinished rather than ended. It barely changed the medians, and the narrow confidence bands show the UK–Nigeria gap is real.

![Kaplan-Meier survival, UK vs Nigeria](images/km_uk_ng.png)

**6. Dashboard** ([Data Studio](https://datastudio.google.com/reporting/04a7805d-f604-4fbb-85a2-b96f764b2ff3))
Headline numbers, chart-life buckets and debut-position charts, with a country picker and click-to-filter.

---

## Limitations

- **Correlation, not cause.** Top-10 debuts and long lives both come from big artists with big fan bases.
- **Top 200 only.** A song that drops to #201 is invisible, so "leaving the chart" isn't the same as "no longer streamed".
- **Censoring.** Songs still charting on 20 Nov 2026 have unfinished lives. Kaplan–Meier handles this for the survival curves; the SQL medians treat them as minimums.
- **Strict runs.** A single day off the chart starts a new run. A gap tolerance (e.g. 7 days) would merge short drop-offs.
- **Remixes are separate songs.** "Calm Down (with Selena Gomez)" has its own ID, so it's counted apart from Rema's original.
- **Different time spans.** Nigeria's chart only starts in 2022 (4.7 years of data), so it can't be "first" for older songs.
- **Survivorship bias in "slow burners".** Climbing to the top 10 takes time, so part of their longer life is built into the definition.

---

## How to run it

**1. Load the data:** open [`notebooks/01_load_data.ipynb`](notebooks/01_load_data.ipynb) in Google Colab and run the cells (needs a Google Cloud project with BigQuery).

**2. Build the dbt models:**
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install dbt-bigquery
gcloud auth application-default login
cd hit_longevity
dbt build          # builds every model and runs every test
dbt docs generate  # then: dbt docs serve
```
dbt connects using a `profiles.yml` in `~/.dbt/` (not included in this repo).

**3. Analyse:** run the queries in [`analyses/`](analyses/) in the BigQuery console, and [`notebooks/02_analysis.ipynb`](notebooks/02_analysis.ipynb) in Colab.

---

## What I'd do next

- **Spot slow burners early:** predict which songs ranked 11–50 will climb into the top 10, so playlists could promote them sooner.
- **Add a gap tolerance** to the runs model and see how much "comebacks" shrink.
- **Measure by streams, not just rank**, to see how much listening a song keeps after it leaves the Top 200.
- **Add genre** to test whether Afrobeats, K-pop or Latin songs fade at different speeds.

---

## Repo structure

```
spotify-hit-longevity/
├── analyses/          SQL analysis queries (01–09), with findings
├── hit_longevity/     dbt project (models, tests, sources)
├── images/            charts and lineage graph
├── notebooks/         01_load_data, 02_analysis (Colab)
└── README.md
```

---

**Ena Otuokon** · [LinkedIn](https://www.linkedin.com/in/ena-otuokon-345b7a1b6) · [Portfolio](https://ena-labs.vercel.app)
