--Default rows
BEGIN;

INSERT INTO BL_3NF.ce_category (category_surr_id, category_name, category_src_id, source_system, source_entity, insert_dt, update_dt)
VALUES (-1, 'Unknown', 'N/A', 'MANUAL', 'DEFAULT_ROW', CURRENT_DATE, CURRENT_DATE)
ON CONFLICT (category_surr_id) DO NOTHING;

INSERT INTO BL_3NF.ce_region (region_surr_id, region_name, region_src_id, source_system, source_entity, insert_dt, update_dt)
VALUES (-1, 'Unknown', 'N/A', 'MANUAL', 'DEFAULT_ROW', CURRENT_DATE, CURRENT_DATE)
ON CONFLICT (region_surr_id) DO NOTHING;

INSERT INTO BL_3NF.ce_employee (employee_surr_id, employee_name, department, employee_src_id, source_system, source_entity, insert_dt, update_dt)
VALUES (-1, 'Unknown', 'Unknown', 'N/A', 'MANUAL', 'DEFAULT_ROW', CURRENT_DATE, CURRENT_DATE)
ON CONFLICT (employee_surr_id) DO NOTHING;

INSERT INTO BL_3NF.ce_country (country_surr_id, region_surr_id, country_name, country_src_id, source_system, source_entity, insert_dt, update_dt)
VALUES (-1, -1, 'Unknown', 'N/A', 'MANUAL', 'DEFAULT_ROW', CURRENT_DATE, CURRENT_DATE)
ON CONFLICT (country_surr_id) DO NOTHING;

INSERT INTO BL_3NF.ce_product (product_surr_id, category_surr_id, product_name, description, description_detal_1_b2c, description_detal_2_b2c, description_detal_3_b2b, description_detal_4_b2b, standard_cost, list_price, product_src_id, source_system, source_entity, insert_dt, update_dt)
VALUES (-1, -1, 'Unknown', NULL, NULL, NULL, NULL, NULL, 0.0000, 0.0000, 'N/A', 'MANUAL', 'DEFAULT_ROW', CURRENT_DATE, CURRENT_DATE)
ON CONFLICT (product_surr_id) DO NOTHING;

INSERT INTO BL_3NF.ce_location (location_surr_id, country_surr_id, address, city, state, postal_code, location_src_id, source_system, source_entity, insert_dt, update_dt)
VALUES (-1, -1, 'Unknown', 'Unknown', 'Unknown', 'Unknown', 'N/A', 'MANUAL', 'DEFAULT_ROW', CURRENT_DATE, CURRENT_DATE)
ON CONFLICT (location_surr_id) DO NOTHING;

INSERT INTO BL_3NF.ce_warehouse (warehouse_surr_id, location_surr_id, warehouse_name, warehouse_type, capacity_pallets, warehouse_manager, warehouse_src_id, source_system, source_entity, insert_dt, update_dt)
VALUES (-1, -1, 'Unknown', 'Unknown', 0, 'Unknown', 'N/A', 'MANUAL', 'DEFAULT_ROW', CURRENT_DATE, CURRENT_DATE)
ON CONFLICT (warehouse_surr_id) DO NOTHING;

INSERT INTO BL_3NF.ce_customer_scd (customer_surr_id, customer_name, customer_type, contact_email, contact_phone, industry_sector, customer_segment, customer_src_id, start_dt, end_dt, is_active, source_system, source_entity, insert_dt, update_dt)
VALUES (-1, 'Unknown', 'Unknown', NULL, NULL, NULL, NULL, 'N/A', '1900-01-01 00:00:00', '9999-12-31 23:59:59', TRUE, 'MANUAL', 'DEFAULT_ROW', CURRENT_DATE, CURRENT_DATE)
ON CONFLICT (customer_surr_id) DO NOTHING;

COMMIT;

-- 
BEGIN;
INSERT INTO BL_3NF.ce_region (region_name, region_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT 
    CASE CAST(stg.region_id AS VARCHAR) 
        WHEN '2' THEN 'North America'
        WHEN '3' THEN 'Europe'
        ELSE COALESCE('Region ' || CAST(stg.region_id AS VARCHAR), 'N/A')
    END,
    COALESCE(CAST(stg.region_id AS VARCHAR), 'N/A'), 
    'STAGING', MAX(stg.src_entity), CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT region_id, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
    UNION ALL SELECT region_id, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
) stg
WHERE NOT EXISTS (SELECT 1 FROM BL_3NF.ce_region r WHERE r.region_src_id = COALESCE(CAST(stg.region_id AS VARCHAR), 'N/A'))
GROUP BY stg.region_id;
COMMIT;



BEGIN;
INSERT INTO BL_3NF.ce_country (region_surr_id, country_name, country_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT 
    COALESCE(MAX(r.region_surr_id), -1), 
    COALESCE(MAX(CAST(stg.country_name AS TEXT)), 'N/A'),
    COALESCE(CAST(stg.country_id AS VARCHAR), 'N/A'),  
    'STAGING', MAX(CAST(stg.src_entity AS TEXT)), CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT region_id, country_id, country_name, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
    UNION ALL 
    SELECT region_id, country_id, country_name, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
) stg
LEFT JOIN BL_3NF.ce_region r ON r.region_src_id = CAST(stg.region_id AS VARCHAR)
WHERE NOT EXISTS (SELECT 1 FROM BL_3NF.ce_country c WHERE c.country_src_id = COALESCE(CAST(stg.country_id AS VARCHAR), 'N/A'))
GROUP BY stg.country_id;
COMMIT;

BEGIN;
INSERT INTO BL_3NF.ce_location (country_surr_id, address, city, state, postal_code, location_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT 
    COALESCE(MAX(c.country_surr_id), -1),
    COALESCE(MAX(CAST(stg.address AS TEXT)), 'N/A'),
    COALESCE(MAX(CAST(stg.city AS TEXT)), 'N/A'),
    COALESCE(MAX(CAST(stg.state AS TEXT)), 'N/A'),
    COALESCE(MAX(CAST(stg.postal_code AS TEXT)), 'N/A'),
    COALESCE(CAST(stg.location_id AS VARCHAR), 'N/A'),
    'STAGING', MAX(CAST(stg.src_entity AS TEXT)), CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT country_id, location_id, address, city, state, postal_code, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
    UNION ALL 
    SELECT country_id, location_id, address, city, state, postal_code, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
) stg
LEFT JOIN BL_3NF.ce_country c ON c.country_src_id = CAST(stg.country_id AS VARCHAR) 
WHERE NOT EXISTS (SELECT 1 FROM BL_3NF.ce_location l WHERE l.location_src_id = COALESCE(CAST(stg.location_id AS VARCHAR), 'N/A'))
GROUP BY stg.location_id;
COMMIT;


SELECT * FROM BL_3NF.CE_LOCATION CL 

BEGIN;
INSERT INTO BL_3NF.ce_warehouse (location_surr_id, warehouse_name, warehouse_type, capacity_pallets, warehouse_manager, warehouse_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT 
    COALESCE(MAX(l.location_surr_id), -1),
    COALESCE(MAX(CAST(stg.warehouse_name AS TEXT)), 'N/A'),
    COALESCE(MAX(CAST(stg.warehouse_type AS TEXT)), 'N/A'),
    COALESCE(MAX(CAST(stg.capacity_pallets AS INTEGER)), 0),
    COALESCE(MAX(CAST(stg.warehouse_manager AS TEXT)), 'N/A'),
    COALESCE(CAST(stg.warehouse_id AS VARCHAR), 'N/A'), 
    'STAGING', MAX(CAST(stg.src_entity AS TEXT)), CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT location_id, warehouse_id, warehouse_name, warehouse_type, capacity_pallets, warehouse_manager, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
    UNION ALL 
    SELECT location_id, warehouse_id, warehouse_name, warehouse_type, capacity_pallets, warehouse_manager, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
) stg
LEFT JOIN BL_3NF.ce_location l ON l.location_src_id = CAST(stg.location_id AS VARCHAR)
WHERE NOT EXISTS (SELECT 1 FROM BL_3NF.ce_warehouse w WHERE w.warehouse_src_id = COALESCE(CAST(stg.warehouse_id AS VARCHAR), 'N/A'))
GROUP BY stg.warehouse_id;
COMMIT;

SELECT * FROM BL_3NF.CE_WAREHOUSE CW 

-- 5. category
BEGIN;
INSERT INTO BL_3NF.ce_category (category_name, category_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT 
    COALESCE(MAX(CAST(stg.category_name AS TEXT)), 'N/A'), 
    COALESCE(CAST(stg.category_id AS VARCHAR), 'N/A'),
    'STAGING', MAX(CAST(stg.src_entity AS TEXT)), CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT category_id, category_name, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
    UNION ALL 
    SELECT category_id, category_name, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
) stg
WHERE NOT EXISTS (SELECT 1 FROM BL_3NF.ce_category c WHERE c.category_src_id = COALESCE(CAST(stg.category_id AS VARCHAR), 'N/A'))
GROUP BY stg.category_id;
COMMIT;

SELECT * FROM BL_3NF.CE_CATEGORY CC 

-- 6. product
BEGIN;
INSERT INTO BL_3NF.ce_product (category_surr_id, product_name, description, description_detal_1_b2c, description_detal_2_b2c, description_detal_3_b2b, description_detal_4_b2b, standard_cost, list_price, product_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT 
    COALESCE(MAX(cat.category_surr_id), -1), 
    COALESCE(MAX(CAST(stg.product_name AS TEXT)), 'N/A'), 
    MAX(CAST(stg.description AS TEXT)),
    MAX(CAST(stg.detail_1_b2c AS TEXT)), 
    MAX(CAST(stg.detail_2_b2c AS TEXT)), 
    MAX(CAST(stg.detail_3_b2b AS TEXT)), 
    MAX(CAST(stg.detail_4_b2b AS TEXT)),
    MAX(CAST(stg.standard_cost AS NUMERIC)), 
    MAX(CAST(stg.list_price AS NUMERIC)),
    COALESCE(CAST(stg.product_id AS VARCHAR), 'N/A'),
    'STAGING', 
    MAX(CAST(stg.src_entity AS TEXT)), 
    CURRENT_DATE, 
    CURRENT_DATE
FROM (
    
    SELECT 
        category_id, 
        product_id, 
        product_name, 
        description, 
        NULL AS detail_1_b2c, 
        NULL AS detail_2_b2c, 
        DESCRIPTION_DETAIL_3 AS detail_3_b2b, 
        description_detail_4 AS detail_4_b2b, 
        standard_cost, 
        list_price, 
        'sa_b2b.src_b2b_wholesale' AS src_entity 
    FROM sa_b2b.src_b2b_wholesale
    
    UNION ALL
    
  
    SELECT 
        category_id, 
        product_id, 
        product_name, 
        description, 
        description_detail_1 AS detail_1_b2c, 
        description_detail_2 AS detail_2_b2c, 
        NULL, 
        NULL, 
        standard_cost, 
        list_price, 
        'sa_b2c.src_b2c_retail' AS src_entity 
    FROM sa_b2c.src_b2c_retail
) stg
-- LEFT JOIN is used to fetch the parent category surrogate key
LEFT JOIN BL_3NF.ce_category cat ON cat.category_src_id = CAST(stg.category_id AS VARCHAR)
WHERE NOT EXISTS (
    SELECT 1 FROM BL_3NF.ce_product p 
    WHERE p.product_src_id = COALESCE(CAST(stg.product_id AS VARCHAR), 'N/A')
)
GROUP BY stg.product_id; 
COMMIT;

-- 7. employee
BEGIN;
INSERT INTO BL_3NF.ce_employee (employee_name, department, employee_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT 
    COALESCE(MAX(CAST(stg.employee_name AS TEXT)), 'N/A'), 
    COALESCE(MAX(CAST(stg.department AS TEXT)), 'Sales'), 
    COALESCE(CAST(stg.employee_id AS VARCHAR), 'N/A'),
    'STAGING', 
    MAX(CAST(stg.src_entity AS TEXT)), 
    CURRENT_DATE, 
    CURRENT_DATE
FROM (
    SELECT employee_id, employee_name, department, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
    UNION ALL 
    SELECT employee_id, employee_name, department, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
) stg
WHERE NOT EXISTS (
    SELECT 1 FROM BL_3NF.ce_employee e 
    WHERE e.employee_src_id = COALESCE(CAST(stg.employee_id AS VARCHAR), 'N/A')
)
GROUP BY stg.employee_id;
COMMIT;

--customer b2b
BEGIN;
INSERT INTO BL_3NF.ce_customer_scd (customer_name, customer_type, industry_sector, customer_segment, customer_src_id, start_dt, end_dt, is_active, source_system, source_entity, insert_dt, update_dt)
SELECT 
    COALESCE(MAX(CAST(stg.company_name AS TEXT)), 'N/A'), 
    MAX('B2B'), 
    MAX(CAST(stg.industry_sector AS TEXT)), 
    NULL,
    COALESCE(CAST(stg.customer_id AS VARCHAR), 'N/A'),
    CURRENT_TIMESTAMP, '9999-12-31', TRUE, 
    'STAGING', 'sa_b2b.src_b2b_wholesale', CURRENT_DATE, CURRENT_DATE
FROM sa_b2b.src_b2b_wholesale stg
WHERE NOT EXISTS (
    SELECT 1 FROM BL_3NF.ce_customer_scd c 
    WHERE c.customer_src_id = COALESCE(CAST(stg.customer_id AS VARCHAR), 'N/A')
)
GROUP BY stg.customer_id;
COMMIT;

--customer b2c
BEGIN;
INSERT INTO BL_3NF.ce_customer_scd (customer_name, customer_type, contact_email, contact_phone, customer_segment, customer_src_id, start_dt, end_dt, is_active, source_system, source_entity, insert_dt, update_dt)
SELECT 
    COALESCE(MAX(CAST(stg.customer_name AS TEXT)), 'N/A'), 
    MAX('B2C'), 
    MAX(CAST(stg.customer_email AS TEXT)),
    MAX(CAST(stg.customer_phone AS TEXT)),
    MAX(CAST(stg.customer_segment AS TEXT)),
    COALESCE(CAST(stg.customer_id AS VARCHAR), 'N/A'),
    CURRENT_TIMESTAMP, '9999-12-31', TRUE, 
    'STAGING', 'sa_b2c.src_b2c_retail', CURRENT_DATE, CURRENT_DATE
FROM sa_b2c.src_b2c_retail stg
WHERE NOT EXISTS (
    SELECT 1 FROM BL_3NF.ce_customer_scd c 
    WHERE c.customer_src_id = COALESCE(CAST(stg.customer_id AS VARCHAR), 'N/A')
)
GROUP BY stg.customer_id;
COMMIT;


--ce_sales


BEGIN;
INSERT INTO BL_3NF.ce_sales (
    product_surr_id, employee_surr_id, warehouse_surr_id, customer_surr_id, 
    order_date, order_type, quantity_sold, total_sales, total_cost, 
    discount_percent, final_b2b_sales, invoice_payment_days, payment_method, 
    order_src_id, source_system, source_entity, insert_dt, update_dt
)
SELECT 
    COALESCE(p.product_surr_id, -1),
    COALESCE(e.employee_surr_id, -1),
    COALESCE(w.warehouse_surr_id, -1),
    COALESCE(c.customer_surr_id, -1),
    CAST(stg.order_date AS DATE), 
    CAST(stg.order_type AS VARCHAR), 
    COALESCE(CAST(stg.quantity_sold AS NUMERIC), 0), 
    COALESCE(CAST(stg.total_sales AS NUMERIC), 0), 
    COALESCE(CAST(stg.total_cost AS NUMERIC), 0),
    CAST(stg.discount_percent AS NUMERIC), 
    CAST(stg.final_b2b_sales AS NUMERIC), 
    CAST(stg.invoice_payment_days AS INTEGER), 
    CAST(stg.payment_method AS VARCHAR),
    COALESCE(CAST(stg.order_id AS VARCHAR), 'N/A'), 
    'STAGING', 
    CAST(stg.src_entity AS VARCHAR), 
    CURRENT_DATE, 
    CURRENT_DATE
FROM (
    -- b2b transactions
    SELECT 
        order_id, order_date, 'B2B' AS order_type, 
        product_id, warehouse_id, customer_id, employee_id,
        quantity_sold, total_sales, total_cost, 
        discount_percent, final_b2b_sales, invoice_payment_days, NULL AS payment_method,
        'sa_b2b.src_b2b_wholesale' AS src_entity
    FROM sa_b2b.src_b2b_wholesale
    
    UNION ALL
    
    -- B2c transactions
    SELECT 
        order_id, order_date, 'B2C' AS order_type, 
        product_id, warehouse_id, customer_id, employee_id, 
        quantity_sold, total_sales, total_cost, 
        NULL, NULL, NULL, payment_method,
        'sa_b2c.src_b2c_retail' AS src_entity
    FROM sa_b2c.src_b2c_retail
) stg

--Lookup surrogate keys from dimensions
LEFT JOIN BL_3NF.ce_product p ON p.product_src_id = CAST(stg.product_id AS VARCHAR)
LEFT JOIN BL_3NF.ce_warehouse w ON w.warehouse_src_id = CAST(stg.warehouse_id AS VARCHAR)
LEFT JOIN BL_3NF.ce_customer_scd c ON c.customer_src_id = CAST(stg.customer_id AS VARCHAR)
LEFT JOIN BL_3NF.ce_employee e ON e.employee_src_id = CAST(stg.employee_id AS VARCHAR)
WHERE NOT EXISTS (
    --deduplication
    SELECT 1 FROM BL_3NF.ce_sales f 
    WHERE f.order_src_id = COALESCE(CAST(stg.order_id AS VARCHAR), 'N/A')
);
COMMIT;


SELECT * FROM BL_3NF.CE_SALES CS WHERE CS.PAYMENT_METHOD IS NOT null