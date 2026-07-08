BEGIN;

CREATE TABLE IF NOT EXISTS dwh.dim_date (
    date_surr_id BIGINT PRIMARY KEY,    
    date_src_id DATE NOT NULL,           
    full_date DATE NOT NULL,       
    day_of_week INT NOT NULL,
    day_name VARCHAR(13) NOT NULL,
    day_of_month INT NOT NULL,
    day_of_year INT NOT NULL,
    week_of_year INT NOT NULL,
    month_num INT NOT NULL,
    month_name VARCHAR(13) NOT NULL,
    quarter_num INT NOT NULL,
    year_num INT NOT NULL,
    source_system VARCHAR(50) NOT NULL,  
    source_entity VARCHAR(50) NOT NULL,  
    insert_dt DATE NOT NULL,       
    update_dt DATE NOT NULL        
);

INSERT INTO dwh.dim_date (
    date_surr_id,
    date_src_id,
    full_date, 
    day_of_week, 
    day_name, 
    day_of_month, 
    day_of_year, 
    week_of_year, 
    month_num, 
    month_name, 
    quarter_num, 
    year_num,
    source_system,
    source_entity,
    insert_dt,
    update_dt
)
SELECT
    TO_CHAR(datum, 'YYYYMMDD')::BIGINT AS date_surr_id,
    datum AS date_src_id,
    datum AS full_date,
    EXTRACT(ISODOW FROM datum) AS day_of_week,
    TRIM(TO_CHAR(datum, 'Day')) AS day_name,
    EXTRACT(DAY FROM datum) AS day_of_month,
    EXTRACT(DOY FROM datum) AS day_of_year,
    EXTRACT(WEEK FROM datum) AS week_of_year,
    EXTRACT(MONTH FROM datum) AS month_num,
    TRIM(TO_CHAR(datum, 'Month')) AS month_name,
    EXTRACT(QUARTER FROM datum) AS quarter_num,
    EXTRACT(YEAR FROM datum) AS year_num,
    'MANUAL' AS source_system,
    'GENERATOR' AS source_entity,
    CURRENT_DATE AS insert_dt,
    CURRENT_DATE AS update_dt
FROM (
    SELECT datum::date
    FROM generate_series(
        '2022-01-01'::DATE, 
        '2032-12-31'::DATE, 
        '1 day'::interval
    ) AS datum
) AS date_list
ON CONFLICT (date_surr_id) DO NOTHING;

COMMIT;