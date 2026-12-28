/*
Create a new user with the username "rentaluser" and the password "rentalpassword". 
Give the user the ability to connect to the database but no other permissions.

Grant "rentaluser" permission allows reading data from the "customer" table. 
Сheck to make sure this permission works correctly: write a SQL query to select all customers.

Create a new user group called "rental" and add "rentaluser" to the group. 
Grant the "rental" group INSERT and UPDATE permissions for the "rental" table.

Insert a new row and update one existing row in the "rental" table under that role.

Revoke the "rental" group's INSERT permission for the "rental" table. 

Try to insert new rows into the "rental" table make sure this action is denied.

Create a personalized role for any customer already existing in the dvd_rental database. 
The name of the role name must be client_{first_name}_{last_name} (omit curly brackets). 
The customer's payment and rental history must not be empty. 

For each permission change:
Demonstrate both successful and denied access 
Provide SQL query showing the error message when access is restricted


*/

-- PostgreSQL has no CREATE ROLE IF NOT EXISTS, so existence is checked in pg_roles.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rentaluser') THEN
        CREATE ROLE rentaluser WITH LOGIN PASSWORD 'rentalpassword';
    END IF;
END $$;
GRANT CONNECT ON DATABASE dvd_rental TO rentaluser;

GRANT SELECT ON public.customer TO rentaluser;

SET ROLE rentaluser;

SELECT * FROM public.customer; -- SELECT works as expected

UPDATE public.customer SET first_name = 'JOHN' WHERE customer_id = 1; -- access denied 

-- SQL Error [42501]: ERROR: permission denied for table customer

RESET ROLE;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rental') THEN
        CREATE ROLE rental NOLOGIN;
    END IF;
END $$;

GRANT rental TO rentaluser;

GRANT INSERT, UPDATE ON public.rental TO rental;

SET ROLE rentaluser;

UPDATE public.rental SET return_date = CURRENT_TIMESTAMP; -- using WHERE clause could lead to dening acces due to no access to SELECT operation

INSERT INTO public.rental (rental_id, rental_date, inventory_id, customer_id, staff_id) 
VALUES (99999, CURRENT_TIMESTAMP, 2, 2, 3); -- valid operation

DELETE FROM public.rental WHERE rental_id = 2; -- access denied

-- SQL Error [42501]: ERROR: permission denied for table rental

RESET ROLE;

SELECT current_user;

REVOKE INSERT ON public.rental FROM rental;

SET ROLE rentaluser;

INSERT INTO public.rental (rental_id, rental_date, inventory_id, customer_id, staff_id) 
VALUES (99999, CURRENT_TIMESTAMP, 2, 2, 3); --access denied

-- SQL Error [42501]: ERROR: permission denied for table rental

RESET ROLE;


DO $$
DECLARE
    v_role text;
BEGIN
    SELECT 'client_' || LOWER(first_name) || '_' || LOWER(last_name) INTO v_role
    FROM public.customer
    WHERE EXISTS (SELECT 1 FROM public.rental WHERE customer_id = customer.customer_id)
      AND EXISTS (SELECT 1 FROM public.payment WHERE customer_id = customer.customer_id)
    LIMIT 1;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_role) THEN
        EXECUTE format('CREATE ROLE %I WITH LOGIN PASSWORD ''password''', v_role);
    END IF;
  	EXECUTE format('GRANT CONNECT ON DATABASE dvd_rental TO %I', v_role);
    EXECUTE format('GRANT SELECT ON public.rental, public.payment, public.customer TO %I', v_role);

     RAISE NOTICE 'Created role: %', v_role;
END $$;

/*

Read about row-level security (https://www.postgresql.org/docs/12/ddl-rowsecurity.html) 
Configure that role so that the customer can only access their own data in the "rental" and "payment" tables. 
Write a query to make sure this user sees only their own data and one to show zero rows or error
As a result you have to demonstrate:
access to allowed records 
denied access to other users’ records 


*/
--enabling row level security, now every normal access to the table must be allowed by row security policy (excluding table's owner)

ALTER TABLE public.rental ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment ENABLE ROW LEVEL SECURITY;



CREATE POLICY susan_rental_policy ON public.rental
FOR SELECT
USING (customer_id = (SELECT customer_id FROM public.customer WHERE 'client_' || LOWER(first_name) || '_' || LOWER(last_name) = current_user));

CREATE POLICY susan_payment_policy ON public.payment
FOR SELECT
USING (customer_id = (SELECT customer_id FROM public.customer WHERE 'client_' || LOWER(first_name) || '_' || LOWER(last_name) = current_user));

SET ROLE client_susan_wilson;

--It returns only rental for Susan
SELECT * FROM public.rental;

SELECT * FROM public.rental WHERE customer_id = 999; -- If we try to find rentals for other customer, in return we have empty table, but no error

RESET ROLE;

SELECT current_user;

SELECT version();