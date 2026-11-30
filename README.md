# India Air Quality Analytics (1-Year Historical Batch Pipeline)

An end-to-end batch data analytics project analyzing **1 year of historical hourly air quality data (~87,600 records)** across 10 major Indian cities. Data is extracted from the Open-Meteo Air Quality API using Python, stored in a star-schema PostgreSQL database on Neon, modeled with analytical SQL views, and visualized in Power BI.

![India Air Quality Dashboard](dashboard_preview.png)

## Architecture & Pipeline
`Open-Meteo Air Quality API` → `Python Batch ETL (ingest_aqi.py)` → `Neon PostgreSQL (Star Schema + Views)` → `Power BI Desktop (Import Mode)`

## Tech Stack
* **Extraction & Loading:** Python (`requests`, `psycopg2`, `python-dotenv`)
* **Cloud Database:** Neon PostgreSQL
* **Data Modeling:** SQL (Star Schema: `dim_cities`, `fact_air_quality_hourly` + 3 pre-aggregated views)
* **Visualization:** Power BI Desktop

## Data Model & SQL Views
* **`01_schema.sql`:** Creates `dim_cities` (10 Indian cities with coordinates/regions) and `fact_air_quality_hourly` with a composite unique constraint (`city_id, recorded_at`) for idempotent batch loads.
* **`02_views.sql`:** Converts UTC timestamps to IST (`Asia/Kolkata`) and builds three reporting views:
  * `vw_aqi_daily_summary` (3,650 rows): Daily city-level pollutant averages, Indian seasons, US AQI categories, and WHO PM2.5 threshold flags.
  * `vw_aqi_hourly_profile` (240 rows): 24-hour diurnal profiles to compare morning/evening traffic spikes (`PM2.5`, `NO2`) vs. afternoon `Ozone` peaks.
  * `vw_aqi_city_overview` (10 rows): 1-year city scorecard for executive KPIs and rankings.

## Key Insights
* **Most Polluted City:** [e.g., Delhi recorded the highest yearly average US AQI at XXX]
* **Seasonal Impact:** [e.g., Winter and Post-Monsoon months showed significantly higher AQI compared to Monsoon]
* **WHO Guideline Exceedance:** [e.g., Across the 10 cities, XX% of days exceeded the WHO 24-hour PM2.5 guideline of 15 µg/m³]

## How to Run Locally
1. Create a free PostgreSQL database on [Neon](https://neon.tech) and run `sql/01_schema.sql` in the SQL Editor.
2. Add your Neon connection string to a local `.env` file:
   ```env
   DATABASE_URL="postgresql://user:password@host/neondb?sslmode=require"