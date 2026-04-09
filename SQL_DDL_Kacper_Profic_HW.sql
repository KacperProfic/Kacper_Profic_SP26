-- PostgreSQL does not support 'CREATE DATABASE IF NOT EXISTS'.
CREATE DATABASE hotel_booking_system_db;

CREATE SCHEMA IF NOT EXISTS booking;


--I changed all primary keys data types from int to INT GENERATED ALWAYS AS IDENTITY.
--This fulfills the requirement to use GENERATED ALWAYS AS columns and allows the database to 
--automatically generate unique surrogate keys.

/*
-- Execution order explanation 
Relational databases enforce referential integrity. You must create parent tables before child tables.
If you try to create a child table referencing a parent table that doesn't exist yet.

  What if you choose wrong data type:
-  using FLOAT instead of NUMERIC for financial data causes rounding errors.
-  using standard INT instead of BIGINT in large systems might lead to integer overflow
-  allocating too much memory for small data slows down indexing and reading.

*/
CREATE TABLE IF NOT EXISTS booking.countries (
country_id INT GENERATED ALWAYS AS IDENTITY,
country_name varchar(100) NOT NULL,

CONSTRAINT pk_countries PRIMARY KEY (country_id)
);

CREATE TABLE IF NOT EXISTS booking.services (
service_id INT GENERATED ALWAYS AS IDENTITY,
service_name varchar(200) NOT NULL,
-- added a check to avoid adding negative values 
service_price NUMERIC(8,2) NOT NULL CONSTRAINT chk_services_price CHECK (service_price >= 0),

CONSTRAINT pk_services PRIMARY KEY (service_id)
);

CREATE TABLE IF NOT EXISTS booking.positions ( 
position_id INT GENERATED ALWAYS AS IDENTITY,
position_name varchar(200) NOT NULL,
--Preserves from inserting negative or 0 values to a emplyee hourly rate, it would lead to wrong calulations if
--negative value would be inserted
hourly_rate NUMERIC(8,2) NOT NULL CONSTRAINT chk_positions_hourly_rate CHECK (hourly_rate > 0),

CONSTRAINT pk_positions PRIMARY KEY (position_id)
);

/* 
I changed the column name 'type' to 'room_type'. 'type' is a reserved keyword in dbms. 
Changing it prevents syntax conflicts.
*/
CREATE TABLE IF NOT EXISTS booking.room_types (
room_type_id INT GENERATED ALWAYS AS IDENTITY,
room_type varchar(50) NOT NULL,

--Prevents inserting a room capacity of 0 or less.
capacity int NOT NULL CONSTRAINT chk_room_types_capacity CHECK (capacity > 0), 
price NUMERIC(8,2) NOT NULL CONSTRAINT chk_room_types_price CHECK (price > 0),  
valid_from timestamp DEFAULT CURRENT_TIMESTAMP NOT NULL,
valid_to timestamp, 
is_current boolean DEFAULT TRUE NOT NULL,


CONSTRAINT pk_room_types PRIMARY KEY (room_type_id)
);

/*
What if FK is missing?
If a FK constraint is missing, the database cannot enforce referential integrity. 
This means you could insert a record into 'addresses' with a 'country_id' 
that does not exist in the 'countries' table. This leads to "orphan records" and data corruption
*/

CREATE TABLE IF NOT EXISTS booking.addresses (
address_id INT GENERATED ALWAYS AS IDENTITY,
city varchar(150) NOT NULL,
street varchar(150) NOT NULL,
country_id int NOT NULL,
postal_code varchar(20) NOT NULL,
district varchar(50) NOT NULL,
building_number varchar(15) NOT NULL,

CONSTRAINT pk_addresses PRIMARY KEY (address_id),
CONSTRAINT fk_addresses_countries FOREIGN KEY (country_id) REFERENCES booking.countries (country_id)
);

CREATE TABLE IF NOT EXISTS booking.clients (
client_id INT GENERATED ALWAYS AS IDENTITY,
address_id int NOT NULL,
first_name varchar(200) NOT null,
last_name varchar(200) NOT NULL,
-- UNIQUE prevents registering multiple clients with the exact same phone number or email address.
phone_number varchar(30) NOT NULL UNIQUE,
email varchar(50) NOT NULL UNIQUE,

CONSTRAINT pk_clients PRIMARY KEY (client_id),

CONSTRAINT fk_clients_addresses FOREIGN KEY (address_id) REFERENCES booking.addresses (address_id)

);

CREATE TABLE IF NOT EXISTS booking.hotels (
hotel_id INT GENERATED ALWAYS AS IDENTITY,
address_id int NOT NULL,

CONSTRAINT pk_hotels PRIMARY KEY (hotel_id),
CONSTRAINT fk_hotels_addresses FOREIGN KEY (address_id) REFERENCES booking.addresses (address_id)
);

CREATE TABLE IF NOT EXISTS booking.rooms (
room_id INT GENERATED ALWAYS AS IDENTITY,
room_type_id int NOT NULL,
hotel_id int NOT NULL,
room_number varchar(10) NOT NULL,
-- prevents inserting random, uncontrolled text into the room status.
status varchar(50) NOT NULL CONSTRAINT chk_rooms_status CHECK (UPPER(status) IN ('VACANT', 'OCCUPIED', 'CLEAN', 'DIRTY')),
valid_from timestamp DEFAULT current_timestamp NOT NULL,
valid_to timestamp,
is_current boolean DEFAULT TRUE NOT NULL,


CONSTRAINT pk_rooms PRIMARY KEY (room_id),
CONSTRAINT fk_rooms_room_types FOREIGN KEY (room_type_id) REFERENCES booking.room_types (room_type_id),
CONSTRAINT fk_rooms_hotels FOREIGN KEY (hotel_id) REFERENCES booking.hotels (hotel_id)

);

CREATE TABLE IF NOT EXISTS booking.employees (
employee_id INT GENERATED ALWAYS AS IDENTITY,
address_id int NOT NULL,
first_name varchar(200) NOT NULL,
last_name varchar(200) NOT NULL,
-- UNIQUE prevents registering multiple employees with the exact same phone number or email address.
phone_number varchar(50) NOT NULL UNIQUE,
email varchar(50) NOT NULL UNIQUE,
position_id int NOT NULL,
hotel_id int NOT NULL,

CONSTRAINT pk_employees PRIMARY KEY (employee_id),
CONSTRAINT fk_employees_addresses FOREIGN KEY (address_id) REFERENCES booking.addresses (address_id),
CONSTRAINT fk_employees_positions FOREIGN KEY (position_id) REFERENCES booking.positions (position_id),
CONSTRAINT fk_employees_hotels FOREIGN KEY (hotel_id) REFERENCES booking.hotels (hotel_id)

);

CREATE TABLE IF NOT EXISTS booking.reservations (
reservation_id INT GENERATED ALWAYS AS IDENTITY,
client_id int NOT NULL,
hotel_id int NOT NULL,
employee_id int,
-- Date greater than Jan 1, 2000, prevents inserting unusually old or incorrect dates
reservation_date timestamp NOT NULL CONSTRAINT chk_reservations_date CHECK (reservation_date > '2000-01-01 00:00:00'),

CONSTRAINT pk_reservations PRIMARY KEY (reservation_id),
CONSTRAINT fk_reservations_clients FOREIGN KEY (client_id) REFERENCES booking.clients (client_id),
CONSTRAINT fk_reservations_hotels FOREIGN KEY (hotel_id) REFERENCES booking.hotels (hotel_id),
CONSTRAINT fk_reservations_employees FOREIGN KEY (employee_id) REFERENCES booking.employees (employee_id)

);

CREATE TABLE IF NOT EXISTS booking.payments (
payment_id INT GENERATED ALWAYS AS IDENTITY,
reservation_id int NOT NULL,
payment_method varchar(100) NOT NULL,
amount NUMERIC(8,2) NOT NULL CONSTRAINT chk_payment_amount CHECK (amount > 0),
payment_date timestamp NOT NULL CONSTRAINT chk_payments_date CHECK (payment_date > '2000-01-01 00:00:00'),
payment_status varchar(50) NOT NULL CONSTRAINT chk_payments_status CHECK (UPPER(payment_status) IN ('PENDING', 'COMPLETED', 'FAILED', 'REFUNDED', 'PARTIALLY PAID')),

CONSTRAINT pk_payments PRIMARY KEY (payment_id),
CONSTRAINT fk_payments_reservations FOREIGN KEY (reservation_id) REFERENCES booking.reservations (reservation_id)

);


CREATE TABLE IF NOT EXISTS booking.reservations_rooms (
reservation_id int NOT NULL,
room_id int NOT NULL,
check_in_date timestamp NOT NULL,
check_out_date timestamp,

CONSTRAINT pk_reservation_rooms_reservations PRIMARY KEY (reservation_id, room_id),
CONSTRAINT fk_reservation_rooms_reservations FOREIGN KEY (reservation_id) REFERENCES booking.reservations (reservation_id),
CONSTRAINT fk_reservation_rooms_rooms FOREIGN KEY (room_id) REFERENCES booking.rooms (room_id),
-- we check if the leaving date is not before the check in date 
CONSTRAINT chk_dates_logic CHECK (check_out_date > check_in_date)

);

CREATE TABLE IF NOT EXISTS booking.reservations_services (
reservation_id int NOT NULL,
service_id int NOT NULL,
quantity int DEFAULT 1 NOT NULL,
price_at_booking NUMERIC(8,2) NOT NULL CONSTRAINT chk_res_services_price_at_booking CHECK (price_at_booking > 0),

CONSTRAINT pk_reservations_services PRIMARY KEY (reservation_id, service_id),

CONSTRAINT fk_reservations_services_reservations FOREIGN KEY (reservation_id) REFERENCES booking.reservations (reservation_id),
CONSTRAINT fk_reservations_services_services FOREIGN KEY (service_id) REFERENCES booking.services (service_id)
);

/*
Data consistency is ensured by the database constraints (CHECK, NOT NULL, UNIQUE) 
defined in the DDL phase. By using 'WHERE NOT EXISTS', we ensure that executing 
this script multiple times will not create duplicate records.

Instead of hardcoding auto-generated surrogate keys (like '1' or '2' for foreign keys), 
I use subqueries (e.g., SELECT country_id FROM...) to dynamically fetch the correct 
Primary Key based on natural business values (like country name or email). 
This guarantees referential integrity even if the IDs change.
*/


INSERT INTO booking.countries (country_name)
SELECT 'Poland' WHERE NOT EXISTS (SELECT 1 FROM booking.countries WHERE UPPER(country_name) = 'POLAND');
INSERT INTO booking.countries (country_name)
SELECT 'Germany' WHERE NOT EXISTS (SELECT 1 FROM booking.countries WHERE UPPER(country_name) = 'GERMANY');

INSERT INTO booking.services (service_name, service_price)
SELECT 'Breakfast', 45.00 WHERE NOT EXISTS (SELECT 1 FROM booking.services WHERE UPPER(service_name) = 'BREAKFAST');
INSERT INTO booking.services (service_name, service_price)
SELECT 'Massage', 80.00 WHERE NOT EXISTS (SELECT 1 FROM booking.services WHERE UPPER(service_name) = 'MASSAGE');

INSERT INTO booking.positions (position_name, hourly_rate)
SELECT 'Receptionist', 25.00 WHERE NOT EXISTS (SELECT 1 FROM booking.positions WHERE UPPER(position_name) = 'RECEPTIONIST');
INSERT INTO booking.positions (position_name, hourly_rate)
SELECT 'Manager', 60.00 WHERE NOT EXISTS (SELECT 1 FROM booking.positions WHERE UPPER(position_name) = 'MANAGER');

INSERT INTO booking.room_types (room_type, capacity, price, is_current)
SELECT 'Standard', 2, 150.00, TRUE WHERE NOT EXISTS (SELECT 1 FROM booking.room_types WHERE UPPER(room_type) = 'STANDARD');
INSERT INTO booking.room_types (room_type, capacity, price, is_current)
SELECT 'Single Room', 1, 100.00, TRUE WHERE NOT EXISTS (SELECT 1 FROM booking.room_types WHERE UPPER(room_type) = 'SINGLE ROOM');

INSERT INTO booking.addresses (city, street, country_id, postal_code, district, building_number)
SELECT 'Krakow', 'Florianska', (SELECT country_id FROM booking.countries WHERE UPPER(country_name) = 'POLAND'), '31-019', 'Stare Miasto', '43'
WHERE NOT EXISTS (SELECT 1 FROM booking.addresses WHERE UPPER(city) = 'KRAKOW' AND UPPER(street) = 'FLORIANSKA');

INSERT INTO booking.addresses (city, street, country_id, postal_code, district, building_number)
SELECT 'Berlin', 'Alexanderplatz', (SELECT country_id FROM booking.countries WHERE UPPER(country_name) = 'GERMANY'), '10178', 'Mitte', '1'
WHERE NOT EXISTS (SELECT 1 FROM booking.addresses WHERE UPPER(city) = 'BERLIN' AND UPPER(street) = 'ALEXANDERPLATZ');

INSERT INTO booking.clients (address_id, first_name, last_name, phone_number, email)
SELECT (SELECT address_id FROM booking.addresses WHERE UPPER(city) = 'KRAKOW' LIMIT 1), 'Jan', 'Kowalski', '+48123456789', 'jan@gmail.com'
WHERE NOT EXISTS (SELECT 1 FROM booking.clients WHERE email = 'jan@gmail.com');

INSERT INTO booking.clients (address_id, first_name, last_name, phone_number, email)
SELECT (SELECT address_id FROM booking.addresses WHERE UPPER(city) = 'BERLIN' LIMIT 1), 'Tomas', 'Muller', '+49123456789', 'tomas@gmail.com'
WHERE NOT EXISTS (SELECT 1 FROM booking.clients WHERE email = 'tomas@gmail.com');

INSERT INTO booking.hotels (address_id)
SELECT (SELECT address_id FROM booking.addresses WHERE UPPER(city) = 'KRAKOW' LIMIT 1)
WHERE NOT EXISTS (SELECT 1 FROM booking.hotels WHERE address_id = (SELECT address_id FROM booking.addresses WHERE UPPER(city) = 'KRAKOW' LIMIT 1));

INSERT INTO booking.hotels (address_id)
SELECT (SELECT address_id FROM booking.addresses WHERE UPPER(city) = 'BERLIN' LIMIT 1)
WHERE NOT EXISTS (SELECT 1 FROM booking.hotels WHERE address_id = (SELECT address_id FROM booking.addresses WHERE UPPER(city) = 'BERLIN' LIMIT 1));


INSERT INTO booking.rooms (room_type_id, hotel_id, room_number, status)
SELECT 
    (SELECT room_type_id FROM booking.room_types WHERE UPPER(room_type) = 'STANDARD'), 
    (SELECT hotel_id FROM booking.hotels LIMIT 1), 
    '56', 
    'VACANT'
WHERE NOT EXISTS (SELECT 1 FROM booking.rooms WHERE UPPER(room_number) = '56');

INSERT INTO booking.rooms (room_type_id, hotel_id, room_number, status)
SELECT 
    (SELECT room_type_id FROM booking.room_types WHERE UPPER(room_type) = 'SINGLE ROOM'), 
    (SELECT hotel_id FROM booking.hotels LIMIT 1 OFFSET 1), 
    '192B', 
    'CLEAN'
WHERE NOT EXISTS (SELECT 1 FROM booking.rooms WHERE UPPER(room_number) = '192B');


INSERT INTO booking.employees (address_id, first_name, last_name, phone_number, email, position_id, hotel_id)
SELECT 
    (SELECT address_id FROM booking.addresses WHERE UPPER(city) = 'KRAKOW' LIMIT 1), 
    'Jan', 'Nowak', '+48111422333', 'jan.n@hotel.com',
    (SELECT position_id FROM booking.positions WHERE UPPER(position_name) = 'RECEPTIONIST'),
    (SELECT hotel_id FROM booking.hotels LIMIT 1)
WHERE NOT EXISTS (SELECT 1 FROM booking.employees WHERE email = 'jan.n@hotel.com');

INSERT INTO booking.employees (address_id, first_name, last_name, phone_number, email, position_id, hotel_id)
SELECT 
    (SELECT address_id FROM booking.addresses WHERE UPPER(city) = 'BERLIN' LIMIT 1), 
    'Klaus', 'Muller', '+49555666321', 'klaus.m@hotel.com',
    (SELECT position_id FROM booking.positions WHERE UPPER(position_name) = 'MANAGER'),
    (SELECT hotel_id FROM booking.hotels LIMIT 1 OFFSET 1)
WHERE NOT EXISTS (SELECT 1 FROM booking.employees WHERE email = 'klaus.m@hotel.com');

INSERT INTO booking.reservations (client_id, hotel_id, employee_id, reservation_date)
SELECT 
    (SELECT client_id FROM booking.clients WHERE email = 'jan@gmail.com'),
    (SELECT hotel_id FROM booking.hotels LIMIT 1),
    (SELECT employee_id FROM booking.employees WHERE email = 'jan.n@hotel.com'),
    '2024-05-10 14:00:00'
WHERE NOT EXISTS (SELECT 1 FROM booking.reservations WHERE reservation_date = '2024-05-10 14:00:00');

INSERT INTO booking.reservations (client_id, hotel_id, employee_id, reservation_date)
SELECT 
    (SELECT client_id FROM booking.clients WHERE email = 'tomas@gmail.com'),
    (SELECT hotel_id FROM booking.hotels LIMIT 1 OFFSET 1),
    (SELECT employee_id FROM booking.employees WHERE email = 'klaus.m@hotel.com'),
    '2024-06-15 09:30:00'
WHERE NOT EXISTS (SELECT 1 FROM booking.reservations WHERE reservation_date = '2024-06-15 09:30:00');

INSERT INTO booking.payments (reservation_id, payment_method, amount, payment_date, payment_status)
SELECT 
    (SELECT reservation_id FROM booking.reservations WHERE reservation_date = '2024-05-10 14:00:00'),
    'Credit Card', 120.00, '2024-05-10 14:05:00', 'COMPLETED'
WHERE NOT EXISTS (SELECT 1 FROM booking.payments WHERE payment_date = '2024-05-10 14:05:00');

INSERT INTO booking.payments (reservation_id, payment_method, amount, payment_date, payment_status)
SELECT 
    (SELECT reservation_id FROM booking.reservations WHERE reservation_date = '2024-06-15 09:30:00'),
    'Bank Transfer', 250.00, '2024-06-16 10:00:00', 'PENDING'
WHERE NOT EXISTS (SELECT 1 FROM booking.payments WHERE payment_date = '2024-06-16 10:00:00');

INSERT INTO booking.reservations_rooms (reservation_id, room_id, check_in_date, check_out_date)
SELECT 
    (SELECT reservation_id FROM booking.reservations WHERE reservation_date = '2024-05-10 14:00:00'),
    (SELECT room_id FROM booking.rooms WHERE room_number = '56'),
    '2024-05-20 14:00:00', '2024-05-25 10:00:00'
WHERE NOT EXISTS (SELECT 1 FROM booking.reservations_rooms WHERE room_id = (SELECT room_id FROM booking.rooms WHERE room_number = '56') AND check_in_date = '2024-05-20 14:00:00');

INSERT INTO booking.reservations_rooms (reservation_id, room_id, check_in_date, check_out_date)
SELECT 
    (SELECT reservation_id FROM booking.reservations WHERE reservation_date = '2024-06-15 09:30:00'),
    (SELECT room_id FROM booking.rooms WHERE room_number = '192B'),
    '2024-07-01 15:00:00', '2024-07-10 11:00:00'
WHERE NOT EXISTS (SELECT 1 FROM booking.reservations_rooms WHERE room_id = (SELECT room_id FROM booking.rooms WHERE room_number = '192B') AND check_in_date = '2024-07-01 15:00:00');

INSERT INTO booking.reservations_services (reservation_id, service_id, quantity, price_at_booking)
SELECT 
    (SELECT reservation_id FROM booking.reservations WHERE reservation_date = '2024-05-10 14:00:00'),
    (SELECT service_id FROM booking.services WHERE UPPER(service_name) = 'BREAKFAST'),
    2, 45.00
WHERE NOT EXISTS (SELECT 1 FROM booking.reservations_services WHERE reservation_id = (SELECT reservation_id FROM booking.reservations WHERE reservation_date = '2024-05-10 14:00:00') AND service_id = (SELECT service_id FROM booking.services WHERE UPPER(service_name) = 'BREAKFAST'));

INSERT INTO booking.reservations_services (reservation_id, service_id, quantity, price_at_booking)
SELECT 
    (SELECT reservation_id FROM booking.reservations WHERE reservation_date = '2024-06-15 09:30:00'),
    (SELECT service_id FROM booking.services WHERE UPPER(service_name) = 'MASSAGE'),
    1, 80.00
WHERE NOT EXISTS (SELECT 1 FROM booking.reservations_services WHERE reservation_id = (SELECT reservation_id FROM booking.reservations WHERE reservation_date = '2024-06-15 09:30:00') AND service_id = (SELECT service_id FROM booking.services WHERE UPPER(service_name) = 'MASSAGE'));

ALTER TABLE booking.countries ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;
ALTER TABLE booking.services ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;
ALTER TABLE booking.positions ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;
ALTER TABLE booking.room_types ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;
ALTER TABLE booking.addresses ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;
ALTER TABLE booking.clients ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;
ALTER TABLE booking.hotels ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;
ALTER TABLE booking.rooms ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;
ALTER TABLE booking.employees ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;
ALTER TABLE booking.reservations ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;
ALTER TABLE booking.payments ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;
ALTER TABLE booking.reservations_rooms ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;
ALTER TABLE booking.reservations_services ADD COLUMN IF NOT EXISTS record_ts DATE DEFAULT CURRENT_DATE NOT NULL;