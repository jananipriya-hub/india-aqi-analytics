import os
import time
from datetime import date, timedelta

import psycopg2
from psycopg2.extras import execute_values
import requests
from dotenv import load_dotenv

load_dotenv()

DATABASE_URL = os.getenv("DATABASE_URL")
OPEN_METEO_URL = "https://air-quality-api.open-meteo.com/v1/air-quality"

HOURLY_VARIABLES = [
    "pm2_5",
    "pm10",
    "nitrogen_dioxide",
    "sulphur_dioxide",
    "carbon_monoxide",
    "ozone",
    "dust",
    "us_aqi",
    "european_aqi",
]


def fetch_city_aqi(lat: float, lon: float, start_date: str, end_date: str) -> dict:
    """Fetch 1 year of historical hourly air quality data from Open-Meteo."""
    params = {
        "latitude": lat,
        "longitude": lon,
        "start_date": start_date,
        "end_date": end_date,
        "hourly": ",".join(HOURLY_VARIABLES),
        "timezone": "Asia/Kolkata",
    }
    response = requests.get(OPEN_METEO_URL, params=params, timeout=60)
    response.raise_for_status()
    return response.json()["hourly"]


def run_batch_load():
    if not DATABASE_URL:
        raise ValueError("DATABASE_URL is missing. Check your .env file.")

    end_dt = date.today() - timedelta(days=1)
    start_dt = end_dt - timedelta(days=364)
    start_str, end_str = start_dt.isoformat(), end_dt.isoformat()

    print(f"Starting batch load for period: {start_str} to {end_str}")

    conn = psycopg2.connect(DATABASE_URL)
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT city_id, city_name, latitude, longitude FROM dim_cities ORDER BY city_id;"
            )
            cities = cur.fetchall()

            insert_sql = """
                INSERT INTO fact_air_quality_hourly (
                    city_id, recorded_at, pm2_5, pm10, nitrogen_dioxide,
                    sulphur_dioxide, carbon_monoxide, ozone, dust,
                    us_aqi, european_aqi
                )
                VALUES %s
                ON CONFLICT (city_id, recorded_at) DO NOTHING;
            """

            total_rows = 0

            for city_id, city_name, lat, lon in cities:
                print(f"Fetching {city_name} ({lat}, {lon})...")
                hourly = fetch_city_aqi(float(lat), float(lon), start_str, end_str)

                timestamps = hourly["time"]
                rows = []
                for i, ts in enumerate(timestamps):
                    rows.append((
                        city_id,
                        f"{ts}+05:30",
                        hourly["pm2_5"][i],
                        hourly["pm10"][i],
                        hourly["nitrogen_dioxide"][i],
                        hourly["sulphur_dioxide"][i],
                        hourly["carbon_monoxide"][i],
                        hourly["ozone"][i],
                        hourly["dust"][i],
                        hourly["us_aqi"][i],
                        hourly["european_aqi"][i],
                    ))

                execute_values(cur, insert_sql, rows, page_size=2000)
                conn.commit()

                total_rows += len(rows)
                print(f"  -> Loaded {len(rows):,} rows for {city_name}")

               
                time.sleep(1.5)

            print(f"\nBatch load complete! Processed {total_rows:,} total hourly records.")
    finally:
        conn.close()


if __name__ == "__main__":
    run_batch_load()