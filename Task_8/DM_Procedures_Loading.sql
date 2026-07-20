BEGIN;

CREATE SCHEMA IF NOT EXISTS bl_cl;

CREATE SEQUENCE IF NOT EXISTS bl_cl.seq_mta_logs START 1;


CREATE TABLE IF NOT EXISTS bl_cl.mta_logs (
    log_id BIGINT DEFAULT nextval('bl_cl.seq_mta_logs') NOT NULL,
    log_dt TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    procedure_name VARCHAR(100) NOT NULL,
    rows_affected INT NOT NULL,
    log_message TEXT,
    CONSTRAINT pk_mta_logs PRIMARY KEY (log_id)
);

DROP TYPE IF EXISTS bl_cl.t_employee_rec CASCADE;
CREATE TYPE bl_cl.t_employee_rec AS (
    emp_src_id VARCHAR(255),
    emp_name VARCHAR(100),
    emp_role VARCHAR(100),
    emp_dept VARCHAR(100),
    sys_name VARCHAR(255),
    ent_name VARCHAR(255)
);


CREATE OR REPLACE PROCEDURE bl_cl.prc_log_event(
    p_proc_name VARCHAR, 
    p_rows_affected INT, 
    p_message TEXT DEFAULT 'SUCCESS'
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO bl_cl.mta_logs (procedure_name, rows_affected, log_message) 
    VALUES (p_proc_name, p_rows_affected, p_message);
END;
$$;

COMMIT;


CREATE OR REPLACE PROCEDURE bl_cl.prc_load_dim_employee()
LANGUAGE plpgsql
AS $$
DECLARE
    v_cur REFCURSOR;
    v_rec bl_cl.t_employee_rec;
    v_upd INT;
    v_ins INT;
    v_total_rows INT := 0;
BEGIN
    OPEN v_cur FOR
        SELECT 
            employee_surr_id::VARCHAR, 
            COALESCE(employee_name, 'N/A'), 
            COALESCE(employee_role, 'N/A'),
            COALESCE(department, 'N/A'),
            'BL_3NF', 
            'CE_EMPLOYEE'
        FROM bl_3nf.ce_employee
        WHERE employee_surr_id != -1; 

    LOOP
        FETCH v_cur INTO v_rec;
        EXIT WHEN NOT FOUND;

        
        UPDATE bl_dm.dim_employee
        SET employee_name = v_rec.emp_name, 
            employee_role = v_rec.emp_role, 
            department = v_rec.emp_dept, 
            update_dt = CURRENT_DATE
        WHERE employee_src_id = v_rec.emp_src_id
          AND (employee_name != v_rec.emp_name 
               OR COALESCE(employee_role, '') != v_rec.emp_role 
               OR department != v_rec.emp_dept);
          
        GET DIAGNOSTICS v_upd = ROW_COUNT;

        IF v_upd = 0 AND NOT EXISTS (SELECT 1 FROM bl_dm.dim_employee WHERE employee_src_id = v_rec.emp_src_id) THEN
            
            INSERT INTO bl_dm.dim_employee (employee_src_id, employee_name, employee_role, department, source_system, source_entity, insert_dt, update_dt)
            VALUES (v_rec.emp_src_id, v_rec.emp_name, v_rec.emp_role, v_rec.emp_dept, v_rec.sys_name, v_rec.ent_name, CURRENT_DATE, CURRENT_DATE);
            GET DIAGNOSTICS v_ins = ROW_COUNT;
        ELSE
            v_ins := 0;
        END IF;

        v_total_rows := v_total_rows + v_upd + v_ins;
    END LOOP;
    CLOSE v_cur;

    
    CALL bl_cl.prc_log_event('prc_load_dim_employee', v_total_rows);
END;
$$;


CREATE OR REPLACE PROCEDURE bl_cl.prc_load_dim_warehouse()
LANGUAGE plpgsql
AS $$
DECLARE
    v_sql TEXT;
    v_rows_affected INT;
BEGIN
    v_sql := '
    WITH src AS (
        SELECT
            w.warehouse_surr_id::VARCHAR AS src_id,
            COALESCE(l.address, ''N/A'') AS address,
            COALESCE(l.city, ''N/A'') AS city,
            COALESCE(l.state, ''N/A'') AS state,
            COALESCE(l.postal_code, ''N/A'') AS postal_code,
            COALESCE(c.country_surr_id::VARCHAR, ''N/A'') AS country_id,
            COALESCE(c.country_name, ''N/A'') AS country_name,
            COALESCE(r.region_surr_id, -1) AS region_id,
            COALESCE(l.location_surr_id, -1) AS location_id,
            COALESCE(w.warehouse_name, ''N/A'') AS warehouse_name,
            COALESCE(w.warehouse_type, ''N/A'') AS warehouse_type,
            COALESCE(w.capacity_pallets, 0) AS capacity_pallets,
            COALESCE(w.warehouse_manager, ''N/A'') AS warehouse_manager
        FROM bl_3nf.ce_warehouse w
        LEFT JOIN bl_3nf.ce_location l ON w.location_surr_id = l.location_surr_id
        LEFT JOIN bl_3nf.ce_country c ON l.country_surr_id = c.country_surr_id
        LEFT JOIN bl_3nf.ce_region r ON c.region_surr_id = r.region_surr_id
        WHERE w.warehouse_surr_id != -1
    ),
    upd AS (
        UPDATE bl_dm.dim_warehouse d
        SET address = s.address, city = s.city, state = s.state, postal_code = s.postal_code,
            country_src_id = s.country_id, country_name = s.country_name, region_id = s.region_id, location_id = s.location_id,
            warehouse_name = s.warehouse_name, warehouse_type = s.warehouse_type, capacity_pallets = s.capacity_pallets,
            warehouse_manager = s.warehouse_manager, update_dt = CURRENT_DATE
        FROM src s
        WHERE d.warehouse_src_id = s.src_id
          AND (d.warehouse_name IS DISTINCT FROM s.warehouse_name OR d.address IS DISTINCT FROM s.address)
        RETURNING 1
    ),
    ins AS (
        INSERT INTO bl_dm.dim_warehouse (warehouse_src_id, address, city, state, postal_code, country_src_id, country_name, region_id, location_id, warehouse_name, warehouse_type, capacity_pallets, warehouse_manager, source_system, source_entity, insert_dt, update_dt)
        SELECT s.src_id, s.address, s.city, s.state, s.postal_code, s.country_id, s.country_name, s.region_id, s.location_id, s.warehouse_name, s.warehouse_type, s.capacity_pallets, s.warehouse_manager, ''BL_3NF'', ''CE_WAREHOUSE'', CURRENT_DATE, CURRENT_DATE
        FROM src s
        WHERE NOT EXISTS (SELECT 1 FROM bl_dm.dim_warehouse d WHERE d.warehouse_src_id = s.src_id)
        RETURNING 1
    )
    SELECT (SELECT count(*) FROM upd) + (SELECT count(*) FROM ins);';

    EXECUTE v_sql INTO v_rows_affected;
    CALL bl_cl.prc_log_event('prc_load_dim_warehouse', v_rows_affected);
END;
$$;


CREATE OR REPLACE PROCEDURE bl_cl.prc_load_dim_product()
LANGUAGE plpgsql
AS $$
DECLARE
    rec RECORD;
    v_upd INT;
    v_ins INT;
    v_total_rows INT := 0;
BEGIN
    FOR rec IN (
        SELECT
            p.product_surr_id::VARCHAR AS src_id,
            COALESCE(p.product_name, 'N/A') AS p_name,
            COALESCE(p.description, 'N/A') AS descr,
            COALESCE(p.description_detal_1_b2c, 'N/A') AS det1,
            COALESCE(p.description_detal_2_b2c, 'N/A') AS det2,
            COALESCE(p.description_detal_3_b2b, 'N/A') AS det3,
            COALESCE(p.description_detal_4_b2b, 'N/A') AS det4,
            COALESCE(p.standard_cost, 0) AS cost,
            COALESCE(p.list_price, 0) AS price,
            COALESCE(c.category_surr_id, -1) AS cat_id,
            COALESCE(c.category_name, 'N/A') AS cat_name
        FROM bl_3nf.ce_product p
        LEFT JOIN bl_3nf.ce_category c ON p.category_surr_id = c.category_surr_id
        WHERE p.product_surr_id != -1
    ) LOOP
        
        UPDATE bl_dm.dim_product
        SET product_name = rec.p_name, description = rec.descr, description_detail_1 = rec.det1,
            description_detail_2 = rec.det2, description_detail_3 = rec.det3, description_detail_4 = rec.det4,
            standard_cost = rec.cost, list_price = rec.price, category_id = rec.cat_id, category_name = rec.cat_name,
            update_dt = CURRENT_DATE
        WHERE product_src_id = rec.src_id
          AND (product_name != rec.p_name 
               OR standard_cost != rec.cost 
               OR list_price != rec.price 
               OR category_id != rec.cat_id);          
        GET DIAGNOSTICS v_upd = ROW_COUNT;

        IF v_upd = 0 AND NOT EXISTS (SELECT 1 FROM bl_dm.dim_product WHERE product_src_id = rec.src_id) THEN
            INSERT INTO bl_dm.dim_product (product_src_id, product_name, description, description_detail_1, description_detail_2, description_detail_3, description_detail_4, standard_cost, list_price, category_id, category_name, source_system, source_entity, insert_dt, update_dt)
            VALUES (rec.src_id, rec.p_name, rec.descr, rec.det1, rec.det2, rec.det3, rec.det4, rec.cost, rec.price, rec.cat_id, rec.cat_name, 'BL_3NF', 'CE_PRODUCT', CURRENT_DATE, CURRENT_DATE);
            GET DIAGNOSTICS v_ins = ROW_COUNT;
        ELSE
            v_ins := 0;
        END IF;

        v_total_rows := v_total_rows + v_upd + v_ins;
    END LOOP;

    CALL bl_cl.prc_log_event('prc_load_dim_product', v_total_rows);
END;
$$;

CREATE OR REPLACE PROCEDURE bl_cl.prc_load_dim_customer_scd()
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows_upd INT;
    v_rows_ins INT;
BEGIN
  
    UPDATE bl_dm.dim_customer_scd d
    SET end_dt = CURRENT_TIMESTAMP, 
        is_active = FALSE, 
        update_dt = CURRENT_DATE
    FROM bl_3nf.ce_customer_scd c
    WHERE d.customer_src_id = c.customer_src_id 
      AND d.is_active = TRUE
      AND c.is_active = TRUE
     
      AND d.start_dt < c.start_dt;
      
    GET DIAGNOSTICS v_rows_upd = ROW_COUNT;

 
    INSERT INTO bl_dm.dim_customer_scd (
        customer_src_id, customer_name, customer_type, company_name, customer_email,
        customer_phone, customer_segment, contact_phone, contact_email, industry_sector,
        start_dt, end_dt, is_active, source_system, source_entity, insert_dt, update_dt
    )
    SELECT
        c.customer_src_id, 
        COALESCE(c.customer_name, 'N/A'), 
        COALESCE(c.customer_type, 'N/A'),
        'N/A', 
        COALESCE(c.contact_email, 'N/A'), 
        COALESCE(c.contact_phone, 'N/A'), 
        COALESCE(c.customer_segment, 'N/A'),
        'N/A', 
        'N/A', 
        COALESCE(c.industry_sector, 'N/A'),
        c.start_dt, 
        c.end_dt, 
        c.is_active, 
        'BL_3NF', 
        'CE_CUSTOMER_SCD', 
        CURRENT_DATE, 
        CURRENT_DATE
    FROM bl_3nf.ce_customer_scd c
    WHERE c.customer_surr_id != -1
      AND NOT EXISTS (
          SELECT 1 FROM bl_dm.dim_customer_scd d
          WHERE d.customer_src_id = c.customer_src_id
            AND d.start_dt = c.start_dt
      );
      
    GET DIAGNOSTICS v_rows_ins = ROW_COUNT;

    CALL bl_cl.prc_log_event('prc_load_dim_customer_scd', v_rows_upd + v_rows_ins);
END;
$$;

