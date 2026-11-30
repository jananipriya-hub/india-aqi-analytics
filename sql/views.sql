CREATE OR REPLACE VIEW vw_aqi_daily_summary AS
WITH local_data AS (
    SELECT
        f.city_id,
        (f.recorded_at AT TIME ZONE 'Asia/Kolkata')::DATE AS recorded_date,
        f.pm2_5,
        f.pm10,
        f.nitrogen_dioxide,
        f.sulphur_dioxide,
        f.carbon_monoxide,
        f.ozone,
        f.dust,
        f.us_aqi,
        f.european_aqi
    FROM fact_air_quality_hourly f
)
SELECT
    c.city_id,
    c.city_name,
    c.state,
    c.region,
    c.latitude,
    c.longitude,
    l.recorded_date,
    EXTRACT(YEAR FROM l.recorded_date)::INT AS year,
    EXTRACT(MONTH FROM l.recorded_date)::INT AS month_num,
    TO_CHAR(l.recorded_date, 'Mon') AS month_name,
    CASE
        WHEN EXTRACT(MONTH FROM l.recorded_date) IN (12, 1, 2) THEN 'Winter'
        WHEN EXTRACT(MONTH FROM l.recorded_date) IN (3, 4, 5)  THEN 'Summer'
        WHEN EXTRACT(MONTH FROM l.recorded_date) IN (6, 7, 8, 9) THEN 'Monsoon'
        ELSE 'Post-Monsoon'
    END AS indian_season,
    ROUND(AVG(l.pm2_5)::NUMERIC, 2) AS avg_pm2_5,
    ROUND(MAX(l.pm2_5)::NUMERIC, 2) AS max_pm2_5,
    ROUND(AVG(l.pm10)::NUMERIC, 2)  AS avg_pm10,
    ROUND(AVG(l.nitrogen_dioxide)::NUMERIC, 2) AS avg_no2,
    ROUND(AVG(l.sulphur_dioxide)::NUMERIC, 2) AS avg_so2,
    ROUND(AVG(l.carbon_monoxide)::NUMERIC, 2) AS avg_co,
    ROUND(AVG(l.ozone)::NUMERIC, 2) AS avg_o3,
    ROUND(AVG(l.dust)::NUMERIC, 2)  AS avg_dust,
    ROUND(AVG(l.us_aqi)::NUMERIC, 1) AS avg_us_aqi,
    MAX(l.us_aqi) AS peak_us_aqi,
    ROUND(AVG(l.european_aqi)::NUMERIC, 1) AS avg_eu_aqi,
    CASE
        WHEN AVG(l.us_aqi) <= 50  THEN 'Good'
        WHEN AVG(l.us_aqi) <= 100 THEN 'Moderate'
        WHEN AVG(l.us_aqi) <= 150 THEN 'Unhealthy for Sensitive Groups'
        WHEN AVG(l.us_aqi) <= 200 THEN 'Unhealthy'
        WHEN AVG(l.us_aqi) <= 300 THEN 'Very Unhealthy'
        ELSE 'Hazardous'
    END AS aqi_category,

    CASE WHEN AVG(l.pm2_5) > 15 THEN 1 ELSE 0 END AS exceeds_who_pm2_5
FROM local_data l
JOIN dim_cities c ON l.city_id = c.city_id
GROUP BY
    c.city_id, c.city_name, c.state, c.region, c.latitude, c.longitude, l.recorded_date;


CREATE OR REPLACE VIEW vw_aqi_hourly_profile AS
SELECT
    c.city_id,
    c.city_name,
    c.region,
    EXTRACT(HOUR FROM (f.recorded_at AT TIME ZONE 'Asia/Kolkata'))::INT AS hour_ist,
    CASE
        WHEN EXTRACT(HOUR FROM (f.recorded_at AT TIME ZONE 'Asia/Kolkata')) BETWEEN 5 AND 11  THEN 'Morning'
        WHEN EXTRACT(HOUR FROM (f.recorded_at AT TIME ZONE 'Asia/Kolkata')) BETWEEN 12 AND 16 THEN 'Afternoon'
        WHEN EXTRACT(HOUR FROM (f.recorded_at AT TIME ZONE 'Asia/Kolkata')) BETWEEN 17 AND 21 THEN 'Evening'
        ELSE 'Night'
    END AS time_of_day,
    ROUND(AVG(f.pm2_5)::NUMERIC, 2) AS avg_pm2_5,
    ROUND(AVG(f.pm10)::NUMERIC, 2) AS avg_pm10,
    ROUND(AVG(f.nitrogen_dioxide)::NUMERIC, 2) AS avg_no2,
    ROUND(AVG(f.ozone)::NUMERIC, 2) AS avg_o3,
    ROUND(AVG(f.us_aqi)::NUMERIC, 1) AS avg_us_aqi
FROM fact_air_quality_hourly f
JOIN dim_cities c ON f.city_id = c.city_id
GROUP BY
    c.city_id, c.city_name, c.region, hour_ist, time_of_day;


CREATE OR REPLACE VIEW vw_aqi_city_overview AS
SELECT
    city_id,
    city_name,
    state,
    region,
    latitude,
    longitude,
    COUNT(*) AS total_days,
    ROUND(AVG(avg_us_aqi), 1) AS yearly_avg_us_aqi,
    MAX(peak_us_aqi) AS yearly_peak_us_aqi,
    ROUND(AVG(avg_pm2_5), 2) AS yearly_avg_pm2_5,
    ROUND(AVG(avg_pm10), 2)AS yearly_avg_pm10,
    SUM(CASE WHEN avg_us_aqi > 150 THEN 1 ELSE 0 END) AS unhealthy_plus_days,
    ROUND(
        100.0 * SUM(CASE WHEN avg_us_aqi > 150 THEN 1 ELSE 0 END) / COUNT(*),
        1
    )                                                                       AS pct_unhealthy_days,
    ROUND(100.0 * SUM(exceeds_who_pm2_5) / COUNT(*), 1)                     AS pct_days_exceeding_who
FROM vw_aqi_daily_summary
GROUP BY
    city_id, city_name, state, region, latitude, longitude;