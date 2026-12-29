/*
 * *** TASK 1 ***
 
 Current quarter is calculated by EXTRACT(QUARTER FROM CURRENT_DATE) for example for 11.04 it returns 2
 Current year is calculated by extracting YEAR from current_date EXTRACT(YEAR FROM CURRENT_DATE)
 Only categories with sales appear beacause I used ' INNER JOIN ' clause so in return we only have matching rows so if 
 a specific category doesn't have any sales it will be not selected
 Zero sales categories are excluded with having clause where we have condition sum(p.amount) > 0
 I checked if the query is working corectly by changing the where clause to valid date range from the database
 I have used EXTRACT(YEAR FROM p.payment_date) = 2017
    AND EXTRACT(QUARTER FROM p.payment_date) = 2
 It returned 16 rows, verifying the logic works.
 
 
 */

CREATE OR REPLACE VIEW public.sales_revenue_by_category_qtr as

SELECT
	c.name AS category, 
	sum(p.amount) AS total_revenue 
FROM 
	public.film_category fc
 INNER JOIN  public.category c ON fc.category_id = c.category_id
 INNER JOIN  public.inventory i ON fc.film_id = i.film_id
 INNER JOIN  public.rental r ON r.inventory_id = i.inventory_id
 INNER JOIN  public.payment p ON r.rental_id = p.rental_id
WHERE 
    EXTRACT(YEAR FROM p.payment_date) = EXTRACT(YEAR FROM CURRENT_DATE)
   	AND EXTRACT(QUARTER FROM p.payment_date) = EXTRACT(QUARTER FROM CURRENT_DATE)
GROUP BY 
	c.name
HAVING 
	sum(p.amount) > 0;

SELECT * FROM public.sales_revenue_by_category_qtr;


/*
 *  *** TASK 2 *** 
 * 
  The parameter is required to make the function dynamic and reusable. 
  It allows users to calculate revenue for any specific date/quarter.

  Because the parameter is defined as a DATE data type,
  PostgreSQL will automatically reject structurally invalid dates with a syntax error before the function even executes. 

  INNER JOIN s are used to link categories to their corresponding payments. 
  This automatically filters out any categories that have no rental history. 
  The result is calculated using the aggregate function SUM(p.amount) grouped by the category name. 
  The HAVING clause is used to drop any groups where the total revenue equals $0.00.

  If a user inputs a completely wrong data type, 
  the database will immediately throw a native "invalid input syntax for type date" error.

  If a category exists in the system but has no related payment records for the specified time, 
  the INNER JOIN  simply excludes that category from the final output. The query will not crash.
 */

CREATE OR REPLACE FUNCTION public.get_sales_revenue_by_category_qtr(
    input_date DATE    
) 
RETURNS TABLE (category VARCHAR, total_revenue NUMERIC)                               
LANGUAGE sql
AS $$
    SELECT
        c.name AS category, 
        sum(p.amount) AS total_revenue 
    FROM 
        public.film_category fc
     INNER JOIN  public.category c ON fc.category_id = c.category_id
     INNER JOIN  public.inventory i ON fc.film_id = i.film_id
     INNER JOIN  public.rental r ON r.inventory_id = i.inventory_id
     INNER JOIN  public.payment p ON r.rental_id = p.rental_id
    WHERE 
        EXTRACT(YEAR FROM p.payment_date) = EXTRACT(YEAR FROM input_date)
   	    AND EXTRACT(QUARTER FROM p.payment_date) = EXTRACT(QUARTER FROM input_date)
    GROUP BY 
        c.name
    HAVING 
        sum(p.amount) > 0;
$$;

--valid query
SELECT * FROM public.get_sales_revenue_by_category_qtr('2017-05-15'::date);

--invalid query
--The function processes the input correctly and returns an empty table (0 rows)

SELECT * FROM public.get_sales_revenue_by_category_qtr('2030-01-01'::date);

/*
 *** TASK 3 ***
 
 Most popular is defined by the count of rentals
 
 If two or more films in the same country share the exact same maximum rental count, 
 the  INNER JOIN  matches all of them, meaning all tied films are returned in the final result set
 
 If a country is passed in the array but has no active customers or rental history in the database, 
 the  INNER JOIN  conditions will not be met. That country will simply be excluded from the final output, 
 and the query will execute normally without throwing any errors. But if there is no data on input, if clause will throw an error
 "Input cannot be empty. Please provide at least one country."
*/



CREATE OR REPLACE FUNCTION public.most_popular_films_by_countries(
p_countries TEXT[]
)
RETURNS TABLE (
    "Country" VARCHAR, 
    "Film" VARCHAR, 
    "Rating" VARCHAR, 
    "Language" VARCHAR, 
    "Length" SMALLINT, 
    "Release year" INT
)
LANGUAGE plpgsql
AS $$
BEGIN

IF p_countries IS NULL OR cardinality(p_countries) = 0 THEN
    RAISE EXCEPTION 'Input cannot be empty. Please provide at least one country.';
END IF;
RETURN QUERY
--counting how many times each film was rented
	WITH film_rental_counts AS (
        SELECT 
            cn.country AS country_name,
            f.title AS film_title,
            f.rating AS film_rating,
            l.name AS language_name,
            f.length AS film_length,
            f.release_year AS film_release_year,
            COUNT(r.rental_id) AS total_rentals
        FROM public.country cn
         INNER JOIN  public.city ci ON cn.country_id = ci.country_id
         INNER JOIN  public.address a ON ci.city_id = a.city_id
         INNER JOIN  public.customer c ON a.address_id = c.address_id     
         INNER JOIN  public.rental r ON c.customer_id = r.customer_id
         INNER JOIN  public.inventory i ON r.inventory_id = i.inventory_id
         INNER JOIN  public.film f ON i.film_id = f.film_id
         INNER JOIN  public.language l ON f.language_id = l.language_id   
        WHERE cn.country ILIKE ANY(p_countries)    --added ILIKE to match case-insensetive inputs            
        GROUP BY 
            cn.country, f.title, f.rating, l.name, f.length, f.release_year
    ),
--selecting only max rented films by country 
    country_max_rentals AS (
        SELECT 
            country_name, 
            MAX(total_rentals) AS max_rentals
        FROM film_rental_counts
        GROUP BY country_name
    )
--  joing two cte's
    SELECT 
        frc.country_name::VARCHAR,
        frc.film_title::VARCHAR,
        frc.film_rating::VARCHAR,
        frc.language_name::VARCHAR,
        frc.film_length::SMALLINT,
        frc.film_release_year::INT
    FROM film_rental_counts frc
     INNER JOIN  country_max_rentals cmr 
      ON frc.country_name = cmr.country_name 
     AND frc.total_rentals = cmr.max_rentals;

END;
$$;

--correct input data
SELECT * FROM public.most_popular_films_by_countries(ARRAY['Poland', 'Brazil', 'United States']);

--wrong input data
SELECT * FROM public.most_popular_films_by_countries(ARRAY['Krakow', 'Warsaw']);

-- no input data
SELECT * FROM public.most_popular_films_by_countries(ARRAY[]::TEXT[]);

/*
 *** TASK 4 ***
 
  Pattern matching (LIKE, %): 
  	The '%' wildcard represents any sequence of characters. '%love%' finds the word 'love' anywhere in the title
  	
  Case sensitivity: 
  	We use 'ILIKE' instead of 'LIKE' to make the search case-insensitive
  	
  Performance: 
  	Searches like '%love%' cause slow Full Table Scans. We optimize this with a IF NOT EXISTS check on just two tables, 
  	preventing the heavy 5-table  INNER JOIN  if no movie is found
  	
  Multiple matches: 
  	A FOR loop iterates through all matches, increments a counter, and uses RETURN NEXT to append each row to the final table
  	
  No matches: 
  	The initial IF NOT EXISTS block immediately catches this and throws a RAISE EXCEPTION
*/

CREATE OR REPLACE FUNCTION public.films_in_stock_by_title (
film_title TEXT
)
RETURNS TABLE(
"Row_num" INT,
"Film title" VARCHAR,
"Language" VARCHAR,
"Customer name" VARCHAR,
"Rental date" TIMESTAMP

)
LANGUAGE plpgsql
AS $$

DECLARE
	counter INT := 1; -- variable for auto genereting row_num
	
	record RECORD;

BEGIN
	IF NOT EXISTS (
        SELECT 1 
        FROM public.film f 
         INNER JOIN  public.inventory i ON f.film_id = i.film_id 
        WHERE f.title ILIKE film_title
    ) THEN
        RAISE EXCEPTION 'Movie matching "%" was not found in stock.', film_title;
    END IF;


	FOR record IN (
        SELECT 
            f.title AS f_title,
            l.name AS l_name,
            (c.first_name || ' ' || c.last_name) AS c_name,
            r.rental_date AS r_date
	FROM public.customer c
		 INNER JOIN  public.rental r on c.customer_id = r.customer_id
		 INNER JOIN  public.inventory i on r.inventory_id = i.inventory_id
		 INNER JOIN  public.film f on i.film_id = f.film_id
		 INNER JOIN  public.language l on f.language_id = l.language_id
	WHERE f.title ILIKE film_title
) LOOP 
		"Row_num"       := counter;
        "Film title"    := record.f_title::VARCHAR;
        "Language"      := record.l_name::VARCHAR;
        "Customer name" := record.c_name::VARCHAR;
        "Rental date"   := record.r_date::TIMESTAMP;
        
        RETURN NEXT; 
        
		counter := counter + 1; --auto increamenting row_num column after each iteration
    END LOOP;
END;
$$;

--valid input
SELECT * FROM public.films_in_stock_by_title('%love%'); 

--invalid input
SELECT * FROM public.films_in_stock_by_title('%xyz%');

/*
 *** TASK 5 ***
 *
  Unique ID Generation: 
  	We use COALESCE(MAX(film_id), 0) + 1. 
  If the table is empty, it safely defaults to 0 + 1, generating '1' as the first ID.
 
   Preventing Duplicates: 
   	An IF EXISTS check scans the table. 
   If a title match is found, it immediately stops execution and throws a RAISE EXCEPTION.
   
  Language Validation: 
  	SELECT INTO fetches the language ID. If the result is NULL (language not found), 
  it triggers an INSERT statement to add it.
  
 Data Consistency: 
 	PL/pgSQL functions run as a single atomic transaction. 
 If the final movie insertion fails, an automatic ROLLBACK occurs, 
 completely undoing any previous steps to prevent orphaned data.
*/

CREATE OR REPLACE FUNCTION public.new_movie (
	p_movie_title TEXT,
	p_release_year INT DEFAULT EXTRACT(YEAR FROM CURRENT_DATE)::INT,
	p_language_name TEXT DEFAULT 'Klingon')
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
	v_new_film_id INT;
    v_language_id INT;

BEGIN

IF EXISTS (SELECT 1 FROM public.film f WHERE f.title = p_movie_title) THEN
RAISE EXCEPTION 'There is already a movie with the same title "%"', p_movie_title;
END IF;

	SELECT language_id INTO v_language_id
    FROM public.language
    WHERE name = p_language_name;

IF v_language_id IS NULL THEN 
	INSERT INTO public.language (language_id, name, last_update) VALUES (
		(SELECT COALESCE(MAX(language_id), 0) + 1 FROM public.language),
		p_language_name,
		current_timestamp
		
)
	RETURNING language_id INTO v_language_id;
    END IF;

 SELECT COALESCE(MAX(film_id), 0) + 1 INTO v_new_film_id FROM public.film; 


	INSERT INTO public.film (
        film_id, 
        title, 
        rental_rate, 
        rental_duration, 
        replacement_cost, 
        release_year, 
        language_id
    ) VALUES (
		v_new_film_id,
		p_movie_title,
		4.99,
		3,
		19.99,
		p_release_year,
		v_language_id
);
END;
$$;


--valid insertion
SELECT public.new_movie('Hobbit');

--duplication
SELECT public.new_movie('Hobbit');

--Additional parameters release_year and language
SELECT public.new_movie('The Grandfather', 2028, 'English');