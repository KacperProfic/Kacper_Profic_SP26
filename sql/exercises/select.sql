/*
 The marketing team needs a list of animation movies between 2017 and 2019 to promote 
 family-friendly content in an upcoming season in stores.
 Show all animation movies released during this period with rate more than 1, 
 sorted alphabetically

Bussines Logic:

'family-friendly' was interpreted by me as being in group 'G' - all ages and 'PG' - Parental Guidance Suggested,
as mentioned in teams chat:
'G' -> 'All Ages' 
'PG-13'-> 'Inappropriate for Children Under 13' 
'R'->'Children Under 17 Require Accompanying Adult' 
'NC-17'->'Inappropriate for Children Under 17' 
'PG'-> 'Parental Guidance Suggested'.

The tables belong to the 'public' schema of the dvdrental database.

SOLUTION 1: INNER JOIN
*/
-- INNER JOIN is used here to strictly return only those films that have a matching 

SELECT 
    f.title, 
    f.release_year, 
    f.rental_rate, 
    f.rating 
FROM public.film f 
INNER JOIN public.film_category fc ON f.film_id = fc.film_id 
INNER JOIN public.category c ON c.category_id = fc.category_id 
WHERE UPPER(c.name) = 'ANIMATION' 
	AND f.release_year BETWEEN 2017 AND 2019 
	AND f.rental_rate > 1 
	AND f.rating IN ('G', 'PG') 
ORDER BY f.title;


/*
SOLUTION 2: SUBQUERY
*/
SELECT 
    title,
    release_year,
    rental_rate,
    rating
FROM public.film 
WHERE release_year BETWEEN 2017 AND 2019
	AND rental_rate > 1
	AND rating IN ('G', 'PG')
	AND film_id IN (
       
		SELECT film_id 
        FROM public.film_category 
        WHERE category_id = (
        
			SELECT category_id 
            FROM public.category 
            WHERE UPPER(name) = 'ANIMATION'
        ) 
	)
ORDER BY title;


/* 
SOLUTION 3: CTE
*/
-- INNER JOIN is used within the CTE to ensure we only collect valid animation films.

WITH AnimatedFilms AS (
	SELECT fc.film_id
	FROM public.film_category fc
	INNER JOIN public.category c ON fc.category_id = c.category_id
	WHERE UPPER(c.name) = 'ANIMATION'
)
SELECT 
    f.title, 
    f.release_year, 
    f.rental_rate, 
    f.rating 
FROM public.film f
INNER JOIN AnimatedFilms af ON f.film_id = af.film_id
WHERE f.rating IN ('G', 'PG')
	AND f.rental_rate > 1
	AND f.release_year BETWEEN 2017 AND 2019
ORDER BY f.title;

/* ============================================================================

1. JOIN Solution
- Standard relational database approach. Highly optimized by the 
  PostgreSQL query planner.
- Maybe hard to maintain when we try to join more than 5 tables.

2. Subquery Solution
- Logically isolates the search for IDs. Does not require table 
  aliases in the SELECT clause because the main query only targets one table.
- Not as easy to read as other options.

3. CTE Solution
- Excellent query readability. The AnimatedFilms 
  logic can be reused in more complex queries.
- It is too much for such an easy query. 

PRODUCTION CHOICE:

I would use the INNER JOIN solution in production. 
The query isn't complex and it is much easier to understood the query logic.

============================================================================ */

/*
The finance department requires a report on store performance to assess profitability and plan 
resource allocation for stores after March 2017. Calculate the revenue earned by each rental store 
after March 2017 (since April) (include columns: address and address2 – as one column, revenue)

Bussines logic:
After March so we start searching since 01.04.2017
Revenue is calculated as a sum of amount column in payment table
I could use to methods to concat two addresses (Concat() and concat_ws()), 
I chose concat_ws() becasue it ingores NULL values and don't leave empty space if NUll occurs
*/
/* 
SOLUTION 1: INNER JOIN

- fast and Postgres handles it well.
- Mixing text and integeres into one join can produce problems while debbuging.
*/  

SELECT sum(amount) AS revenue, concat_ws(', ', a.address, a.address2) AS address 
FROM public.payment p
INNER JOIN public.rental r ON p.rental_id = r.rental_id
INNER JOIN public.inventory i ON r.inventory_id = i.inventory_id
INNER JOIN public.store s ON i.store_id = s.store_id
INNER JOIN public.address a ON s.address_id = a.address_id
WHERE p.payment_date >= '2017-04-01 00:00:00'
GROUP BY a.address, 
    a.address2
    
/* 
SOLUTION 2: CTE
CTE calculate total revenue for each store_id

Cleanest logic
Just takes a few more lines of code to write.
*/  
    
 WITH store_revenue AS (
 	SELECT i.store_id,
 		sum(p.amount) AS total_revenue
 	FROM public.payment p 
 	INNER JOIN public.rental r ON p.rental_id = r.rental_id
 	INNER JOIN public.inventory i ON r.inventory_id = i.inventory_id
 	WHERE p.payment_date >= '2017-04-01 00:00:00'
 	GROUP BY i.store_id
 )
 
 SELECT 
    sr.total_revenue AS revenue,
    CONCAT_WS(', ', a.address, a.address2) AS address 
FROM public.store s
INNER JOIN public.address a ON s.address_id = a.address_id
INNER JOIN store_revenue sr ON s.store_id = sr.store_id

/*
SOLUTION 3: SUBQUERY

-- The subquery calculates the revenue per store

Easy to read
Terrible performance at scale. It recalculates row-by-row (N+1 problem).
*/

SELECT 
    (
        SELECT SUM(p.amount)
        FROM public.payment p
        INNER JOIN public.rental r ON p.rental_id = r.rental_id
        INNER JOIN public.inventory i ON r.inventory_id = i.inventory_id
        WHERE i.store_id = s.store_id 
          AND p.payment_date >= '2017-04-01 00:00:00'
    ) AS revenue,
    CONCAT_WS(', ', a.address, a.address2) AS address
FROM public.store s
INNER JOIN public.address a ON s.address_id = a.address_id


/*
For this task, I would definitely use the CTE approach in a production. 
By using a CTE, we do all the heavy lifting first 
by summing up the revenue and grouping strictly by store_id.
From database point of view grouping integers is much faster and more efficient than grouping text.
*/



/*
The marketing department in our stores aims to identify the most successful actors since 2015 
to boost customer interest in their films. 
Show top-5 actors by number of movies (released after 2015) they 
took part in (columns: first_name, last_name, number_of_movies, sorted by 
number_of_movies in descending order)

Bussines Logic:
	number_of_movies is calculated by counting film_id per actor in film_actor table
*/
/* 
SOLUTION 1: INNER JOIN
	Any actor with zero movies after 2015 will be naturally excluded
	
	Easy to read but group by on text columns is heavy
*/ 
SELECT a.first_name, a.last_name,  count(fa.film_id) AS number_of_movies
FROM public.film_actor fa
INNER JOIN public.actor a ON fa.actor_id = a.actor_id
INNER JOIN public.film f ON fa.film_id = f.film_id
WHERE f.RELEASE_YEAR >= 2015
GROUP BY 
	a.actor_id, 
    a.first_name, 
    a.last_name
ORDER BY number_of_movies DESC
LIMIT 5;

/* 
SOLUTION 2: CTE

CTE holds count of films for all actors, then inside INNER JOIN we get the names
of actors joinng actor table

Again we do joins on integer values, so it's much faster than adds names at the end

*/ 
WITH actor_movies_count AS (
SELECT fa.actor_id,
		count(fa.film_id) AS number_of_movies
FROM public.film_actor fa 
INNER JOIN public.film f ON fa.film_id = f.film_id
WHERE f.release_year >= 2015
GROUP BY fa.actor_id
)

SELECT a.first_name, a.last_name, amc.number_of_movies 
FROM public.actor a
INNER JOIN actor_movies_count amc ON a.actor_id = amc.actor_id
ORDER BY 
    amc.number_of_movies DESC
LIMIT 5;

/* 
SOLUTION 3: SUBQUERY

the subquery calculates the movie count for each actor on the fly

It calculates every single actor separetly, (N + 1 Issue)
*/ 

SELECT 
    first_name, 
    last_name,
    (
        SELECT COUNT(fa.film_id)
        FROM public.film_actor fa
        INNER JOIN public.film f ON fa.film_id = f.film_id
        WHERE fa.actor_id = a.actor_id 
          AND f.release_year >= 2015
    ) AS number_of_movies
FROM public.actor a
WHERE (
    SELECT COUNT(fa.film_id)
    FROM public.film_actor fa
    INNER JOIN public.film f ON fa.film_id = f.film_id
    WHERE fa.actor_id = a.actor_id 
      AND f.release_year >= 2015
) > 0
ORDER BY 
    number_of_movies DESC
LIMIT 5

/* 
I would choose CTE approach it's the fastest way and the perfomrmance of database will be great even on huge tables.
*/ 

/* 
 * The marketing team needs to track the production trends of Drama, Travel, 
 * and Documentary films to inform genre-specific marketing strategies. 
 * Show number of Drama, Travel, Documentary per year (include columns: 
 * release_year, number_of_drama_movies, number_of_travel_movies, number_of_documentary_movies), 
 * sorted by release year in descending order. Dealing with NULL values is encouraged)
 
  Bussines Logic:
  We need to deal with NULL thats why i've implemented CASE clause and COLESCE clause to whenever NULL occurs its transformed into 0.
  
*/ 


/* 
SOLUTION 1: INNER JOIN
I use CASE to check if the condition is true then it gives 1 otherwise 0, than it's sumed up

This approach is super efficient, we only scans the database once

*/ 
SELECT 
    f.release_year,
    SUM(CASE WHEN UPPER(c.name) = 'DRAMA' THEN 1 ELSE 0 END) AS number_of_drama_movies,
    SUM(CASE WHEN UPPER(c.name) = 'TRAVEL' THEN 1 ELSE 0 END) AS number_of_travel_movies,
    SUM(CASE WHEN UPPER(c.name) = 'DOCUMENTARY' THEN 1 ELSE 0 END) AS number_of_documentary_movies
FROM public.film f
INNER JOIN public.film_category fc ON f.film_id = fc.film_id
INNER JOIN public.category c ON c.category_id = fc.category_id
WHERE UPPER(c.name) IN ('DRAMA', 'TRAVEL', 'DOCUMENTARY')
GROUP BY 
    f.release_year
ORDER BY 
    f.release_year DESC;

/* 
SOLUTION 2: CTE
Each category has it's own CTE table
after that I used LEFT JOIN to combine that CTE's but without dropping years that misses the category 

The code is very modular but we have to write so much code for a simple pivot task so it's not optimal
*/ 
WITH UniqueYears AS (
    SELECT DISTINCT release_year 
    FROM public.film
),
DramaCounts AS (
    SELECT f.release_year, COUNT(f.film_id) AS cnt
    FROM public.film f
    INNER JOIN public.film_category fc ON f.film_id = fc.film_id
    INNER JOIN public.category c ON c.category_id = fc.category_id
    WHERE UPPER(c.name) = 'DRAMA'
    GROUP BY f.release_year
),
TravelCounts AS (
    SELECT f.release_year, COUNT(f.film_id) AS cnt
    FROM public.film f
    INNER JOIN public.film_category fc ON f.film_id = fc.film_id
    INNER JOIN public.category c ON c.category_id = fc.category_id
    WHERE UPPER(c.name) = 'TRAVEL'
    GROUP BY f.release_year
),
DocCounts AS (
    SELECT f.release_year, COUNT(f.film_id) AS cnt
    FROM public.film f
    INNER JOIN public.film_category fc ON f.film_id = fc.film_id
    INNER JOIN public.category c ON c.category_id = fc.category_id
    WHERE UPPER(c.name) = 'DOCUMENTARY'
    GROUP BY f.release_year
)
SELECT 
    uy.release_year,
    COALESCE(d.cnt, 0) AS number_of_drama_movies,
    COALESCE(t.cnt, 0) AS number_of_travel_movies,
    COALESCE(doc.cnt, 0) AS number_of_documentary_movies
FROM UniqueYears uy
LEFT JOIN DramaCounts d ON uy.release_year = d.release_year
LEFT JOIN TravelCounts t ON uy.release_year = t.release_year
LEFT JOIN DocCounts doc ON uy.release_year = doc.release_year
ORDER BY 
    uy.release_year DESC;


/* 
SOLUTION 3: Subquery

1st subquery gives us unique years then, next 3 subqueries count movies per category on that specific year

The logic is easy to read line by line but on the other hand we run three SELECT loops that go row by row for each condition. It'll effect very poorly on the performance
*/ 

SELECT DISTINCT 
    f_main.release_year,
    (
        SELECT COUNT(f.film_id)
        FROM public.film f
        INNER JOIN public.film_category fc ON f.film_id = fc.film_id
        INNER JOIN public.category c ON fc.category_id = c.category_id
        WHERE UPPER(c.name) = 'DRAMA' 
          AND f.release_year = f_main.release_year
    ) AS number_of_drama_movies,
    (
        SELECT COUNT(f.film_id)
        FROM public.film f
        INNER JOIN public.film_category fc ON f.film_id = fc.film_id
        INNER JOIN public.category c ON fc.category_id = c.category_id
        WHERE UPPER(c.name) = 'TRAVEL' 
          AND f.release_year = f_main.release_year
    ) AS number_of_travel_movies,
    (
        SELECT COUNT(f.film_id)
        FROM public.film f
        INNER JOIN public.film_category fc ON f.film_id = fc.film_id
        INNER JOIN public.category c ON fc.category_id = c.category_id
        WHERE UPPER(c.name) = 'DOCUMENTARY' 
          AND f.release_year = f_main.release_year
    ) AS number_of_documentary_movies
FROM public.film f_main
ORDER BY 
    f_main.release_year DESC;

/* 
 I would choose the JOIN approach to production, because we only go through the data once, other options could lead to perfomance issues.
*/ 

/* 
********** PART 2 **********
*/ 

/* 
 * The HR department aims to reward top-performing employees in 2017 with bonuses to recognize their 
 * contribution to stores revenue. Show which three employees generated the most revenue in 2017? 
 * 
 * BUSSINES LOGIC:
 * Assumptions: 
staff could work in several stores in a year, please indicate which store the staff worked in (the last one);
if staff processed the payment then he works in the same store; 
take into account only payment_date

We look on staff_id in rental table because that's the staff memer who convinced the customer to buy. But also a 'consultant' cna be a 'cashier'
so we have to track in which store the staff member did his last action. As we look only for revenue in 2017 so we look at dates between payment_date >= '2017-01-01' and < '2018-01-01'


*/ 

/*
 * JOIN APPROACH
 *  
 */
 SELECT 
    s.first_name, 
    s.last_name, 
    SUM(p_rev.amount) AS revenue,
    i.store_id AS last_store_id
FROM public.staff s
-- Here is the revenue logic where we track the staff member from rental table
INNER JOIN public.rental r_rev ON s.staff_id = r_rev.staff_id
INNER JOIN public.payment p_rev ON r_rev.rental_id = p_rev.rental_id 
    AND p_rev.payment_date >= '2017-01-01' 
    AND p_rev.payment_date < '2018-01-01'
-- Now we have to track the last action taken by the specifc staff member, we take last action and check if there is something newer
-- until the newer returns NULL, so that means there is nothing newer and this is the last place where the staff member 'was seen'
INNER JOIN public.payment p_last ON s.staff_id = p_last.staff_id
    AND p_last.payment_date >= '2017-01-01' 
    AND p_last.payment_date < '2018-01-01'
LEFT JOIN public.payment p_newer ON p_last.staff_id = p_newer.staff_id 
    AND p_newer.payment_date >= '2017-01-01' 
    AND p_newer.payment_date < '2018-01-01'
    AND (
        p_newer.payment_date > p_last.payment_date 
        OR (p_newer.payment_date = p_last.payment_date AND p_newer.payment_id > p_last.payment_id)
    )
INNER JOIN public.rental r_last ON p_last.rental_id = r_last.rental_id
INNER JOIN public.inventory i ON r_last.inventory_id = i.inventory_id
WHERE p_newer.payment_id IS NULL 
GROUP BY 
    s.staff_id, 
    s.first_name, 
    s.last_name, 
    i.store_id
ORDER BY 
    revenue DESC
LIMIT 3;

/*
 * SUBQUERY
 */

SELECT 
    s.first_name, 
    s.last_name, 
    (
-- Summing amount for specific staff member 
    	SELECT SUM(p.amount) 
        FROM public.payment p 
        INNER JOIN public.rental r ON p.rental_id = r.rental_id
        WHERE r.staff_id = s.staff_id 
          AND p.payment_date >= '2017-01-01' 
          AND p.payment_date < '2018-01-01'
    ) AS revenue,
    (
        -- Tracking where staff member did his last aciton 
        SELECT i.store_id
        FROM public.payment p_last
        INNER JOIN public.rental r_last ON p_last.rental_id = r_last.rental_id
        INNER JOIN public.inventory i ON r_last.inventory_id = i.inventory_id
        WHERE p_last.payment_id = (
            SELECT MAX(p2.payment_id)
            FROM public.payment p2
            WHERE p2.staff_id = s.staff_id
              AND p2.payment_date = (
                  SELECT MAX(p3.payment_date)
                  FROM public.payment p3
                  WHERE p3.staff_id = s.staff_id
                    AND p3.payment_date >= '2017-01-01'
                    AND p3.payment_date < '2018-01-01'
              )
        )
    ) AS last_store_id
FROM public.staff s
WHERE (
    SELECT SUM(p.amount) 
    FROM public.payment p 
    INNER JOIN public.rental r ON p.rental_id = r.rental_id
    WHERE r.staff_id = s.staff_id 
      AND p.payment_date >= '2017-01-01' 
      AND p.payment_date < '2018-01-01'
) IS NOT NULL
ORDER BY 
    revenue DESC
LIMIT 3

/*
 * CTE
 */

WITH ConsultantRevenue AS (
-- Summing amount for specific staff member 
    SELECT r.staff_id, SUM(p.amount) AS revenue
    FROM public.payment p
    INNER JOIN public.rental r ON p.rental_id = r.rental_id
    WHERE p.payment_date >= '2017-01-01' AND p.payment_date < '2018-01-01'
    GROUP BY r.staff_id
),
-- here we look for the last action taken by staff member
AbsoluteLastPayment AS (
	SELECT p.staff_id, MAX(p.payment_id) AS last_payment_id
    FROM public.payment p
    WHERE p.payment_date = (
-- here we look for the newest action
    	SELECT MAX(payment_date) 
        FROM public.payment p2 
        WHERE p2.staff_id = p.staff_id 
          AND p2.payment_date >= '2017-01-01' 
          AND p2.payment_date < '2018-01-01'
    )
    GROUP BY p.staff_id
)
SELECT 
    s.first_name, 
    s.last_name, 
    rev.revenue,
    i.store_id AS last_store_id
FROM public.staff s
INNER JOIN ConsultantRevenue rev ON s.staff_id = rev.staff_id
INNER JOIN AbsoluteLastPayment lp ON s.staff_id = lp.staff_id
INNER JOIN public.payment p_last ON lp.last_payment_id = p_last.payment_id
INNER JOIN public.rental r_last ON p_last.rental_id = r_last.rental_id
INNER JOIN public.inventory i ON r_last.inventory_id = i.inventory_id
ORDER BY rev.revenue DESC
LIMIT 3

/* 

1. JOIN
Written as it is, it's hard to read. 

2. Subquery
It's less code than the JOIN approach, but it has very poor perfomance as we loop through every single staff member

3. CTE
We need to write a liitle bit more code but it's much pleasant to read. We have step by step solution and it's easier to maintain

I would use the CTE approach for production as it's much easier to read and maintain also debbuging is much easier
*/


/*
 * The management team wants to identify the most popular movies and their target audience age groups to 
 * optimize marketing efforts. Show which 5 movies were rented more than others (number of rentals), 
 * and what's the expected age of the audience for these movies? 
 * To determine expected age please use 'Motion Picture Association film rating system'
 * 
 * Bussines logic:
 *  MPAA Rating Translation:
	'G' -> 'All Ages' 
	'PG-13'-> 'Inappropriate for Children Under 13' 
	'R'->'Children Under 17 Require Accompanying Adult' 
	'NC-17'->'Inappropriate for Children Under 17' 
	'PG'-> 'Parental Guidance
	
*/

/*
 * JOIN Approach
 */
 
SELECT 
    f.title, 
    COUNT(r.rental_id) AS number_of_rentals,
    CASE f.rating
        WHEN 'G' THEN 'All Ages'
        WHEN 'PG' THEN 'Parental Guidance'
        WHEN 'PG-13' THEN 'Inappropriate for Children Under 13'
        WHEN 'R' THEN 'Children Under 17 Require Accompanying Adult'
        WHEN 'NC-17' THEN 'Inappropriate for Children Under 17'
        ELSE 'No data'
    END AS expected_age
FROM public.film f
INNER JOIN public.inventory i ON f.film_id = i.film_id
INNER JOIN public.rental r ON i.inventory_id = r.inventory_id
GROUP BY 
    f.film_id, 
    f.title, 
    f.rating
ORDER BY 
    number_of_rentals DESC
LIMIT 5;

/*
 * Subquery Approach
 */

SELECT 
    f.title,
    (
        SELECT COUNT(r.rental_id)
        FROM public.rental r
        INNER JOIN public.inventory i ON r.inventory_id = i.inventory_id
        WHERE i.film_id = f.film_id
    ) AS number_of_rentals,
    CASE f.rating
       WHEN 'G' THEN 'All Ages'
        WHEN 'PG' THEN 'Parental Guidance'
        WHEN 'PG-13' THEN 'Inappropriate for Children Under 13'
        WHEN 'R' THEN 'Children Under 17 Require Accompanying Adult'
        WHEN 'NC-17' THEN 'Inappropriate for Children Under 17'
        ELSE 'No data'
    END AS expected_age
FROM public.film f
ORDER BY 
    number_of_rentals DESC
LIMIT 5;

/*
 * CTE Approach
 */

WITH MovieRentals AS (
    SELECT 
        i.film_id, 
        COUNT(r.rental_id) AS number_of_rentals
    FROM public.rental r
    INNER JOIN public.inventory i ON r.inventory_id = i.inventory_id
    GROUP BY i.film_id
)
SELECT 
    f.title, 
    mr.number_of_rentals,
    CASE f.rating
        WHEN 'G' THEN 'All Ages'
        WHEN 'PG' THEN 'Parental Guidance'
        WHEN 'PG-13' THEN 'Inappropriate for Children Under 13'
        WHEN 'R' THEN 'Children Under 17 Require Accompanying Adult'
        WHEN 'NC-17' THEN 'Inappropriate for Children Under 17'
        ELSE 'No data'
    END AS expected_age
FROM public.film f
INNER JOIN MovieRentals mr ON f.film_id = mr.film_id
ORDER BY 
    mr.number_of_rentals DESC
LIMIT 5;
/*
 * 
 * JOIN
 * Standard way to do such queries, but we are grouping movie titles and ratings so it's heavy for the database
 
   Subquery
   Again we face N + 1 issue. We a loop for every single movie

   CTE
   It's well optimized. We separate integer joins inside CTE table and at the end we just run CASE statement.

   I would go with CTE approach for production. Because it's the most efficient way and we just need to write few more lines of code.

 */

/*
 * ********* PART 3 ********
 * 
The stores’ marketing team wants to analyze actors' inactivity periods to select those with notable
career breaks for targeted promotional campaigns, highlighting their comebacks 
or consistent appearances to engage customers with nostalgic or reliable film stars

Bussines Logic:
We have to calculate the year dynamicall
Latest release for actor is calculated usinx max() function
Than the gap is calulated (Current Year) - (Latest Release Year)
*/

-- V1

-- JOIN Approach

SELECT 
    a.first_name, 
    a.last_name,
    EXTRACT(YEAR FROM CURRENT_DATE) - MAX(f.release_year) AS years_since_last_movie
FROM public.actor a
INNER JOIN public.film_actor fa ON a.actor_id = fa.actor_id
INNER JOIN public.film f ON fa.film_id = f.film_id
GROUP BY 
    a.actor_id, 
    a.first_name, 
    a.last_name
ORDER BY 
    years_since_last_movie DESC;

-- Subquery 

SELECT 
    a.first_name, 
    a.last_name,
    EXTRACT(YEAR FROM CURRENT_DATE) - (
        SELECT MAX(f.release_year)
        FROM public.film_actor fa
        INNER JOIN public.film f ON fa.film_id = f.film_id
        WHERE fa.actor_id = a.actor_id
    ) AS years_since_last_movie
FROM public.actor a
ORDER BY 
    years_since_last_movie DESC;

-- CTE
WITH LastMovie AS (
    SELECT 
        fa.actor_id, 
        MAX(f.release_year) AS latest_year
    FROM public.film_actor fa
    INNER JOIN public.film f ON fa.film_id = f.film_id
    GROUP BY fa.actor_id
)
SELECT 
    a.first_name, 
    a.last_name,
    EXTRACT(YEAR FROM CURRENT_DATE) - lm.latest_year AS years_since_last_movie
FROM public.actor a
INNER JOIN LastMovie lm ON a.actor_id = lm.actor_id
ORDER BY 
    years_since_last_movie DESC;
/*
 * JOIN approach
 * We are grouping by text columns so that's not most optimized but the query is simple and super short
 * 
 * Subquery
 * We face N + 1 problem again, max() function is looped for every single actor
 * 
 * CTE
 * Clean logic, we search on integers than add the names at the end. For me it's the best option to introduce it on production 
 * because firstly we search by id's and after that we attach text.
 */


-- V2 gaps between sequential films per each actor

-- JOIN 

SELECT 
    a.first_name, 
    a.last_name,
    f1.release_year AS current_release,
    MIN(f2.release_year) AS next_release,
    MIN(f2.release_year) - f1.release_year AS gap
FROM public.actor a
INNER JOIN public.film_actor fa1 ON a.actor_id = fa1.actor_id
INNER JOIN public.film f1 ON fa1.film_id = f1.film_id
INNER JOIN public.film_actor fa2 ON a.actor_id = fa2.actor_id
INNER JOIN public.film f2 ON fa2.film_id = f2.film_id 
    AND f2.release_year > f1.release_year
GROUP BY 
    a.actor_id, 
    a.first_name, 
    a.last_name, 
    f1.release_year
ORDER BY 
    gap DESC;

-- Subquery

SELECT 
    a.first_name, 
    a.last_name,
    f1.release_year AS current_release,
    
    -- Find the very next movie (smallest year > current year)
    (
        SELECT MIN(f2.release_year)
        FROM public.film_actor fa2
        INNER JOIN public.film f2 ON fa2.film_id = f2.film_id
        WHERE fa2.actor_id = a.actor_id 
          AND f2.release_year > f1.release_year
    ) AS next_release,
    
    -- The same subquery just to calulate the gap
    (
        SELECT MIN(f2.release_year)
        FROM public.film_actor fa2
        INNER JOIN public.film f2 ON fa2.film_id = f2.film_id
        WHERE fa2.actor_id = a.actor_id 
          AND f2.release_year > f1.release_year
    ) - f1.release_year AS gap_in_years
    
FROM public.actor a
INNER JOIN public.film_actor fa1 ON a.actor_id = fa1.actor_id
INNER JOIN public.film f1 ON fa1.film_id = f1.film_id

-- Drop the row if there's no 'next' movie
WHERE (
    SELECT MIN(f2.release_year)
    FROM public.film_actor fa2
    INNER JOIN public.film f2 ON fa2.film_id = f2.film_id
    WHERE fa2.actor_id = a.actor_id 
      AND f2.release_year > f1.release_year
) IS NOT NULL

GROUP BY 
    a.actor_id, 
    a.first_name, 
    a.last_name, 
    f1.release_year
    
ORDER BY 
    gap_in_years DESC;

--CTE
-- Create a list of year per actor without duplicates
-- Joining everything on integers
-- Attaching text to do id's
WITH UniqueActorYears AS (
    SELECT DISTINCT fa.actor_id, f.release_year
    FROM public.film_actor fa
    INNER JOIN public.film f ON fa.film_id = f.film_id
),
SequentialGaps AS (
    -- Finding the 'next' year using a self-join
    SELECT 
        uy1.actor_id,
        uy1.release_year AS current_release,
        MIN(uy2.release_year) AS next_release
    FROM UniqueActorYears uy1
    INNER JOIN UniqueActorYears uy2 
        ON uy1.actor_id = uy2.actor_id 
        AND uy2.release_year > uy1.release_year
    GROUP BY 
        uy1.actor_id, 
        uy1.release_year
)
SELECT 
    a.first_name, 
    a.last_name,
    sg.current_release,
    sg.next_release,
    sg.next_release - sg.current_release AS gap_in_years
FROM public.actor a
INNER JOIN SequentialGaps sg ON a.actor_id = sg.actor_id
ORDER BY 
    gap_in_years DESC;

/*
 1. JOIN approach
 Not the best option as we face duplicate grouping 
 
 2.Subquery
 N + 1 issue, min() function loops for every single movie an actor has made, but the logic for finding the next year is 
 very explicit
 
 3 CTE
 Best in case of optimalization, but we have to write a bit longer code. But still for production purpose it is the best option 
 Another option could be a window function, but it was prohibited in the task rules.
*/