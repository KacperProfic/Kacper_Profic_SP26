BEGIN;
CREATE TABLE IF NOT EXISTS dwh.dim_date (
    date_id BIGINT PRIMARY KEY,    
    full_date DATE NOT NULL,       
    day_of_week INT,
    day_name VARCHAR(13),
    day_of_month INT,
    day_of_year INT,
    week_of_year INT,
    month_num INT,
    month_name VARCHAR(13),
    quarter_num INT,
    year_num INT,
    insert_dt DATE NOT NULL,       
    update_dt DATE NOT NULL        
);


INSERT INTO dwh.dim_date (
    date_id, 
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
    insert_dt,
    update_dt
)
SELECT
    TO_CHAR(datum, 'YYYYMMDD')::BIGINT AS date_id,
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

