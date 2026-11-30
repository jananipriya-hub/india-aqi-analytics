CREATE TABLE IF NOT EXISTS dim_cities (
    city_id     SERIAL PRIMARY KEY,
    city_name   VARCHAR(50) NOT NULL UNIQUE,
    state       VARCHAR(50) NOT NULL,
    region      VARCHAR(20) NOT NULL,
    latitude    NUMERIC(7, 4) NOT NULL,
    longitude   NUMERIC(7, 4) NOT NULL
);

CREATE TABLE IF NOT EXISTS fact_air_quality_hourly (
    record_id         BIGSERIAL PRIMARY KEY,
    city_id           INT NOT NULL REFERENCES dim_cities(city_id) ON DELETE CASCADE,
    recorded_at       TIMESTAMPTZ NOT NULL,
    pm2_5             NUMERIC(8, 2),   
    pm10              NUMERIC(8, 2),   
    nitrogen_dioxide  NUMERIC(8, 2),   
    sulphur_dioxide   NUMERIC(8, 2),  
    carbon_monoxide   NUMERIC(10, 2),  
    ozone             NUMERIC(8, 2),   
    dust              NUMERIC(8, 2),  
    us_aqi            INT,             
    european_aqi      INT,            
    ingested_at       TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_city_timestamp UNIQUE (city_id, recorded_at)
);

CREATE INDEX IF NOT EXISTS idx_aqi_recorded_at
    ON fact_air_quality_hourly (recorded_at);

INSERT INTO dim_cities (city_name, state, region, latitude, longitude)
VALUES
    ('Delhi',      'Delhi',          'North', 28.6139, 77.2090),
    ('Mumbai',     'Maharashtra',    'West',  19.0760, 72.8777),
    ('Bengaluru',  'Karnataka',      'South', 12.9716, 77.5946),
    ('Chennai',    'Tamil Nadu',     'South', 13.0827, 80.2707),
    ('Kolkata',    'West Bengal',    'East',  22.5726, 88.3639),
    ('Hyderabad',  'Telangana',      'South', 17.3850, 78.4867),
    ('Pune',       'Maharashtra',    'West',  18.5204, 73.8567),
    ('Ahmedabad',  'Gujarat',        'West',  23.0225, 72.5714),
    ('Jaipur',     'Rajasthan',      'North', 26.9124, 75.7873),
    ('Lucknow',    'Uttar Pradesh',  'North', 26.8467, 80.9462)
ON CONFLICT (city_name) DO NOTHING;
