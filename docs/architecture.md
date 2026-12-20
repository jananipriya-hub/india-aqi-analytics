## Pipeline Architecture

```mermaid
flowchart LR
    A[Open-Meteo API<br/>10 Indian Cities, Hourly] -->|requests + .env| B[ingest_aqi.py<br/>Python Ingestion]
    B -->|psycopg2 execute_values| C[(Neon PostgreSQL<br/>schema.sql)]
    C --> D[views.sql<br/>vw_aqi_daily_summary]
    D --> E[Power BI Dashboard<br/>india_aqi_dashboard.pbix]
