## Pipeline Architecture

```mermaid
flowchart LR
    ENV[.env<br/>DATABASE_URL] -.->|DB auth| ING[ingest_aqi.py]
    API[Open-Meteo API<br/>Hourly AQI] -->|HTTPS GET JSON| ING
    ING -->|psycopg2 execute_values<br/>ON CONFLICT DO NOTHING| DB[(Neon PostgreSQL<br/>schema.sql)]
    DB --> VW[views.sql<br/>vw_aqi_daily_summary]
    VW --> PBI[Power BI<br/>india_aqi_dashboard.pbix]
