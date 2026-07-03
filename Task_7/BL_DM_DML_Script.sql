BEGIN;
INSERT INTO bl_dm.dim_employee (
    employee_surr_id, employee_number, employee_name, employee_role, department,
    source_id, source_system, source_entity, insert_dt, update_dt
)
SELECT 
    -1, 'n.a.', 'Not Applicable', 'n.a.', 'n.a.',
    '-1', 'MANUAL', 'MANUAL', '1990-01-01'::DATE, '1990-01-01'::DATE
WHERE NOT EXISTS (
    SELECT 1 FROM bl_dm.dim_employee WHERE employee_surr_id = -1
);
COMMIT;

BEGIN;
INSERT INTO bl_dm.dim_customer_scd (
    customer_surr_id, customer_identifier, customer_name, customer_type,
    company_name, customer_email, customer_phone, customer_segment,
    contact_phone, contact_email, industry_sector, 
    start_dt, end_dt, is_active,
    source_id, source_system, source_entity, insert_dt, update_dt
)
SELECT 
    -1, 'n.a.', 'Not Applicable', 'n.a.',
    'Not Applicable', 'n.a.', 'n.a.', 'n.a.',
    'n.a.', 'n.a.', 'n.a.', 
    '1990-01-01 00:00:00'::TIMESTAMP, '9999-12-31 23:59:59'::TIMESTAMP, 'Y',
    '-1', 'MANUAL', 'MANUAL', '1990-01-01'::DATE, '1990-01-01'::DATE
WHERE NOT EXISTS (
    SELECT 1 FROM bl_dm.dim_customer_scd WHERE customer_surr_id = -1
);
COMMIT;

BEGIN;
INSERT INTO bl_dm.dim_warehouse (
    warehouse_surr_id, warehouse_identifier, address, city, state, postal_code,
    country_identifier, country_name, region_id, location_id,
    warehouse_name, warehouse_type, capacity_pallets, warehouse_manager,
    source_id, source_system, source_entity, insert_dt, update_dt
)
SELECT 
    -1, 'n.a.', 'Not Applicable', 'n.a.', 'n.a.', 'n.a.',
    'n.a.', 'Not Applicable', -1, -1,
    'Not Applicable', 'n.a.', -1, 'Not Applicable',
    '-1', 'MANUAL', 'MANUAL', '1990-01-01'::DATE, '1990-01-01'::DATE
WHERE NOT EXISTS (
    SELECT 1 FROM bl_dm.dim_warehouse WHERE warehouse_surr_id = -1
);
COMMIT;

BEGIN;
INSERT INTO bl_dm.dim_product (
    product_surr_id, product_number, product_name, description,
    description_detail_1, description_detail_2, description_detail_3, description_detail_4,
    standard_cost, list_price, category_id, category_name,
    source_id, source_system, source_entity, insert_dt, update_dt
)
SELECT 
    -1, 'n.a.', 'Not Applicable', 'Not Applicable',
    'n.a.', 'n.a.', 'n.a.', 'n.a.',
    -1, -1, -1, 'Not Applicable',
    '-1', 'MANUAL', 'MANUAL', '1990-01-01'::DATE, '1990-01-01'::DATE
WHERE NOT EXISTS (
    SELECT 1 FROM bl_dm.dim_product WHERE product_surr_id = -1
);
COMMIT;