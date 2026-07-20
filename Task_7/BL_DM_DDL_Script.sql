BEGIN;

CREATE SCHEMA IF NOT EXISTS bl_dm;

-- SEKWENCJE
CREATE SEQUENCE IF NOT EXISTS bl_dm.seq_dim_employee START 1;
CREATE SEQUENCE IF NOT EXISTS bl_dm.seq_dim_customer_scd START 1;
CREATE SEQUENCE IF NOT EXISTS bl_dm.seq_dim_warehouse START 1;
CREATE SEQUENCE IF NOT EXISTS bl_dm.seq_dim_product START 1;

-- DIM_DATE
CREATE TABLE IF NOT EXISTS bl_dm.dim_date (
    date_id BIGINT NOT NULL,
    full_date DATE NOT NULL,
    month_name VARCHAR(50),
    quarter_num INT,
    year_num INT,
    day_of_week INT,
    day_name VARCHAR(50),
    day_of_month INT,
    day_of_year INT,
    week_of_year INT,
    month_num INT,
    insert_dt DATE NOT NULL,
    update_dt DATE NOT NULL,
    CONSTRAINT pk_dim_date PRIMARY KEY (date_id)
);

-- DIM_EMPLOYEE
CREATE TABLE IF NOT EXISTS bl_dm.dim_employee (
    employee_surr_id BIGINT DEFAULT nextval('bl_dm.seq_dim_employee') NOT NULL,
    employee_src_id VARCHAR(255) NOT NULL,
    employee_name VARCHAR(100) NOT NULL,
    employee_role VARCHAR(100),
    department VARCHAR(100),
    source_system VARCHAR(255) NOT NULL,
    source_entity VARCHAR(255) NOT NULL,
    insert_dt DATE NOT NULL,
    update_dt DATE NOT NULL,
    CONSTRAINT pk_dim_employee PRIMARY KEY (employee_surr_id)
);

-- DIM_CUSTOMER_SCD
CREATE TABLE IF NOT EXISTS bl_dm.dim_customer_scd (
    customer_surr_id BIGINT DEFAULT nextval('bl_dm.seq_dim_customer_scd') NOT NULL,
    customer_src_id VARCHAR(255) NOT NULL,
    customer_name VARCHAR(200) NOT NULL,
    customer_type VARCHAR(100),
    company_name VARCHAR(200),
    customer_email VARCHAR(100),
    customer_phone VARCHAR(50),
    customer_segment VARCHAR(100),
    contact_phone VARCHAR(50),
    contact_email VARCHAR(100),
    industry_sector VARCHAR(100),
    start_dt TIMESTAMP NOT NULL,
    end_dt TIMESTAMP NOT NULL,
    is_active BOOLEAN NOT NULL,
    source_system VARCHAR(255) NOT NULL,
    source_entity VARCHAR(255) NOT NULL,
    insert_dt DATE NOT NULL,
    update_dt DATE NOT NULL,
    CONSTRAINT pk_dim_customer_scd PRIMARY KEY (customer_surr_id),
    CONSTRAINT uq_dim_customer_scd UNIQUE (customer_src_id, start_dt)
);

-- DIM_WAREHOUSE
CREATE TABLE IF NOT EXISTS bl_dm.dim_warehouse (
    warehouse_surr_id BIGINT DEFAULT nextval('bl_dm.seq_dim_warehouse') NOT NULL,
    warehouse_src_id VARCHAR(255) NOT NULL,
    address VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(100),
    postal_code VARCHAR(30),
    country_src_id VARCHAR(255),
    country_name VARCHAR(150),
    region_id INT,
    location_id INT,
    warehouse_name VARCHAR(150) NOT NULL,
    warehouse_type VARCHAR(50),
    capacity_pallets INT,
    warehouse_manager VARCHAR(150),
    source_system VARCHAR(255) NOT NULL,
    source_entity VARCHAR(255) NOT NULL,
    insert_dt DATE NOT NULL,
    update_dt DATE NOT NULL,
    CONSTRAINT pk_dim_warehouse PRIMARY KEY (warehouse_surr_id)
);

-- DIM_PRODUCT
CREATE TABLE IF NOT EXISTS bl_dm.dim_product (
    product_surr_id BIGINT DEFAULT nextval('bl_dm.seq_dim_product') NOT NULL,
    product_src_id VARCHAR(255) NOT NULL,
    product_name VARCHAR(150) NOT NULL,
    description VARCHAR(255),
    description_detail_1 VARCHAR(255),
    description_detail_2 VARCHAR(255),
    description_detail_3 VARCHAR(255),
    description_detail_4 VARCHAR(255),
    standard_cost NUMERIC(15, 4),
    list_price NUMERIC(15, 4),
    category_id INT,
    category_name VARCHAR(100),
    source_system VARCHAR(255) NOT NULL,
    source_entity VARCHAR(255) NOT NULL,
    insert_dt DATE NOT NULL,
    update_dt DATE NOT NULL,
    CONSTRAINT pk_dim_product PRIMARY KEY (product_surr_id)
);

-- FCT_SALES
CREATE TABLE IF NOT EXISTS bl_dm.fct_sales (
    order_src_id VARCHAR(255) NOT NULL,
    event_dt DATE NOT NULL,
    date_id BIGINT NOT NULL,
    product_surr_id BIGINT NOT NULL,
    customer_surr_id BIGINT NOT NULL,
    employee_surr_id BIGINT NOT NULL,
    warehouse_surr_id BIGINT NOT NULL,
    order_type VARCHAR(150),
    payment_method VARCHAR(50),
    invoice_payment_days INT,
    discount_percent NUMERIC(5, 2),
    quantity_sold INT NOT NULL,
    total_sales NUMERIC(15, 2) NOT NULL,
    total_cost NUMERIC(15, 2),
    final_b2b_sales NUMERIC(15, 2),
    unit_price_calc NUMERIC(15, 4),
    source_system VARCHAR(255) NOT NULL,
    source_entity VARCHAR(255) NOT NULL,
    insert_dt DATE NOT NULL,
    update_dt DATE NOT NULL,
    CONSTRAINT fk_fct_date FOREIGN KEY (date_id) REFERENCES bl_dm.dim_date(date_id),
    CONSTRAINT fk_fct_product FOREIGN KEY (product_surr_id) REFERENCES bl_dm.dim_product(product_surr_id),
    CONSTRAINT fk_fct_customer FOREIGN KEY (customer_surr_id) REFERENCES bl_dm.dim_customer_scd(customer_surr_id),
    CONSTRAINT fk_fct_employee FOREIGN KEY (employee_surr_id) REFERENCES bl_dm.dim_employee(employee_surr_id),
    CONSTRAINT fk_fct_warehouse FOREIGN KEY (warehouse_surr_id) REFERENCES bl_dm.dim_warehouse(warehouse_surr_id)
);

COMMIT;