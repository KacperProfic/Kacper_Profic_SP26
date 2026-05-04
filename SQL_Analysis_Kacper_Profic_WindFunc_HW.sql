
--Task 1

-- grouping the raw data first to get the total sales for each customer per channel.
WITH customer_sales AS (
    SELECT 
        ch.channel_desc, 
        cu.cust_last_name, 
        cu.cust_first_name, 
        s.cust_id, 
        SUM(s.amount_sold) AS total_sales
    FROM sh.sales s
    INNER JOIN sh.channels ch ON s.channel_id = ch.channel_id
    INNER JOIN sh.customers cu ON s.cust_id = cu.cust_id
    GROUP BY 
        ch.channel_desc, 
        cu.cust_last_name, 
        cu.cust_first_name,
        s.cust_id
),

-- RANK() assigns a standing to each customer within their channel
-- SUM() OVER() calculates the grand total for the channel 
ranked_sales AS (
    SELECT 
        channel_desc,
        cust_last_name,
        cust_first_name,
        total_sales,
        RANK() OVER (PARTITION BY channel_desc ORDER BY total_sales DESC) AS sales_rank,
        SUM(total_sales) OVER (PARTITION BY channel_desc) AS channel_total
    FROM customer_sales
)

SELECT 
    channel_desc,
    cust_last_name,
    cust_first_name,
    CAST(ROUND(total_sales, 2) AS DECIMAL(10,2)) AS amount_sold,
    CONCAT(CAST(ROUND((total_sales * 100.0) / channel_total, 4) AS DECIMAL(10,4)), '%') AS sales_percentage

FROM ranked_sales
WHERE sales_rank <= 5
ORDER BY 
    channel_desc, 
    total_sales DESC;

--Task 2

CREATE EXTENSION IF NOT EXISTS tablefunc;

SELECT 
    prod_name,
    CAST(ROUND(q1, 2) AS DECIMAL(10,2)) AS q1,
    CAST(ROUND(q2, 2) AS DECIMAL(10,2)) AS q2,
    CAST(ROUND(q3, 2) AS DECIMAL(10,2)) AS q3,
    CAST(ROUND(q4, 2) AS DECIMAL(10,2)) AS q4,
    
    -- COALESCE treats NULLs as 0 
    -- without it, adding a NULL quarter would make the entire year_sum NULl
    CAST(ROUND(COALESCE(q1, 0) + COALESCE(q2, 0) + COALESCE(q3, 0) + COALESCE(q4, 0), 2) AS DECIMAL(10,2)) AS year_sum

FROM crosstab(
    -- It must return exactly 3 columns: product, quarter and amount
    $$ 
    SELECT 
        p.prod_name,
        t.calendar_quarter_number,
        SUM(s.amount_sold) AS amount
    FROM sh.sales s
   INNER JOIN sh.products p ON s.prod_id = p.prod_id
   INNER JOIN sh.times t ON s.time_id = t.time_id
   INNER JOIN sh.customers c ON s.cust_id = c.cust_id
   INNER JOIN sh.countries co ON c.country_id = co.country_id
    WHERE 
		UPPER(p.prod_category) = 'PHOTO'
		AND UPPER(co.country_region) = 'ASIA' 
       AND t.calendar_year = 2000
    GROUP BY p.prod_name, t.calendar_quarter_number
    ORDER BY 1, 2
    $$,
    
    -- This prevents data from shifting into the wrong column if a product has zero sales in a specific quarter
    $$ VALUES (1), (2), (3), (4) $$

) AS ct(
    prod_name VARCHAR, 
    q1 NUMERIC, 
    q2 NUMERIC, 
    q3 NUMERIC, 
    q4 NUMERIC
)

ORDER BY year_sum DESC;

-- Task 3

-- filtering by the specific years and group the data to calculate 
-- total sales for each customer within each channel.
WITH customer_sales AS (
    SELECT 
        ch.channel_desc, 
        c.cust_id, 
        c.cust_last_name, 
        c.cust_first_name, 
        SUM(s.amount_sold) AS total_sales
    FROM sh.sales s
   INNER JOIN sh.channels ch ON s.channel_id = ch.channel_id
   INNER JOIN sh.customers c ON s.cust_id = c.cust_id
   INNER JOIN sh.times t ON s.time_id = t.time_id
    WHERE 
        t.calendar_year IN (1998, 1999, 2001)
    GROUP BY 
        ch.channel_desc, 
        c.cust_id, 
        c.cust_last_name, 
        c.cust_first_name
),

-- RANK() to calculate the standing of each customer inside their channel 
ranked_customers AS (
    SELECT 
        channel_desc,
        cust_id,
        cust_last_name,
        cust_first_name,
        total_sales,
        RANK() OVER (PARTITION BY channel_desc ORDER BY total_sales DESC) AS sales_rank
    FROM customer_sales
)

-- formating the output
SELECT 
    channel_desc,
    cust_id,
    cust_last_name,
    cust_first_name,
    CAST(ROUND(total_sales, 2) AS DECIMAL(10,2)) AS amount_sold

FROM ranked_customers
WHERE sales_rank <= 300
 ORDER BY 
    channel_desc, total_sales DESC;

-- Task 4


SELECT 
    t.calendar_month_desc,
    p.prod_category,
SUM(CASE WHEN UPPER(co.country_region) = 'AMERICAS' THEN s.amount_sold ELSE 0 END) AS "Americas SALES",
SUM(CASE WHEN UPPER(co.country_region) = 'EUROPE' THEN s.amount_sold ELSE 0 END) AS "Europe SALES"

FROM sh.sales s
INNER JOIN sh.products p ON s.prod_id = p.prod_id
INNER JOIN sh.times t ON s.time_id = t.time_id
INNER JOIN sh.customers c ON s.cust_id = c.cust_id
INNER JOIN sh.countries co ON c.country_id = co.country_id

WHERE 
    t.calendar_month_desc IN ('2000-01', '2000-02', '2000-03')
 AND UPPER(co.country_region) IN ('AMERICAS', 'EUROPE')

GROUP BY 
    t.calendar_month_desc,
    p.prod_category
ORDER BY 
    t.calendar_month_desc, p.prod_category;