BEGIN;

INSERT INTO sa_b2b.src_b2b_wholesale (
    category_id, category_name, product_id, product_name, description, 
    description_detail_3, description_detail_4, standard_cost, list_price, 
    country_id, region_id, location_id, warehouse_id, warehouse_name, 
    address, postal_code, city, state, country_name, order_date, 
    customer_id, employee_id, quantity_sold, total_sales, total_cost, 
    employee_name, employee_role, department, company_name, contact_email, 
    contact_phone, industry_sector, warehouse_type, capacity_pallets, 
    warehouse_manager, order_id, order_type, discount_percent, 
    final_b2b_sales, invoice_payment_days
)
SELECT 
    category_id, category_name, product_id, product_name, description, 
    description_detail_3, description_detail_4, standard_cost, list_price, 
    country_id, region_id, location_id, warehouse_id, warehouse_name, 
    address, postal_code, city, state, country_name, order_date, 
    customer_id, employee_id, quantity_sold, total_sales, total_cost, 
    employee_name, employee_role, department, company_name, contact_email, 
    contact_phone, industry_sector, warehouse_type, capacity_pallets, 
    warehouse_manager, order_id, order_type, discount_percent, 
    final_b2b_sales, invoice_payment_days
FROM (
    SELECT *,
           ROW_NUMBER() OVER(
               PARTITION BY order_id, product_id 
               ORDER BY order_date DESC
           ) as rn
    FROM sa_b2b.ext_b2b_wholesale
) subquery
WHERE rn = 1;

--select * from SA_B2B.SRC_B2B_WHOLESALE SBBW;

INSERT INTO sa_b2c.SRC_B2C_RETAIL  (
    category_id, category_name, product_id, product_name, description, 
    description_detail_1, description_detail_2, standard_cost, list_price, 
    country_id, region_id, location_id, warehouse_id, warehouse_name, 
    address, postal_code, city, state, country_name, order_date, 
    customer_id, employee_id, quantity_sold, total_sales, total_cost, 
    employee_name, employee_role, department, customer_name, customer_email, 
    customer_phone, customer_segment, warehouse_type, capacity_pallets, 
    warehouse_manager, order_id, order_type, payment_method
)
SELECT 
    category_id, category_name, product_id, product_name, description, 
    description_detail_1, description_detail_2, standard_cost, list_price, 
    country_id, region_id, location_id, warehouse_id, warehouse_name, 
    address, postal_code, city, state, country_name, order_date, 
    customer_id, employee_id, quantity_sold, total_sales, total_cost, 
    employee_name, employee_role, department, customer_name, customer_email, 
    customer_phone, customer_segment, warehouse_type, capacity_pallets, 
    warehouse_manager, order_id, order_type, payment_method
FROM (
    SELECT *,
           ROW_NUMBER() OVER(
               PARTITION BY order_id, product_id 
               ORDER BY order_date DESC
           ) as rn
    FROM sa_b2c.ext_b2c_retail
) subquery
WHERE rn = 1;


--select * from SA_B2C.SRC_B2C_RETAIL SBCR;

/*
 * 	Please reiterate the purpose of staging area and explain why it is not possible to load data directly into the 3NF layer?
 * 
 * Staging area is like a buffor for data, it collects data from various data sources and stores them. We do not load data directly into 3NF because that would require on-the-fly transformations, 
 * which would slow down the data retrieval process. Additionally, the SA layer simplifies error handling because the data comes directly from the source into our system in its original form,
 * and we do not have to request data from the original source 
 * 
 */
COMMIT;

