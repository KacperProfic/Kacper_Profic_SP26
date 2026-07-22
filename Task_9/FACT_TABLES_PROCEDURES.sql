CREATE OR REPLACE PROCEDURE bl_cl.prc_load_ce_sales()
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_rows_affected INTEGER := 0;
BEGIN
    WITH src_sales AS (
        
        SELECT 
            COALESCE(p.product_surr_id, -1) AS product_surr_id,
            COALESCE(e.employee_surr_id, -1) AS employee_surr_id,
            COALESCE(w.warehouse_surr_id, -1) AS warehouse_surr_id,
            COALESCE(c.customer_surr_id, -1) AS customer_surr_id,
            CAST(NULLIF(src.order_date, '') AS DATE) AS order_date,
            CAST(COALESCE(NULLIF(src.order_type, ''), 'B2C') AS VARCHAR) AS order_type,
            CAST(COALESCE(NULLIF(src.quantity_sold, ''), '0') AS INT4) AS quantity_sold,
            CAST(COALESCE(NULLIF(src.total_sales, ''), '0') AS NUMERIC(15,2)) AS total_sales,
            CAST(COALESCE(NULLIF(src.total_cost, ''), '0') AS NUMERIC(15,2)) AS total_cost,
            NULL::NUMERIC(5,2) AS discount_percent,
            NULL::NUMERIC(15,2) AS final_b2b_sales,
            NULL::INT4 AS invoice_payment_days,
            CAST(src.payment_method AS VARCHAR) AS payment_method,
            CAST(src.order_id AS VARCHAR) AS order_src_id,
            'SA_B2C'::VARCHAR AS source_system,
            'SRC_B2C_RETAIL'::VARCHAR AS source_entity
        FROM sa_b2c.src_b2c_retail src
        LEFT JOIN bl_3nf.ce_product p ON src.product_id = p.product_src_id AND p.source_system = 'SA_B2C'
        LEFT JOIN bl_3nf.ce_employee e ON src.employee_id = e.employee_src_id AND e.source_system = 'SA_B2C'
        LEFT JOIN bl_3nf.ce_warehouse w ON src.warehouse_id = w.warehouse_src_id AND w.source_system = 'SA_B2C'
        LEFT JOIN bl_3nf.ce_customer_scd c ON src.customer_id = c.customer_src_id AND c.source_system = 'SA_B2C' AND c.is_active = TRUE
        WHERE src.order_id IS NOT NULL
        
        UNION ALL
        
        
        SELECT 
            COALESCE(p.product_surr_id, -1) AS product_surr_id,
            COALESCE(e.employee_surr_id, -1) AS employee_surr_id,
            COALESCE(w.warehouse_surr_id, -1) AS warehouse_surr_id,
            COALESCE(c.customer_surr_id, -1) AS customer_surr_id,
            CAST(NULLIF(src.order_date, '') AS DATE) AS order_date,
            CAST(COALESCE(NULLIF(src.order_type, ''), 'B2B') AS VARCHAR) AS order_type,
            CAST(COALESCE(NULLIF(src.quantity_sold, ''), '0') AS INT4) AS quantity_sold,
            CAST(COALESCE(NULLIF(src.total_sales, ''), '0') AS NUMERIC(15,2)) AS total_sales,
            CAST(COALESCE(NULLIF(src.total_cost, ''), '0') AS NUMERIC(15,2)) AS total_cost,
            CAST(NULLIF(src.discount_percent, '') AS NUMERIC(5,2)) AS discount_percent,
            CAST(NULLIF(src.final_b2b_sales, '') AS NUMERIC(15,2)) AS final_b2b_sales,
            CAST(NULLIF(src.invoice_payment_days, '') AS INT4) AS invoice_payment_days,
            NULL::VARCHAR AS payment_method,
            CAST(src.order_id AS VARCHAR) AS order_src_id,
            'SA_B2B'::VARCHAR AS source_system,
            'SRC_B2B_WHOLESALE'::VARCHAR AS source_entity
        FROM sa_b2b.src_b2b_wholesale src
        LEFT JOIN bl_3nf.ce_product p ON src.product_id = p.product_src_id AND p.source_system = 'SA_B2B'
        LEFT JOIN bl_3nf.ce_employee e ON src.employee_id = e.employee_src_id AND e.source_system = 'SA_B2B'
        LEFT JOIN bl_3nf.ce_warehouse w ON src.warehouse_id = w.warehouse_src_id AND w.source_system = 'SA_B2B'
        LEFT JOIN bl_3nf.ce_customer_scd c ON src.customer_id = c.customer_src_id AND c.source_system = 'SA_B2B' AND c.is_active = TRUE
        WHERE src.order_id IS NOT NULL
    )
    INSERT INTO bl_3nf.ce_sales (
        sales_surr_id, product_surr_id, employee_surr_id, warehouse_surr_id, customer_surr_id,
        order_date, order_type, quantity_sold, total_sales, total_cost, 
        discount_percent, final_b2b_sales, invoice_payment_days, payment_method,
        order_src_id, source_system, source_entity, insert_dt, update_dt
    )
    SELECT 
        nextval('bl_3nf.seq_ce_sales'), product_surr_id, employee_surr_id, warehouse_surr_id, customer_surr_id,
        order_date, order_type, quantity_sold, total_sales, total_cost,
        discount_percent, final_b2b_sales, invoice_payment_days, payment_method,
        order_src_id, source_system, source_entity, current_date, current_date
    FROM src_sales
    ON CONFLICT (order_src_id, source_system, source_entity) 
    DO UPDATE SET
        product_surr_id = EXCLUDED.product_surr_id,
        employee_surr_id = EXCLUDED.employee_surr_id,
        warehouse_surr_id = EXCLUDED.warehouse_surr_id,
        customer_surr_id = EXCLUDED.customer_surr_id,
        order_date = EXCLUDED.order_date,
        quantity_sold = EXCLUDED.quantity_sold,
        total_sales = EXCLUDED.total_sales,
        total_cost = EXCLUDED.total_cost,
        discount_percent = EXCLUDED.discount_percent,
        final_b2b_sales = EXCLUDED.final_b2b_sales,
        invoice_payment_days = EXCLUDED.invoice_payment_days,
        payment_method = EXCLUDED.payment_method,
        update_dt = current_date;
        
    GET DIAGNOSTICS v_rows_affected = ROW_COUNT;
    
    CALL bl_cl.prc_log_event('prc_load_ce_sales', v_rows_affected, 'SUCCESS');
    
EXCEPTION
    WHEN OTHERS THEN
        CALL bl_cl.prc_log_event('prc_load_ce_sales', v_rows_affected, 'ERROR: ' || SQLERRM);
        RAISE; 
END;
$procedure$;

CREATE OR REPLACE PROCEDURE bl_cl.prc_load_fct_sales_partition(p_target_month DATE)
LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_partition_name VARCHAR;
    v_start_date DATE;
    v_end_date DATE;
    v_rows_affected INT;
    v_sql TEXT;
BEGIN
    
    v_start_date := date_trunc('month', p_target_month)::DATE;
    v_end_date := (v_start_date + interval '1 month')::DATE;
    v_partition_name := 'fct_sales_' || to_char(v_start_date, 'YYYY_MM');

    
    EXECUTE format('DROP TABLE IF EXISTS bl_dm.%I_staging', v_partition_name);
    EXECUTE format('CREATE TABLE bl_dm.%I_staging (LIKE bl_dm.fct_sales INCLUDING ALL)', v_partition_name);

  
    v_sql := format('
        INSERT INTO bl_dm.%I_staging
        SELECT 
            s.order_src_id, 
            s.order_date AS event_dt, 
            TO_CHAR(s.order_date, ''YYYYMMDD'')::INT8 AS date_id,
            COALESCE(dp.product_surr_id, -1) AS product_surr_id,
            COALESCE(dc.customer_surr_id, -1) AS customer_surr_id,
            COALESCE(de.employee_surr_id, -1) AS employee_surr_id,
            COALESCE(dw.warehouse_surr_id, -1) AS warehouse_surr_id,
            s.order_type, s.payment_method, s.invoice_payment_days, s.discount_percent,
            s.quantity_sold, s.total_sales, s.total_cost, s.final_b2b_sales,
            (s.total_sales / NULLIF(s.quantity_sold, 0)) AS unit_price_calc,
            s.source_system, s.source_entity, 
            CURRENT_DATE AS insert_dt, 
            CURRENT_DATE AS update_dt
        FROM bl_3nf.ce_sales s
        -- Mapowanie kluczy wg logiki zasilania Twoich wymiarów (src_id = surr_id z 3NF)
        LEFT JOIN bl_dm.dim_product dp ON dp.product_src_id = s.product_surr_id::VARCHAR
        LEFT JOIN bl_dm.dim_employee de ON de.employee_src_id = s.employee_surr_id::VARCHAR
        LEFT JOIN bl_dm.dim_warehouse dw ON dw.warehouse_src_id = s.warehouse_surr_id::VARCHAR
        -- Klienci SCD2 są powiązani za pomocą oryginalnego customer_src_id
        LEFT JOIN bl_3nf.ce_customer_scd c3 ON s.customer_surr_id = c3.customer_surr_id
        LEFT JOIN bl_dm.dim_customer_scd dc ON dc.customer_src_id = c3.customer_src_id AND dc.is_active = TRUE
        WHERE s.order_date >= %L AND s.order_date < %L;
    ', v_partition_name, v_start_date, v_end_date);
    
    EXECUTE v_sql;
    GET DIAGNOSTICS v_rows_affected = ROW_COUNT;

   
    BEGIN
        EXECUTE format('ALTER TABLE bl_dm.fct_sales DETACH PARTITION bl_dm.%I', v_partition_name);
        EXECUTE format('DROP TABLE IF EXISTS bl_dm.%I', v_partition_name);
    EXCEPTION WHEN OTHERS THEN
        
    END;

    
    EXECUTE format('
        ALTER TABLE bl_dm.fct_sales ATTACH PARTITION bl_dm.%I_staging 
        FOR VALUES FROM (%L) TO (%L)
    ', v_partition_name, v_start_date, v_end_date);

    EXECUTE format('ALTER TABLE bl_dm.%I_staging RENAME TO %I', v_partition_name, v_partition_name);

    
    CALL bl_cl.prc_log_event('prc_load_fct_sales_partition', v_rows_affected, 'SUCCESS PARTITION: ' || v_partition_name);

EXCEPTION WHEN OTHERS THEN
    CALL bl_cl.prc_log_event('prc_load_fct_sales_partition', 0, 'ERROR: ' || SQLERRM);
    RAISE;
END;
$procedure$;

