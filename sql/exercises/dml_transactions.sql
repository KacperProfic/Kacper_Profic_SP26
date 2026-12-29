BEGIN;

/*
 * I'm using INSERT INTO .. SELECT to prevent hardcoding the ID's now the code is looking into language table and checks
 * what ID the 'English' language has.
 * 
 * Data uniqueness is guaranteed by using the WHERE NOT EXISTS, it checks if the record already exists before inserting
 * 
 * Relationships are established dynamically with SELECT clause and IN/WHERE conditions where we check if it matches natural keys
 *
 */
--Adding films

WITH new_films AS (
    SELECT 'TOP GUN: MAVERICK' AS title, 2022 AS release_year, language_id, 7 AS rental_duration, 4.99 AS rental_rate, CURRENT_DATE AS last_update FROM public.language WHERE UPPER(name) = 'ENGLISH'
    UNION ALL SELECT 'SPIDER-MAN: NO WAY HOME', 2021, language_id, 14, 9.99, CURRENT_DATE FROM public.language WHERE UPPER(name) = 'ENGLISH'
    UNION ALL SELECT 'THE LORD OF THE RINGS: THE RETURN OF THE KING', 2003, language_id, 21, 19.99, CURRENT_DATE FROM public.language WHERE UPPER(name) = 'ENGLISH'
)
INSERT INTO public.film (title, release_year, language_id, rental_duration, rental_rate, last_update)
SELECT * FROM new_films nf
WHERE NOT EXISTS (
    SELECT 1 FROM public.film f WHERE UPPER(f.title) = UPPER(nf.title)
)
RETURNING *;

-- adding actors
WITH new_actors AS (
    SELECT 'TOM' AS first_name, 'CRUISE' AS last_name, CURRENT_DATE AS last_update
    UNION ALL SELECT 'MILES', 'TELLER', CURRENT_DATE
    UNION ALL SELECT 'TOM', 'HOLLAND', CURRENT_DATE
    UNION ALL SELECT 'ZENDAYA', 'COLEMAN', CURRENT_DATE
    UNION ALL SELECT 'VIGGO', 'MORTENSEN', CURRENT_DATE
    UNION ALL SELECT 'ELIJAH', 'WOOD', CURRENT_DATE
)
INSERT INTO public.actor (first_name, last_name, last_update)
SELECT * FROM new_actors na
WHERE NOT EXISTS (
    SELECT 1 FROM public.actor a 
    WHERE UPPER(a.first_name) = UPPER(na.first_name) AND UPPER(a.last_name) = UPPER(na.last_name)
)
RETURNING *;

--Linking actors with films 
INSERT INTO public.film_actor (actor_id, film_id, last_update)
SELECT a.actor_id, f.film_id, CURRENT_DATE
FROM public.actor a, public.film f
WHERE (UPPER(a.last_name), UPPER(f.title)) IN (
    ('CRUISE', 'TOP GUN: MAVERICK'),
    ('TELLER', 'TOP GUN: MAVERICK'),
    ('HOLLAND', 'SPIDER-MAN: NO WAY HOME'),
    ('COLEMAN', 'SPIDER-MAN: NO WAY HOME'),
    ('MORTENSEN', 'THE LORD OF THE RINGS: THE RETURN OF THE KING'),
    ('WOOD', 'THE LORD OF THE RINGS: THE RETURN OF THE KING')
)
AND NOT EXISTS (
    SELECT 1 FROM public.film_actor fa 
    WHERE fa.actor_id = a.actor_id AND fa.film_id = f.film_id
)
RETURNING *;

COMMIT;



BEGIN;

/* 
 * The address table has to stay untouched
 * Again I used the WHERE .. NOT EXISTS caluse to insert no duplicates
 * Code finds the customer using a subquery with GROUP BY clause
 */

-- adding movies to inventory
INSERT INTO public.inventory (film_id, store_id, last_update)
SELECT f.film_id, 1, CURRENT_DATE
FROM public.film f
WHERE UPPER(f.title) IN ('TOP GUN: MAVERICK', 'SPIDER-MAN: NO WAY HOME', 'THE LORD OF THE RINGS: THE RETURN OF THE KING')
AND NOT EXISTS (
    SELECT 1 FROM public.inventory i 
    WHERE i.film_id = f.film_id AND i.store_id = 1
)
RETURNING *;


UPDATE public.customer
SET first_name = UPPER('Kacper'),
    last_name = UPPER('Profic'),
    email = LOWER('kacp.pro@gmail.com'),
    address_id = (SELECT address_id FROM public.address LIMIT 1),
    last_update = CURRENT_DATE
WHERE customer_id = (
    SELECT customer_id 
    FROM public.rental 
    GROUP BY customer_id 
    HAVING COUNT(rental_id) >= 43 -- searching for any customer with more than 43 rentals
    
    INTERSECT
    
    SELECT customer_id
    FROM public.payment
    GROUP BY customer_id 
    HAVING count(payment_id) >= 43
    
    LIMIT 1
    
)
RETURNING *;

COMMIT;


SELECT * FROM public.payment WHERE customer_id = (SELECT customer_id FROM public.customer WHERE UPPER(first_name) = 'KACPER' AND UPPER(last_name) = 'PROFIC' LIMIT 1);

SELECT * FROM public.rental WHERE customer_id = (SELECT customer_id FROM public.customer WHERE UPPER(first_name) = 'KACPER' AND UPPER(last_name) = 'PROFIC' LIMIT 1);

BEGIN;

/*
 * Deleting is safe beause we first delete the child records and after that the parent records.
 * The WHERE clause targets which records should be deleted. Only for customer 'KACPER PROFIC'
 */

-- removing payments and rentals 
DELETE FROM public.payment 
WHERE customer_id = (SELECT customer_id FROM public.customer WHERE UPPER(first_name) = 'KACPER' AND UPPER(last_name) = 'PROFIC' LIMIT 1)
RETURNING *;

DELETE FROM public.rental 
WHERE customer_id = (SELECT customer_id FROM public.customer WHERE UPPER(first_name) = 'KACPER' AND UPPER(last_name) = 'PROFIC' LIMIT 1)
RETURNING *;


-- renting movies
INSERT INTO public.rental (rental_date, inventory_id, customer_id, staff_id, last_update)
SELECT 
    CURRENT_DATE, 
    i.inventory_id, 
    c.customer_id, 
    (SELECT staff_id FROM public.staff LIMIT 1),
    CURRENT_DATE
FROM public.inventory i
JOIN public.film f ON i.film_id = f.film_id
CROSS JOIN (SELECT customer_id FROM public.customer WHERE UPPER(first_name) = 'KACPER' AND UPPER(last_name) = 'PROFIC' LIMIT 1) c
WHERE UPPER(f.title) IN ('TOP GUN: MAVERICK', 'SPIDER-MAN: NO WAY HOME', 'THE LORD OF THE RINGS: THE RETURN OF THE KING')
AND NOT EXISTS (
    SELECT 1 FROM public.rental r 
    WHERE r.inventory_id = i.inventory_id AND r.customer_id = c.customer_id
)
RETURNING *;


-- paying for the movies 
INSERT INTO public.payment (customer_id, staff_id, rental_id, amount, payment_date)
SELECT 
    r.customer_id, 
    r.staff_id, 
    r.rental_id, 
    f.rental_rate,
    '2017-03-01 12:00:00'
FROM public.rental r
JOIN public.inventory i ON r.inventory_id = i.inventory_id
JOIN public.film f ON i.film_id = f.film_id
WHERE r.customer_id = (SELECT customer_id FROM public.customer WHERE UPPER(first_name) = 'KACPER' AND UPPER(last_name) = 'PROFIC' LIMIT 1)
AND NOT EXISTS (
    SELECT 1 FROM public.payment p WHERE p.rental_id = r.rental_id
)
RETURNING *;

COMMIT;


/*
 * 1. Why separate transactions: 
 * We separate transactions to group task for example in one transaction we add films, then commit payments ect.
 *  
 * 2. What happens on failure & Rollback:
 * If any query fails, the entire transaction is aborted. ROLLBACK OCCURS and the database is getting 
 * reverted to a previous, so no partial data is being saved
 * 
 * 3. Referential integrity:
 * Maintained by inserting parent records before children (film -> inventory -> rental) 
 * and deleting children before parents (payment -> rental) to prevent fk errors.
 * 
 * 4. Avoiding duplicates:
 * Achieved by using WHERE NOT EXISTS in every INSERT. It checks if the record 
 * already exists
 * 
 * 5. Advantage of INSERT INTO ... SELECT:
 * It eliminates hardcoded IDs. We dynamically find FK's by their text values 
 *
 */