BEGIN;

CREATE SCHEMA IF NOT EXISTS BL_3NF;


CREATE SEQUENCE IF NOT EXISTS BL_3NF.seq_ce_category START 1;
CREATE SEQUENCE IF NOT EXISTS BL_3NF.seq_ce_region START 1;
CREATE SEQUENCE IF NOT EXISTS BL_3NF.seq_ce_product START 1;
CREATE SEQUENCE IF NOT EXISTS BL_3NF.seq_ce_employee START 1;
CREATE SEQUENCE IF NOT EXISTS BL_3NF.seq_ce_country START 1;
CREATE SEQUENCE IF NOT EXISTS BL_3NF.seq_ce_location START 1;
CREATE SEQUENCE IF NOT EXISTS BL_3NF.seq_ce_warehouse START 1;
CREATE SEQUENCE IF NOT EXISTS BL_3NF.seq_ce_customer_scd START 1;
CREATE SEQUENCE IF NOT EXISTS BL_3NF.seq_ce_sales START 1;


CREATE TABLE IF NOT EXISTS BL_3NF.ce_category(
    category_surr_id BIGINT DEFAULT nextval('BL_3NF.seq_ce_category'),
    category_name varchar(100) NOT NULL,
    category_src_id varchar(255) NOT NULL,
    source_system varchar(255) NOT NULL,
    source_entity varchar(255) NOT NULL,
    insert_dt date NOT NULL,
    update_dt date NOT NULL, 
    CONSTRAINT pk_ce_category PRIMARY KEY (category_surr_id)
);

CREATE TABLE IF NOT EXISTS BL_3NF.ce_region(
    region_surr_id BIGINT DEFAULT nextval('BL_3NF.seq_ce_region'),
    region_name varchar(100) NOT NULL,
    region_src_id varchar(255) NOT NULL,
    source_system varchar(255) NOT NULL,
    source_entity varchar(255) NOT NULL,
    insert_dt date NOT NULL,
    update_dt date NOT NULL,
    CONSTRAINT pk_ce_region PRIMARY KEY (region_surr_id)
);

CREATE TABLE IF NOT EXISTS BL_3NF.ce_product(
    product_surr_id bigint DEFAULT nextval('BL_3NF.seq_ce_product'),
    category_surr_id bigint NOT NULL,
    product_name varchar(150) NOT NULL,
    description varchar(255),
    description_detal_1_b2c varchar(255),
    description_detal_2_b2c varchar(255),
    description_detal_3_b2b varchar(255),
    description_detal_4_b2b varchar(255),
    standard_cost numeric(15,4) NOT NULL,
    list_price numeric(15,4) NOT NULL,
    product_src_id varchar(255) NOT NULL,
    source_system varchar(255) NOT NULL,
    source_entity varchar(255) NOT NULL,
    insert_dt date NOT NULL,
    update_dt date NOT NULL,
    CONSTRAINT pk_ce_product PRIMARY KEY (product_surr_id),
    CONSTRAINT fk_ce_product_ce_category FOREIGN KEY (category_surr_id) REFERENCES BL_3NF.ce_category(category_surr_id)
);

CREATE TABLE IF NOT EXISTS BL_3NF.ce_employee(
    employee_surr_id bigint DEFAULT nextval('BL_3NF.seq_ce_employee'),
    employee_name varchar(100) NOT NULL,
    department varchar(100) NOT NULL,
    employee_src_id varchar(255) NOT NULL,
    source_system varchar(255) NOT NULL,
    source_entity varchar(255) NOT NULL,
    insert_dt date NOT NULL,
    update_dt date NOT NULL,
    CONSTRAINT pk_ce_employee PRIMARY KEY (employee_surr_id)
);

CREATE TABLE IF NOT EXISTS BL_3NF.ce_country(
    country_surr_id bigint DEFAULT nextval('BL_3NF.seq_ce_country'),
    region_surr_id bigint NOT NULL,
    country_name varchar(150) NOT NULL,
    country_src_id varchar(255) NOT NULL,
    source_system varchar(255) NOT NULL,
    source_entity varchar(255) NOT NULL,
    insert_dt date NOT NULL,
    update_dt date NOT NULL,
    CONSTRAINT pk_ce_country PRIMARY KEY (country_surr_id),
    CONSTRAINT fk_ce_country_ce_region FOREIGN KEY (region_surr_id) REFERENCES BL_3NF.ce_region (region_surr_id)
);

CREATE TABLE IF NOT EXISTS BL_3NF.ce_location(
    location_surr_id bigint DEFAULT nextval('BL_3NF.seq_ce_location'),
    country_surr_id bigint NOT NULL,
    address varchar(255) NOT NULL,
    city varchar(100) NOT NULL,
    state varchar(100) NOT NULL,
    postal_code varchar(30) NOT NULL,
    location_src_id varchar(255) NOT NULL,
    source_system varchar(255) NOT NULL,
    source_entity varchar(255) NOT NULL,
    insert_dt date NOT NULL,
    update_dt date NOT NULL,
    CONSTRAINT pk_ce_location PRIMARY KEY (location_surr_id),
    CONSTRAINT fk_ce_location_ce_country FOREIGN KEY (country_surr_id) REFERENCES BL_3NF.ce_country (country_surr_id)
);

CREATE TABLE IF NOT EXISTS BL_3NF.ce_warehouse(
    warehouse_surr_id bigint DEFAULT nextval('BL_3NF.seq_ce_warehouse'),
    location_surr_id bigint NOT NULL,
    warehouse_name varchar(150) NOT NULL,
    warehouse_type varchar(50) NOT NULL,
    capacity_pallets int NOT NULL,
    warehouse_manager varchar(150) NOT NULL,
    warehouse_src_id varchar(255) NOT NULL,
    source_system varchar(255) NOT NULL,
    source_entity varchar(255) NOT NULL,
    insert_dt date NOT NULL,
    update_dt date NOT NULL,
    CONSTRAINT pk_ce_warehouse PRIMARY KEY (warehouse_surr_id),
    CONSTRAINT fk_ce_warehouse_ce_location FOREIGN KEY (location_surr_id) REFERENCES BL_3NF.ce_location (location_surr_id)
);

CREATE TABLE IF NOT EXISTS BL_3NF.ce_customer_scd(
    customer_surr_id bigint DEFAULT nextval('BL_3NF.seq_ce_customer_scd'),
    customer_name varchar(200),
    customer_type varchar(100),
    contact_email varchar(100),
    contact_phone varchar(50),
    industry_sector varchar(100),
    customer_segment varchar(100),
    customer_src_id varchar(255) NOT NULL,
    start_dt timestamp NOT NULL,
    end_dt timestamp NOT NULL,
    is_active boolean NOT NULL,
    source_system varchar(255) NOT NULL,
    source_entity varchar(255) NOT NULL,
    insert_dt date NOT NULL,
    update_dt date NOT NULL,
    CONSTRAINT pk_ce_customer_scd PRIMARY KEY (customer_surr_id),
    CONSTRAINT uq_ce_customer_active UNIQUE (customer_src_id, source_entity, start_dt)
);

CREATE TABLE IF NOT EXISTS BL_3NF.ce_sales(
    sales_surr_id bigint DEFAULT nextval('BL_3NF.seq_ce_sales'),
    product_surr_id bigint NOT NULL,
    employee_surr_id bigint NOT NULL,
    warehouse_surr_id bigint NOT NULL,
    customer_surr_id bigint NOT NULL,
    order_date date NOT NULL,
    order_type varchar(150) NOT NULL,
    quantity_sold int NOT NULL,
    total_sales numeric(15,2) NOT NULL,
    total_cost numeric(15,2) NOT NULL,
    discount_percent NUMERIC(5,2),
    final_b2b_sales NUMERIC(15,2),
    invoice_payment_days int,
    payment_method varchar(50),
    order_src_id varchar(255) NOT NULL,
    source_system varchar(255) NOT NULL,
    source_entity varchar(255) NOT NULL,
    insert_dt date NOT NULL,
    update_dt date NOT NULL,
    CONSTRAINT pk_ce_sales PRIMARY KEY (sales_surr_id),
    CONSTRAINT fk_ce_sales_ce_product FOREIGN KEY (product_surr_id) REFERENCES BL_3NF.ce_product (product_surr_id),
    CONSTRAINT fk_ce_sales_ce_employee FOREIGN KEY (employee_surr_id) REFERENCES BL_3NF.ce_employee (employee_surr_id),
    CONSTRAINT fk_ce_sales_ce_warehouse FOREIGN KEY (warehouse_surr_id) REFERENCES BL_3NF.ce_warehouse (warehouse_surr_id),
    CONSTRAINT fk_ce_sales_ce_customer FOREIGN KEY (customer_surr_id) REFERENCES BL_3NF.ce_customer_scd (customer_surr_id)
);

COMMIT;