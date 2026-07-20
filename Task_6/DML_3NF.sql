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
-- 1. REGION 
BEGIN;
UPDATE BL_3NF.ce_region r
SET region_name = stg.calc_region_name, update_dt = CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(region_id AS VARCHAR), 'N/A') AS region_src_id, src_entity,
           CASE CAST(region_id AS VARCHAR) WHEN '2' THEN 'North America' WHEN '3' THEN 'Europe' ELSE COALESCE('Region ' || CAST(region_id AS VARCHAR), 'N/A') END AS calc_region_name
    FROM (
        SELECT region_id, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
        UNION ALL SELECT region_id, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
    ) s GROUP BY region_id, src_entity
) stg
WHERE r.region_src_id = stg.region_src_id AND r.source_entity = stg.src_entity AND r.region_name != stg.calc_region_name;

INSERT INTO BL_3NF.ce_region (region_name, region_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT stg.calc_region_name, stg.region_src_id, 'STAGING', stg.src_entity, CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(region_id AS VARCHAR), 'N/A') AS region_src_id, src_entity,
           CASE CAST(region_id AS VARCHAR) WHEN '2' THEN 'North America' WHEN '3' THEN 'Europe' ELSE COALESCE('Region ' || CAST(region_id AS VARCHAR), 'N/A') END AS calc_region_name
    FROM (
        SELECT region_id, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
        UNION ALL SELECT region_id, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
    ) s GROUP BY region_id, src_entity
) stg
WHERE NOT EXISTS (SELECT 1 FROM BL_3NF.ce_region r WHERE r.region_src_id = stg.region_src_id AND r.source_entity = stg.src_entity);
COMMIT;


-- 2. COUNTRY
BEGIN;
UPDATE BL_3NF.ce_country c
SET country_name = stg.country_name, region_surr_id = COALESCE(r.region_surr_id, -1), update_dt = CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(country_id AS VARCHAR), 'N/A') AS country_src_id, src_entity,
           COALESCE(MAX(CAST(country_name AS TEXT)), 'N/A') AS country_name, COALESCE(MAX(CAST(region_id AS VARCHAR)), 'N/A') AS region_src_id
    FROM (
        SELECT region_id, country_id, country_name, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
        UNION ALL SELECT region_id, country_id, country_name, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
    ) s GROUP BY country_id, src_entity
) stg
LEFT JOIN BL_3NF.ce_region r ON r.region_src_id = stg.region_src_id AND r.source_entity = stg.src_entity
WHERE c.country_src_id = stg.country_src_id AND c.source_entity = stg.src_entity AND c.country_name != stg.country_name;

INSERT INTO BL_3NF.ce_country (region_surr_id, country_name, country_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT COALESCE(r.region_surr_id, -1), stg.country_name, stg.country_src_id, 'STAGING', stg.src_entity, CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(country_id AS VARCHAR), 'N/A') AS country_src_id, src_entity,
           COALESCE(MAX(CAST(country_name AS TEXT)), 'N/A') AS country_name, COALESCE(MAX(CAST(region_id AS VARCHAR)), 'N/A') AS region_src_id
    FROM (
        SELECT region_id, country_id, country_name, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
        UNION ALL SELECT region_id, country_id, country_name, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
    ) s GROUP BY country_id, src_entity
) stg
LEFT JOIN BL_3NF.ce_region r ON r.region_src_id = stg.region_src_id AND r.source_entity = stg.src_entity
WHERE NOT EXISTS (SELECT 1 FROM BL_3NF.ce_country c WHERE c.country_src_id = stg.country_src_id AND c.source_entity = stg.src_entity);
COMMIT;


-- 3. LOCATION 
BEGIN;
UPDATE BL_3NF.ce_location l
SET address = stg.address, city = stg.city, state = stg.state, postal_code = stg.postal_code, country_surr_id = COALESCE(c.country_surr_id, -1), update_dt = CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(location_id AS VARCHAR), 'N/A') AS location_src_id, src_entity,
           COALESCE(MAX(CAST(country_id AS VARCHAR)), 'N/A') AS country_src_id,
           COALESCE(MAX(CAST(address AS TEXT)), 'N/A') AS address, COALESCE(MAX(CAST(city AS TEXT)), 'N/A') AS city,
           COALESCE(MAX(CAST(state AS TEXT)), 'N/A') AS state, COALESCE(MAX(CAST(postal_code AS TEXT)), 'N/A') AS postal_code
    FROM (
        SELECT country_id, location_id, address, city, state, postal_code, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
        UNION ALL SELECT country_id, location_id, address, city, state, postal_code, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
    ) s GROUP BY location_id, src_entity
) stg
LEFT JOIN BL_3NF.ce_country c ON c.country_src_id = stg.country_src_id AND c.source_entity = stg.src_entity
WHERE l.location_src_id = stg.location_src_id AND l.source_entity = stg.src_entity 
  AND (l.address != stg.address OR l.city != stg.city OR l.state != stg.state OR l.postal_code != stg.postal_code);

INSERT INTO BL_3NF.ce_location (country_surr_id, address, city, state, postal_code, location_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT COALESCE(c.country_surr_id, -1), stg.address, stg.city, stg.state, stg.postal_code, stg.location_src_id, 'STAGING', stg.src_entity, CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(location_id AS VARCHAR), 'N/A') AS location_src_id, src_entity,
           COALESCE(MAX(CAST(country_id AS VARCHAR)), 'N/A') AS country_src_id,
           COALESCE(MAX(CAST(address AS TEXT)), 'N/A') AS address, COALESCE(MAX(CAST(city AS TEXT)), 'N/A') AS city,
           COALESCE(MAX(CAST(state AS TEXT)), 'N/A') AS state, COALESCE(MAX(CAST(postal_code AS TEXT)), 'N/A') AS postal_code
    FROM (
        SELECT country_id, location_id, address, city, state, postal_code, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
        UNION ALL SELECT country_id, location_id, address, city, state, postal_code, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
    ) s GROUP BY location_id, src_entity
) stg
LEFT JOIN BL_3NF.ce_country c ON c.country_src_id = stg.country_src_id AND c.source_entity = stg.src_entity
WHERE NOT EXISTS (SELECT 1 FROM BL_3NF.ce_location l WHERE l.location_src_id = stg.location_src_id AND l.source_entity = stg.src_entity);
COMMIT;


-- 4. WAREHOUSE 
BEGIN;
UPDATE BL_3NF.ce_warehouse w
SET warehouse_name = stg.warehouse_name, warehouse_type = stg.warehouse_type, capacity_pallets = stg.capacity_pallets, warehouse_manager = stg.warehouse_manager, location_surr_id = COALESCE(l.location_surr_id, -1), update_dt = CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(warehouse_id AS VARCHAR), 'N/A') AS warehouse_src_id, src_entity,
           COALESCE(MAX(CAST(location_id AS VARCHAR)), 'N/A') AS location_src_id,
           COALESCE(MAX(CAST(warehouse_name AS TEXT)), 'N/A') AS warehouse_name,
           COALESCE(MAX(CAST(warehouse_type AS TEXT)), 'N/A') AS warehouse_type,
           COALESCE(MAX(CAST(capacity_pallets AS INTEGER)), 0) AS capacity_pallets,
           COALESCE(MAX(CAST(warehouse_manager AS TEXT)), 'N/A') AS warehouse_manager
    FROM (
        SELECT location_id, warehouse_id, warehouse_name, warehouse_type, capacity_pallets, warehouse_manager, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
        UNION ALL SELECT location_id, warehouse_id, warehouse_name, warehouse_type, capacity_pallets, warehouse_manager, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
    ) s GROUP BY warehouse_id, src_entity
) stg
LEFT JOIN BL_3NF.ce_location l ON l.location_src_id = stg.location_src_id AND l.source_entity = stg.src_entity
WHERE w.warehouse_src_id = stg.warehouse_src_id AND w.source_entity = stg.src_entity 
  AND (w.warehouse_name != stg.warehouse_name OR w.warehouse_type != stg.warehouse_type OR w.capacity_pallets != stg.capacity_pallets OR w.warehouse_manager != stg.warehouse_manager);

INSERT INTO BL_3NF.ce_warehouse (location_surr_id, warehouse_name, warehouse_type, capacity_pallets, warehouse_manager, warehouse_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT COALESCE(l.location_surr_id, -1), stg.warehouse_name, stg.warehouse_type, stg.capacity_pallets, stg.warehouse_manager, stg.warehouse_src_id, 'STAGING', stg.src_entity, CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(warehouse_id AS VARCHAR), 'N/A') AS warehouse_src_id, src_entity,
           COALESCE(MAX(CAST(location_id AS VARCHAR)), 'N/A') AS location_src_id,
           COALESCE(MAX(CAST(warehouse_name AS TEXT)), 'N/A') AS warehouse_name,
           COALESCE(MAX(CAST(warehouse_type AS TEXT)), 'N/A') AS warehouse_type,
           COALESCE(MAX(CAST(capacity_pallets AS INTEGER)), 0) AS capacity_pallets,
           COALESCE(MAX(CAST(warehouse_manager AS TEXT)), 'N/A') AS warehouse_manager
    FROM (
        SELECT location_id, warehouse_id, warehouse_name, warehouse_type, capacity_pallets, warehouse_manager, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
        UNION ALL SELECT location_id, warehouse_id, warehouse_name, warehouse_type, capacity_pallets, warehouse_manager, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
    ) s GROUP BY warehouse_id, src_entity
) stg
LEFT JOIN BL_3NF.ce_location l ON l.location_src_id = stg.location_src_id AND l.source_entity = stg.src_entity
WHERE NOT EXISTS (SELECT 1 FROM BL_3NF.ce_warehouse w WHERE w.warehouse_src_id = stg.warehouse_src_id AND w.source_entity = stg.src_entity);
COMMIT;


-- 5. CATEGORY 
BEGIN;
UPDATE BL_3NF.ce_category c
SET category_name = stg.category_name, update_dt = CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(category_id AS VARCHAR), 'N/A') AS category_src_id, src_entity,
           COALESCE(MAX(CAST(category_name AS TEXT)), 'N/A') AS category_name
    FROM (
        SELECT category_id, category_name, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
        UNION ALL SELECT category_id, category_name, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
    ) s GROUP BY category_id, src_entity
) stg
WHERE c.category_src_id = stg.category_src_id AND c.source_entity = stg.src_entity AND c.category_name != stg.category_name;

INSERT INTO BL_3NF.ce_category (category_name, category_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT stg.category_name, stg.category_src_id, 'STAGING', stg.src_entity, CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(category_id AS VARCHAR), 'N/A') AS category_src_id, src_entity,
           COALESCE(MAX(CAST(category_name AS TEXT)), 'N/A') AS category_name
    FROM (
        SELECT category_id, category_name, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
        UNION ALL SELECT category_id, category_name, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
    ) s GROUP BY category_id, src_entity
) stg
WHERE NOT EXISTS (SELECT 1 FROM BL_3NF.ce_category c WHERE c.category_src_id = stg.category_src_id AND c.source_entity = stg.src_entity);
COMMIT;


-- 6. PRODUCT 
BEGIN;
UPDATE BL_3NF.ce_product p
SET product_name = stg.product_name, standard_cost = stg.standard_cost, list_price = stg.list_price, category_surr_id = COALESCE(cat.category_surr_id, -1), update_dt = CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(product_id AS VARCHAR), 'N/A') AS product_src_id, src_entity,
           COALESCE(MAX(CAST(category_id AS VARCHAR)), 'N/A') AS category_src_id,
           COALESCE(MAX(CAST(product_name AS TEXT)), 'N/A') AS product_name,
           MAX(CAST(standard_cost AS NUMERIC)) AS standard_cost, MAX(CAST(list_price AS NUMERIC)) AS list_price
    FROM (
        SELECT category_id, product_id, product_name, standard_cost, list_price, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
        UNION ALL SELECT category_id, product_id, product_name, standard_cost, list_price, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
    ) s GROUP BY product_id, src_entity
) stg
LEFT JOIN BL_3NF.ce_category cat ON cat.category_src_id = stg.category_src_id AND cat.source_entity = stg.src_entity
WHERE p.product_src_id = stg.product_src_id AND p.source_entity = stg.src_entity 
  AND (p.product_name != stg.product_name OR p.standard_cost != stg.standard_cost OR p.list_price != stg.list_price);

INSERT INTO BL_3NF.ce_product (category_surr_id, product_name, description, description_detal_1_b2c, description_detal_2_b2c, description_detal_3_b2b, description_detal_4_b2b, standard_cost, list_price, product_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT COALESCE(cat.category_surr_id, -1), stg.product_name, stg.description, stg.detail_1_b2c, stg.detail_2_b2c, stg.detail_3_b2b, stg.detail_4_b2b, stg.standard_cost, stg.list_price, stg.product_src_id, 'STAGING', stg.src_entity, CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(product_id AS VARCHAR), 'N/A') AS product_src_id, src_entity,
           COALESCE(MAX(CAST(category_id AS VARCHAR)), 'N/A') AS category_src_id,
           COALESCE(MAX(CAST(product_name AS TEXT)), 'N/A') AS product_name, MAX(CAST(description AS TEXT)) AS description,
           MAX(CAST(detail_1_b2c AS TEXT)) AS detail_1_b2c, MAX(CAST(detail_2_b2c AS TEXT)) AS detail_2_b2c, 
           MAX(CAST(detail_3_b2b AS TEXT)) AS detail_3_b2b, MAX(CAST(detail_4_b2b AS TEXT)) AS detail_4_b2b,
           MAX(CAST(standard_cost AS NUMERIC)) AS standard_cost, MAX(CAST(list_price AS NUMERIC)) AS list_price
    FROM (
        SELECT category_id, product_id, product_name, description, NULL AS detail_1_b2c, NULL AS detail_2_b2c, DESCRIPTION_DETAIL_3 AS detail_3_b2b, description_detail_4 AS detail_4_b2b, standard_cost, list_price, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
        UNION ALL SELECT category_id, product_id, product_name, description, description_detail_1, description_detail_2, NULL, NULL, standard_cost, list_price, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
    ) s GROUP BY product_id, src_entity
) stg
LEFT JOIN BL_3NF.ce_category cat ON cat.category_src_id = stg.category_src_id AND cat.source_entity = stg.src_entity
WHERE NOT EXISTS (SELECT 1 FROM BL_3NF.ce_product p WHERE p.product_src_id = stg.product_src_id AND p.source_entity = stg.src_entity);
COMMIT;


-- 7. EMPLOYEE
BEGIN;


UPDATE BL_3NF.ce_employee e
SET employee_name = stg.employee_name, 
    employee_role = stg.employee_role,
    department = stg.department, 
    update_dt = CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(employee_id AS VARCHAR), 'N/A') AS employee_src_id, 
           src_entity,
           COALESCE(MAX(CAST(employee_name AS TEXT)), 'N/A') AS employee_name, 
           COALESCE(MAX(CAST(employee_role AS TEXT)), 'N/A') AS employee_role,
           COALESCE(MAX(CAST(department AS TEXT)), 'Sales') AS department
    FROM (
        SELECT employee_id, employee_name, employee_role, department, 'sa_b2b.src_b2b_wholesale' AS src_entity 
        FROM sa_b2b.src_b2b_wholesale
        UNION ALL 
        SELECT employee_id, employee_name, employee_role, department, 'sa_b2c.src_b2c_retail' AS src_entity 
        FROM sa_b2c.src_b2c_retail
    ) s 
    GROUP BY employee_id, src_entity
) stg
WHERE e.employee_src_id = stg.employee_src_id 
  AND e.source_entity = stg.src_entity 
  AND (e.employee_name != stg.employee_name 
       OR COALESCE(e.employee_role, '') != stg.employee_role
       OR e.department != stg.department);

INSERT INTO BL_3NF.ce_employee (employee_name, employee_role, department, employee_src_id, source_system, source_entity, insert_dt, update_dt)
SELECT stg.employee_name, stg.employee_role, stg.department, stg.employee_src_id, 'STAGING', stg.src_entity, CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT COALESCE(CAST(employee_id AS VARCHAR), 'N/A') AS employee_src_id, 
           src_entity,
           COALESCE(MAX(CAST(employee_name AS TEXT)), 'N/A') AS employee_name, 
           COALESCE(MAX(CAST(employee_role AS TEXT)), 'N/A') AS employee_role,
           COALESCE(MAX(CAST(department AS TEXT)), 'Sales') AS department
    FROM (
        SELECT employee_id, employee_name, employee_role, department, 'sa_b2b.src_b2b_wholesale' AS src_entity 
        FROM sa_b2b.src_b2b_wholesale
        UNION ALL 
        SELECT employee_id, employee_name, employee_role, department, 'sa_b2c.src_b2c_retail' AS src_entity 
        FROM sa_b2c.src_b2c_retail
    ) s 
    GROUP BY employee_id, src_entity
) stg
WHERE NOT EXISTS (
    SELECT 1 FROM BL_3NF.ce_employee e 
    WHERE e.employee_src_id = stg.employee_src_id 
      AND e.source_entity = stg.src_entity
);

COMMIT;


-- 8. CUSTOMER B2B
BEGIN;
UPDATE BL_3NF.ce_customer_scd c
SET end_dt = CURRENT_TIMESTAMP, is_active = FALSE, update_dt = CURRENT_DATE
FROM sa_b2b.src_b2b_wholesale stg
WHERE c.customer_src_id = CAST(stg.customer_id AS VARCHAR) AND c.source_entity = 'sa_b2b.src_b2b_wholesale' AND c.is_active = TRUE 
  AND (c.customer_name != stg.company_name OR COALESCE(c.industry_sector, '') != COALESCE(stg.industry_sector, ''));

INSERT INTO BL_3NF.ce_customer_scd (customer_name, customer_type, industry_sector, customer_segment, customer_src_id, start_dt, end_dt, is_active, source_system, source_entity, insert_dt, update_dt)
SELECT COALESCE(MAX(CAST(stg.company_name AS TEXT)), 'N/A'), MAX('B2B'), MAX(CAST(stg.industry_sector AS TEXT)), NULL,
       COALESCE(CAST(stg.customer_id AS VARCHAR), 'N/A'), CURRENT_TIMESTAMP, '9999-12-31', TRUE, 'STAGING', 'sa_b2b.src_b2b_wholesale', CURRENT_DATE, CURRENT_DATE
FROM sa_b2b.src_b2b_wholesale stg
WHERE NOT EXISTS (
    SELECT 1 FROM BL_3NF.ce_customer_scd c WHERE c.customer_src_id = COALESCE(CAST(stg.customer_id AS VARCHAR), 'N/A') AND c.source_entity = 'sa_b2b.src_b2b_wholesale' AND c.is_active = TRUE
) GROUP BY stg.customer_id;
COMMIT;


-- 9. CUSTOMER B2C
BEGIN;
UPDATE BL_3NF.ce_customer_scd c
SET end_dt = CURRENT_TIMESTAMP, is_active = FALSE, update_dt = CURRENT_DATE
FROM sa_b2c.src_b2c_retail stg
WHERE c.customer_src_id = CAST(stg.customer_id AS VARCHAR) AND c.source_entity = 'sa_b2c.src_b2c_retail' AND c.is_active = TRUE 
  AND (c.customer_name != stg.customer_name OR COALESCE(c.customer_segment, '') != COALESCE(stg.customer_segment, '') OR COALESCE(c.contact_email, '') != COALESCE(stg.customer_email, ''));

INSERT INTO BL_3NF.ce_customer_scd (customer_name, customer_type, contact_email, contact_phone, customer_segment, customer_src_id, start_dt, end_dt, is_active, source_system, source_entity, insert_dt, update_dt)
SELECT COALESCE(MAX(CAST(stg.customer_name AS TEXT)), 'N/A'), MAX('B2C'), MAX(CAST(stg.customer_email AS TEXT)), MAX(CAST(stg.customer_phone AS TEXT)), MAX(CAST(stg.customer_segment AS TEXT)),
       COALESCE(CAST(stg.customer_id AS VARCHAR), 'N/A'), CURRENT_TIMESTAMP, '9999-12-31', TRUE, 'STAGING', 'sa_b2c.src_b2c_retail', CURRENT_DATE, CURRENT_DATE
FROM sa_b2c.src_b2c_retail stg
WHERE NOT EXISTS (
    SELECT 1 FROM BL_3NF.ce_customer_scd c WHERE c.customer_src_id = COALESCE(CAST(stg.customer_id AS VARCHAR), 'N/A') AND c.source_entity = 'sa_b2c.src_b2c_retail' AND c.is_active = TRUE
) GROUP BY stg.customer_id;
COMMIT;


-- 10. SALES
BEGIN;
INSERT INTO BL_3NF.ce_sales (
    product_surr_id, employee_surr_id, warehouse_surr_id, customer_surr_id, 
    order_date, order_type, quantity_sold, total_sales, total_cost, 
    discount_percent, final_b2b_sales, invoice_payment_days, payment_method, 
    order_src_id, source_system, source_entity, insert_dt, update_dt
)
SELECT 
    COALESCE(p.product_surr_id, -1), COALESCE(e.employee_surr_id, -1), COALESCE(w.warehouse_surr_id, -1), COALESCE(c.customer_surr_id, -1),
    CAST(stg.order_date AS DATE), CAST(stg.order_type AS VARCHAR), COALESCE(CAST(stg.quantity_sold AS NUMERIC), 0), 
    COALESCE(CAST(stg.total_sales AS NUMERIC), 0), COALESCE(CAST(stg.total_cost AS NUMERIC), 0),
    CAST(stg.discount_percent AS NUMERIC), CAST(stg.final_b2b_sales AS NUMERIC), CAST(stg.invoice_payment_days AS INTEGER), 
    CAST(stg.payment_method AS VARCHAR), COALESCE(CAST(stg.order_id AS VARCHAR), 'N/A'), 'STAGING', CAST(stg.src_entity AS VARCHAR), CURRENT_DATE, CURRENT_DATE
FROM (
    SELECT order_id, order_date, 'B2B' AS order_type, product_id, warehouse_id, customer_id, employee_id, quantity_sold, total_sales, total_cost, discount_percent, final_b2b_sales, invoice_payment_days, NULL AS payment_method, 'sa_b2b.src_b2b_wholesale' AS src_entity FROM sa_b2b.src_b2b_wholesale
    UNION ALL
    SELECT order_id, order_date, 'B2C' AS order_type, product_id, warehouse_id, customer_id, employee_id, quantity_sold, total_sales, total_cost, NULL, NULL, NULL, payment_method, 'sa_b2c.src_b2c_retail' AS src_entity FROM sa_b2c.src_b2c_retail
) stg
LEFT JOIN BL_3NF.ce_product p ON p.product_src_id = CAST(stg.product_id AS VARCHAR) AND p.source_entity = stg.src_entity
LEFT JOIN BL_3NF.ce_warehouse w ON w.warehouse_src_id = CAST(stg.warehouse_id AS VARCHAR) AND w.source_entity = stg.src_entity
LEFT JOIN BL_3NF.ce_employee e ON e.employee_src_id = CAST(stg.employee_id AS VARCHAR) AND e.source_entity = stg.src_entity
LEFT JOIN BL_3NF.ce_customer_scd c ON c.customer_src_id = CAST(stg.customer_id AS VARCHAR) AND c.source_entity = stg.src_entity AND c.is_active = TRUE
WHERE NOT EXISTS (
    SELECT 1 FROM BL_3NF.ce_sales f WHERE f.order_src_id = COALESCE(CAST(stg.order_id AS VARCHAR), 'N/A') AND f.source_entity = CAST(stg.src_entity AS VARCHAR)
);
COMMIT;

