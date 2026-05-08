CREATE DATABASE real_estate_agency;

CREATE SCHEMA IF NOT EXISTS estate;

CREATE TABLE IF NOT EXISTS estate.agency_expenses(
-- GENERATED ALWAYS AS IDENTITY is a modern standard in PostgreSQL. It replaces SERIAL type
expense_id INT GENERATED ALWAYS AS IDENTITY,
category VARCHAR(100),
-- NUMERIC is crucial for financial data 
-- it prevents floating-point precision errors during calculations.
amount NUMERIC(12, 2) NOT NULL,
expense_date DATE NOT NULL DEFAULT CURRENT_DATE,
description TEXT,
last_updated TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT pk_agency_expenses PRIMARY KEY (expense_id),
-- CHECK constraint prevents negative expenses from being inserted.
CONSTRAINT chk_expenses_amount_positive CHECK (amount >= 0)
);

CREATE TABLE IF NOT EXISTS estate.features(
feature_id INT GENERATED ALWAYS AS IDENTITY,
feature_name VARCHAR(150) NOT NULL,
last_updated TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT pk_features PRIMARY KEY (feature_id)

);

CREATE TABLE IF NOT EXISTS estate.districts(
district_id INT GENERATED ALWAYS AS IDENTITY,
district_name VARCHAR(100) NOT NULL,
city VARCHAR(150) NOT NULL,
last_updated TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT pk_districts PRIMARY KEY (district_id)
);

CREATE TABLE IF NOT EXISTS estate.addresses(
address_id INT GENERATED ALWAYS AS IDENTITY,
district_id INT NOT NULL,
country VARCHAR(100) NOT NULL,
street VARCHAR(100) NOT NULL,
number_of_building VARCHAR(20) NOT NULL,
zip_code VARCHAR(20) NOT NULL,
last_updated TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT pk_addresses PRIMARY KEY (address_id),
-- FOREIGN KEY guarantees referential integrity - you cannot add an address in a non-existent district
CONSTRAINT fk_addresses_districts FOREIGN KEY (district_id) REFERENCES estate.districts (district_id)
);

CREATE TABLE IF NOT EXISTS estate.neighborhood_statistics(
stat_id INT GENERATED ALWAYS AS IDENTITY,
district_id INT NOT NULL,
-- date_trunc truncates the date to the first day of the month
recorded_month DATE NOT NULL DEFAULT date_trunc('month', current_date),
avg_price_per_sqm NUMERIC(12,2) NOT NULL,
avg_days_on_market INT,
last_updated TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT pk_neighborhood_statistics PRIMARY KEY (stat_id),
CONSTRAINT fk_neighborhood_statistics_districts FOREIGN KEY (district_id) REFERENCES estate.districts (district_id),
-- Unique index on a pair of columns ensures only one statistical entry per district in a given month
CONSTRAINT uq_district_month UNIQUE (district_id, recorded_month),
-- Both prices and the number of days on the market cannot be less than zero.
CONSTRAINT chk_neighborhood_price_positive CHECK (avg_price_per_sqm >= 0),
CONSTRAINT chk_neighborhood_days_positive CHECK (avg_days_on_market >= 0)
);

CREATE TYPE employee_role AS ENUM ('AGENT', 'BROKER', 'STAFF MEMBER', 'OTHER');

CREATE TABLE IF NOT EXISTS estate.employees(
employee_id INT GENERATED ALWAYS AS IDENTITY,
address_id INT NOT NULL,
first_name VARCHAR(200) NOT NULL,
last_name VARCHAR(200) NOT NULL,
role employee_role NOT NULL,
-- UNIQUE prevents registering two employees with the same email address.
email VARCHAR(100) NOT NULL UNIQUE,
phone_number VARCHAR(50) NOT NULL,
-- (Soft Delete) instead of removing the record, we set is_active to FALSE
-- This preserves the history of transactions assigned to this employee
is_active BOOLEAN NOT NULL DEFAULT TRUE,
last_updated TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT pk_employees PRIMARY KEY (employee_id),
CONSTRAINT fk_employees_addresses FOREIGN KEY (address_id) REFERENCES estate.addresses (address_id),
-- Simple email format validation at the database level.
CONSTRAINT chk_employees_email_format CHECK (email LIKE '%@%.%')
);

CREATE TYPE client_type AS ENUM ('BUYER','SELLER','TENANT','LANDLORD','OTHER');

CREATE TABLE IF NOT EXISTS estate.clients(
client_id INT GENERATED ALWAYS AS IDENTITY,
address_id INT NOT NULL,
first_name VARCHAR(200) NOT NULL,
last_name VARCHAR(200) NOT NULL,
client_type client_type NOT NULL,
email VARCHAR(100) NOT NULL UNIQUE,
phone_number VARCHAR(50) NOT NULL UNIQUE,
last_updated TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,


CONSTRAINT pk_clients PRIMARY KEY (client_id),
CONSTRAINT fk_clients_addresses FOREIGN KEY (address_id) REFERENCES estate.addresses(address_id),
-- Simple pattern matching constraint.
CONSTRAINT chk_clients_email_format CHECK(email LIKE '%@%.%')

);

CREATE TYPE offer_type AS ENUM ('SALE', 'RENT');

CREATE TABLE IF NOT EXISTS estate.properties(
property_id INT GENERATED ALWAYS AS IDENTITY,
address_id INT NOT NULL,
offer_type offer_type NOT NULL,
room_count INT NOT NULL,
current_price NUMERIC(10, 2) NOT NULL,
meterage NUMERIC(8,2) NOT NULL,
-- The value is calculated automatically upon INSERT/UPDATE  and saved to disk
price_per_sqm NUMERIC(10,2) GENERATED ALWAYS AS (current_price/meterage) STORED,
last_updated TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT pk_properties PRIMARY KEY (property_id),
CONSTRAINT fk_properties_addresses FOREIGN KEY(address_id) REFERENCES estate.addresses(address_id),
-- A property must have at least 1 room and a meterage strictly greater than 0.
CONSTRAINT chk_properties_room_count CHECK(room_count > 0),
CONSTRAINT chk_properties_meterage CHECK(meterage > 0)
);

CREATE TABLE IF NOT EXISTS estate.transactions(
transaction_id INT GENERATED ALWAYS AS IDENTITY,
client_id INT NOT NULL,
property_id INT NOT NULL,
employee_id INT NOT NULL,
transaction_date DATE NOT NULL DEFAULT CURRENT_DATE,
final_price NUMERIC(10,2) NOT NULL,
last_updated TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT pk_transactions PRIMARY KEY (transaction_id),
CONSTRAINT fk_transactions_clients FOREIGN KEY (client_id) REFERENCES estate.clients(client_id),
CONSTRAINT fk_transactions_properties FOREIGN KEY (property_id) REFERENCES estate.properties(property_id),
CONSTRAINT fk_transactions_employees FOREIGN KEY (employee_id) REFERENCES estate.employees(employee_id),
-- Ensures that the final sale or rent price is not negative, 
-- avoiding mathematical anomalies in financial reports.
CONSTRAINT chk_transactions_final_price CHECK(final_price >= 0)


);

CREATE TABLE IF NOT EXISTS estate.property_features (
property_id INT NOT NULL,
feature_id INT NOT NULL,
created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT pk_property_features PRIMARY KEY (property_id, feature_id),
CONSTRAINT fk_property_features_properties FOREIGN KEY (property_id) REFERENCES estate.properties(property_id),
CONSTRAINT fk_property_features_features FOREIGN KEY (feature_id) REFERENCES estate.features(feature_id)

);

CREATE TABLE IF NOT EXISTS estate.property_price_history(
history_id INT GENERATED ALWAYS AS IDENTITY,
property_id INT NOT NULL,
historical_price NUMERIC(12,2) NOT NULL,
effective_date DATE NOT NULL DEFAULT CURRENT_DATE,
created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT pk_property_price_history PRIMARY KEY (history_id),

CONSTRAINT fk_property_price_history_properties FOREIGN KEY (property_id) REFERENCES estate.properties(property_id),
-- Validates that historical prices are logical.
CONSTRAINT chk_history_price_positive CHECK (historical_price >= 0)

);


CREATE TABLE IF NOT EXISTS estate.transaction_commissions(
commission_id INT GENERATED ALWAYS AS IDENTITY,
transaction_id INT NOT NULL,
fee_type VARCHAR(50) NOT NULL,
amount NUMERIC(10,2) NOT NULL,
earned_date DATE NOT NULL DEFAULT CURRENT_DATE,
last_updated TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT pk_transaction_commissions PRIMARY KEY (commission_id),
CONSTRAINT fk_transaction_commissions_transactions FOREIGN KEY (transaction_id) REFERENCES estate.transactions(transaction_id),
-- Ensures the commission or fee collected is a positive value.
CONSTRAINT chk_commissions_amount_positive CHECK (amount >= 0)
);


ALTER TABLE estate.transactions 
ADD CONSTRAINT chk_transactions_future_date 
CHECK (transaction_date > '2026-01-01');

ALTER TABLE estate.properties 
ADD CONSTRAINT chk_properties_price_not_negative 
CHECK (current_price >= 0);

ALTER TABLE estate.transaction_commissions 
ADD CONSTRAINT chk_commissions_fee_type_list 
CHECK (fee_type IN ('VAT', 'SALES_TAX', 'OTHER'));

ALTER TABLE estate.employees 
ADD CONSTRAINT uq_employees_phone_number 
UNIQUE (phone_number);

ALTER TABLE estate.agency_expenses 
ALTER COLUMN category SET NOT NULL;

/*
 * **** DML **** 
 * Inserting values into tables
 *
 * Bypassing duplicate entries using the WHERE NOT EXISTS construct prevents errors 
 * when re-running the script.
 * 
 */

INSERT INTO estate.districts (district_name, city)
SELECT 'Stare Miasto', 'Kraków' WHERE NOT EXISTS (SELECT 1 FROM estate.districts WHERE district_name ILIKE 'Stare Miasto');
INSERT INTO estate.districts (district_name, city)
SELECT 'Kazimierz', 'Kraków' WHERE NOT EXISTS (SELECT 1 FROM estate.districts WHERE district_name ILIKE 'Kazimierz');
INSERT INTO estate.districts (district_name, city)
SELECT 'Krowodrza', 'Kraków' WHERE NOT EXISTS (SELECT 1 FROM estate.districts WHERE district_name ILIKE 'Krowodrza');
INSERT INTO estate.districts (district_name, city)
SELECT 'Podgórze', 'Kraków' WHERE NOT EXISTS (SELECT 1 FROM estate.districts WHERE district_name ILIKE 'Podgórze');
INSERT INTO estate.districts (district_name, city)
SELECT 'Nowa Huta', 'Kraków' WHERE NOT EXISTS (SELECT 1 FROM estate.districts WHERE district_name ILIKE 'Nowa Huta');
INSERT INTO estate.districts (district_name, city)
SELECT 'Grzegórzki', 'Kraków' WHERE NOT EXISTS (SELECT 1 FROM estate.districts WHERE district_name ILIKE 'Grzegórzki');


INSERT INTO estate.features (feature_name)
SELECT 'Balcony' WHERE NOT EXISTS (SELECT 1 FROM estate.features WHERE feature_name ILIKE 'Balcony');
INSERT INTO estate.features (feature_name)
SELECT 'Underground Parking' WHERE NOT EXISTS (SELECT 1 FROM estate.features WHERE feature_name ILIKE 'Underground Parking');
INSERT INTO estate.features (feature_name)
SELECT 'Smart Home System' WHERE NOT EXISTS (SELECT 1 FROM estate.features WHERE feature_name ILIKE 'Smart Home System');
INSERT INTO estate.features (feature_name)
SELECT 'Garden' WHERE NOT EXISTS (SELECT 1 FROM estate.features WHERE feature_name ILIKE 'Garden');
INSERT INTO estate.features (feature_name)
SELECT 'Air Conditioning' WHERE NOT EXISTS (SELECT 1 FROM estate.features WHERE feature_name ILIKE 'Air Conditioning');
INSERT INTO estate.features (feature_name)
SELECT 'Elevator' WHERE NOT EXISTS (SELECT 1 FROM estate.features WHERE feature_name ILIKE 'Elevator');

INSERT INTO estate.addresses (district_id, country, street, number_of_building, zip_code)
SELECT (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Stare Miasto'), 'Poland', 'Floriańska', '12', '31-021'
WHERE NOT EXISTS (SELECT 1 FROM estate.addresses WHERE street ILIKE 'Floriańska');
INSERT INTO estate.addresses (district_id, country, street, number_of_building, zip_code)
SELECT (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Kazimierz'), 'Poland', 'Józefa', '5', '31-056'
WHERE NOT EXISTS (SELECT 1 FROM estate.addresses WHERE street ILIKE 'Józefa');
INSERT INTO estate.addresses (district_id, country, street, number_of_building, zip_code)
SELECT (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Krowodrza'), 'Poland', 'Królewska', '44', '30-045'
WHERE NOT EXISTS (SELECT 1 FROM estate.addresses WHERE street ILIKE 'Królewska');
INSERT INTO estate.addresses (district_id, country, street, number_of_building, zip_code)
SELECT (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Podgórze'), 'Poland', 'Kalwaryjska', '18', '30-504'
WHERE NOT EXISTS (SELECT 1 FROM estate.addresses WHERE street ILIKE 'Kalwaryjska');
INSERT INTO estate.addresses (district_id, country, street, number_of_building, zip_code)
SELECT (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Nowa Huta'), 'Poland', 'Aleja Róż', '2', '31-953'
WHERE NOT EXISTS (SELECT 1 FROM estate.addresses WHERE street ILIKE 'Aleja Róż');
INSERT INTO estate.addresses (district_id, country, street, number_of_building, zip_code)
SELECT (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Grzegórzki'), 'Poland', 'Mogilska', '120', '31-546'
WHERE NOT EXISTS (SELECT 1 FROM estate.addresses WHERE street ILIKE 'Mogilska');

INSERT INTO estate.agency_expenses (category, amount, expense_date, description)
SELECT 'RENT', 5000.00, CURRENT_DATE - INTERVAL '2 months', 'Office rent - Month 1' WHERE NOT EXISTS (SELECT 1 FROM estate.agency_expenses WHERE description = 'Office rent - Month 1');
INSERT INTO estate.agency_expenses (category, amount, expense_date, description)
SELECT 'MARKETING', 1200.50, CURRENT_DATE - INTERVAL '1 month', 'Facebook Ads Campaign' WHERE NOT EXISTS (SELECT 1 FROM estate.agency_expenses WHERE description = 'Facebook Ads');
INSERT INTO estate.agency_expenses (category, amount, expense_date, description)
SELECT 'UTILITIES', 450.00, CURRENT_DATE - INTERVAL '1 month', 'Electricity and Internet' WHERE NOT EXISTS (SELECT 1 FROM estate.agency_expenses WHERE description = 'Electricity and Internet');
INSERT INTO estate.agency_expenses (category, amount, expense_date, description)
SELECT 'SOFTWARE', 299.99, CURRENT_DATE - INTERVAL '15 days', 'CRM License Renewal' WHERE NOT EXISTS (SELECT 1 FROM estate.agency_expenses WHERE description = 'License Renewal');
INSERT INTO estate.agency_expenses (category, amount, expense_date, description)
SELECT 'RENT', 5000.00, CURRENT_DATE - INTERVAL '5 days', 'Office rent - Month 3' WHERE NOT EXISTS (SELECT 1 FROM estate.agency_expenses WHERE description = 'Office rent - Month 3');
INSERT INTO estate.agency_expenses (category, amount, expense_date, description)
SELECT 'MARKETING', 1500.00, CURRENT_DATE, 'Google Ads' WHERE NOT EXISTS (SELECT 1 FROM estate.agency_expenses WHERE description = 'Google Ads');

INSERT INTO estate.neighborhood_statistics (district_id, recorded_month, avg_price_per_sqm, avg_days_on_market)
SELECT (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Stare Miasto'), date_trunc('month', CURRENT_DATE - INTERVAL '2 months'), 18500.00, 45
WHERE NOT EXISTS (SELECT 1 FROM estate.neighborhood_statistics WHERE district_id = (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Stare Miasto') AND recorded_month = date_trunc('month', CURRENT_DATE - INTERVAL '2 months'));
INSERT INTO estate.neighborhood_statistics (district_id, recorded_month, avg_price_per_sqm, avg_days_on_market)
SELECT (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Kazimierz'), date_trunc('month', CURRENT_DATE - INTERVAL '2 months'), 17200.00, 30
WHERE NOT EXISTS (SELECT 1 FROM estate.neighborhood_statistics WHERE district_id = (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Kazimierz') AND recorded_month = date_trunc('month', CURRENT_DATE - INTERVAL '2 months'));
INSERT INTO estate.neighborhood_statistics (district_id, recorded_month, avg_price_per_sqm, avg_days_on_market)
SELECT (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Krowodrza'), date_trunc('month', CURRENT_DATE - INTERVAL '1 month'), 16000.00, 25
WHERE NOT EXISTS (SELECT 1 FROM estate.neighborhood_statistics WHERE district_id = (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Krowodrza') AND recorded_month = date_trunc('month', CURRENT_DATE - INTERVAL '1 month'));
INSERT INTO estate.neighborhood_statistics (district_id, recorded_month, avg_price_per_sqm, avg_days_on_market)
SELECT (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Podgórze'), date_trunc('month', CURRENT_DATE - INTERVAL '1 month'), 15500.00, 40
WHERE NOT EXISTS (SELECT 1 FROM estate.neighborhood_statistics WHERE district_id = (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Podgórze') AND recorded_month = date_trunc('month', CURRENT_DATE - INTERVAL '1 month'));
INSERT INTO estate.neighborhood_statistics (district_id, recorded_month, avg_price_per_sqm, avg_days_on_market)
SELECT (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Stare Miasto'), date_trunc('month', CURRENT_DATE), 18800.00, 42
WHERE NOT EXISTS (SELECT 1 FROM estate.neighborhood_statistics WHERE district_id = (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Stare Miasto') AND recorded_month = date_trunc('month', CURRENT_DATE));
INSERT INTO estate.neighborhood_statistics (district_id, recorded_month, avg_price_per_sqm, avg_days_on_market)
SELECT (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Nowa Huta'), date_trunc('month', CURRENT_DATE), 12000.00, 60
WHERE NOT EXISTS (SELECT 1 FROM estate.neighborhood_statistics WHERE district_id = (SELECT district_id FROM estate.districts WHERE district_name ILIKE 'Nowa Huta') AND recorded_month = date_trunc('month', CURRENT_DATE));

INSERT INTO estate.employees (address_id, first_name, last_name, role, email, phone_number, is_active)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Floriańska'), 'Jan', 'Kowalski', 'BROKER', 'jan.kowalski@agency.com', '+48111222333', TRUE
WHERE NOT EXISTS (SELECT 1 FROM estate.employees WHERE email ILIKE 'jan.kowalski@agency.com');

INSERT INTO estate.employees (address_id, first_name, last_name, role, email, phone_number, is_active)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Józefa'), 'Anna', 'Nowak', 'AGENT', 'anna.nowak@agency.com', '+48222333444', TRUE
WHERE NOT EXISTS (SELECT 1 FROM estate.employees WHERE email ILIKE 'anna.nowak@agency.com');

INSERT INTO estate.employees (address_id, first_name, last_name, role, email, phone_number, is_active)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Królewska'), 'Piotr', 'Wiśniewski', 'AGENT', 'piotr.w@agency.com', '+48333444555', TRUE
WHERE NOT EXISTS (SELECT 1 FROM estate.employees WHERE email ILIKE 'piotr.w@agency.com');

INSERT INTO estate.employees (address_id, first_name, last_name, role, email, phone_number, is_active)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Kalwaryjska'), 'Maria', 'Wójcik', 'STAFF MEMBER', 'maria.w@agency.com', '+48444555666', FALSE
WHERE NOT EXISTS (SELECT 1 FROM estate.employees WHERE email ILIKE 'maria.w@agency.com');

INSERT INTO estate.employees (address_id, first_name, last_name, role, email, phone_number, is_active)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Aleja Róż'), 'Kamil', 'Kamiński', 'AGENT', 'kamil.k@agency.com', '+48555666777', TRUE
WHERE NOT EXISTS (SELECT 1 FROM estate.employees WHERE email ILIKE 'kamil.k@agency.com');

INSERT INTO estate.employees (address_id, first_name, last_name, role, email, phone_number, is_active)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Mogilska'), 'Zofia', 'Lewandowska', 'OTHER', 'zofia.l@agency.com', '+48666777888', TRUE
WHERE NOT EXISTS (SELECT 1 FROM estate.employees WHERE email ILIKE 'zofia.l@agency.com');

INSERT INTO estate.clients (address_id, first_name, last_name, client_type, email, phone_number)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Mogilska'), 'Michał', 'Zieliński', 'BUYER', 'michal.z@gmail.com', '+48777888999'
WHERE NOT EXISTS (SELECT 1 FROM estate.clients WHERE email ILIKE 'michal.z@gmail.com');
INSERT INTO estate.clients (address_id, first_name, last_name, client_type, email, phone_number)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Aleja Róż'), 'Katarzyna', 'Szymańska', 'SELLER', 'kasia.sz@wp.pl', '+48888999000'
WHERE NOT EXISTS (SELECT 1 FROM estate.clients WHERE email ILIKE 'kasia.sz@wp.pl');
INSERT INTO estate.clients (address_id, first_name, last_name, client_type, email, phone_number)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Kalwaryjska'), 'Tomasz', 'Dąbrowski', 'TENANT', 'tomasz.d@onet.pl', '+48999000111'
WHERE NOT EXISTS (SELECT 1 FROM estate.clients WHERE email ILIKE 'tomasz.d@onet.pl');
INSERT INTO estate.clients (address_id, first_name, last_name, client_type, email, phone_number)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Królewska'), 'Agnieszka', 'Kozłowska', 'LANDLORD', 'aga.k@gmail.com', '+48000111222'
WHERE NOT EXISTS (SELECT 1 FROM estate.clients WHERE email ILIKE 'aga.k@gmail.com');
INSERT INTO estate.clients (address_id, first_name, last_name, client_type, email, phone_number)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Józefa'), 'Marcin', 'Jankowski', 'BUYER', 'marcin.j@interia.pl', '+48123123123'
WHERE NOT EXISTS (SELECT 1 FROM estate.clients WHERE email ILIKE 'marcin.j@interia.pl');
INSERT INTO estate.clients (address_id, first_name, last_name, client_type, email, phone_number)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Floriańska'), 'Ewa', 'Mazur', 'SELLER', 'ewa.mazur@gmail.com', '+48321321321'
WHERE NOT EXISTS (SELECT 1 FROM estate.clients WHERE email ILIKE 'ewa.mazur@gmail.com');


INSERT INTO estate.properties (address_id, offer_type, room_count, current_price, meterage)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Floriańska'), 'SALE', 3, 1200000.00, 65.50
WHERE NOT EXISTS (SELECT 1 FROM estate.properties WHERE address_id = (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Floriańska'));
INSERT INTO estate.properties (address_id, offer_type, room_count, current_price, meterage)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Józefa'), 'RENT', 2, 3500.00, 45.00
WHERE NOT EXISTS (SELECT 1 FROM estate.properties WHERE address_id = (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Józefa'));
INSERT INTO estate.properties (address_id, offer_type, room_count, current_price, meterage)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Królewska'), 'SALE', 4, 1500000.00, 85.00
WHERE NOT EXISTS (SELECT 1 FROM estate.properties WHERE address_id = (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Królewska'));
INSERT INTO estate.properties (address_id, offer_type, room_count, current_price, meterage)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Kalwaryjska'), 'SALE', 2, 850000.00, 50.00
WHERE NOT EXISTS (SELECT 1 FROM estate.properties WHERE address_id = (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Kalwaryjska'));
INSERT INTO estate.properties (address_id, offer_type, room_count, current_price, meterage)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Aleja Róż'), 'RENT', 1, 2200.00, 30.00
WHERE NOT EXISTS (SELECT 1 FROM estate.properties WHERE address_id = (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Aleja Róż'));
INSERT INTO estate.properties (address_id, offer_type, room_count, current_price, meterage)
SELECT (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Mogilska'), 'SALE', 5, 2100000.00, 120.00
WHERE NOT EXISTS (SELECT 1 FROM estate.properties WHERE address_id = (SELECT address_id FROM estate.addresses WHERE street ILIKE 'Mogilska'));

INSERT INTO estate.transactions (client_id, property_id, employee_id, transaction_date, final_price)
SELECT 
    (SELECT client_id FROM estate.clients WHERE email ILIKE 'michal.z@gmail.com'),
    (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Floriańska'),
    (SELECT employee_id FROM estate.employees WHERE email ILIKE 'anna.nowak@agency.com'),
    CURRENT_DATE - INTERVAL '2 months', 1150000.00
WHERE NOT EXISTS (SELECT 1 FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'michal.z@gmail.com') AND property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Floriańska'));

INSERT INTO estate.transactions (client_id, property_id, employee_id, transaction_date, final_price)
SELECT 
    (SELECT client_id FROM estate.clients WHERE email ILIKE 'tomasz.d@onet.pl'),
    (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Józefa'),
    (SELECT employee_id FROM estate.employees WHERE email ILIKE 'piotr.w@agency.com'),
    CURRENT_DATE - INTERVAL '43 days', 3500.00
WHERE NOT EXISTS (SELECT 1 FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'tomasz.d@onet.pl') AND property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Józefa'));

INSERT INTO estate.transactions (client_id, property_id, employee_id, transaction_date, final_price)
SELECT 
    (SELECT client_id FROM estate.clients WHERE email ILIKE 'marcin.j@interia.pl'),
    (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Królewska'),
    (SELECT employee_id FROM estate.employees WHERE email ILIKE 'anna.nowak@agency.com'),
    CURRENT_DATE - INTERVAL '1 month', 1450000.00
WHERE NOT EXISTS (SELECT 1 FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'marcin.j@interia.pl') AND property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Królewska'));

INSERT INTO estate.transactions (client_id, property_id, employee_id, transaction_date, final_price)
SELECT 
    (SELECT client_id FROM estate.clients WHERE email ILIKE 'kasia.sz@wp.pl'),
    (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Kalwaryjska'),
    (SELECT employee_id FROM estate.employees WHERE email ILIKE 'kamil.k@agency.com'),
    CURRENT_DATE - INTERVAL '20 days', 830000.00
WHERE NOT EXISTS (SELECT 1 FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'kasia.sz@wp.pl') AND property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Kalwaryjska'));

INSERT INTO estate.transactions (client_id, property_id, employee_id, transaction_date, final_price)
SELECT 
    (SELECT client_id FROM estate.clients WHERE email ILIKE 'aga.k@gmail.com'),
    (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Aleja Róż'),
    (SELECT employee_id FROM estate.employees WHERE email ILIKE 'piotr.w@agency.com'),
    CURRENT_DATE - INTERVAL '10 days', 2100.00
WHERE NOT EXISTS (SELECT 1 FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'aga.k@gmail.com') AND property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Aleja Róż'));

INSERT INTO estate.transactions (client_id, property_id, employee_id, transaction_date, final_price)
SELECT 
    (SELECT client_id FROM estate.clients WHERE email ILIKE 'ewa.mazur@gmail.com'),
    (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Mogilska'),
    (SELECT employee_id FROM estate.employees WHERE email ILIKE 'anna.nowak@agency.com'),
    CURRENT_DATE, 2050000.00
WHERE NOT EXISTS (SELECT 1 FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'ewa.mazur@gmail.com') AND property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Mogilska'));

INSERT INTO estate.property_features (property_id, feature_id)
SELECT 
    (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Floriańska'),
    (SELECT feature_id FROM estate.features WHERE feature_name ILIKE 'Balcony')
WHERE NOT EXISTS (SELECT 1 FROM estate.property_features WHERE property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Floriańska') AND feature_id = (SELECT feature_id FROM estate.features WHERE feature_name ILIKE 'Balcony'));

INSERT INTO estate.property_features (property_id, feature_id)
SELECT 
    (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Floriańska'),
    (SELECT feature_id FROM estate.features WHERE feature_name ILIKE 'Garden')
WHERE NOT EXISTS (SELECT 1 FROM estate.property_features WHERE property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Floriańska') AND feature_id = (SELECT feature_id FROM estate.features WHERE feature_name ILIKE 'Garden'));

INSERT INTO estate.property_features (property_id, feature_id)
SELECT 
    (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Józefa'),
    (SELECT feature_id FROM estate.features WHERE feature_name ILIKE 'Air Conditioning')
WHERE NOT EXISTS (SELECT 1 FROM estate.property_features WHERE property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Józefa') AND feature_id = (SELECT feature_id FROM estate.features WHERE feature_name ILIKE 'Air Conditioning'));

INSERT INTO estate.property_features (property_id, feature_id)
SELECT 
    (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Królewska'),
    (SELECT feature_id FROM estate.features WHERE feature_name ILIKE '%Parking%')
WHERE NOT EXISTS (SELECT 1 FROM estate.property_features WHERE property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Królewska') AND feature_id = (SELECT feature_id FROM estate.features WHERE feature_name ILIKE '%Parking%'));
INSERT INTO estate.property_features (property_id, feature_id)
SELECT 
    (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Królewska'),
    (SELECT feature_id FROM estate.features WHERE feature_name ILIKE 'Smart Home System')
WHERE NOT EXISTS (SELECT 1 FROM estate.property_features WHERE property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Królewska') AND feature_id = (SELECT feature_id FROM estate.features WHERE feature_name ILIKE 'Smart Home System'));

INSERT INTO estate.property_features (property_id, feature_id)
SELECT 
    (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Mogilska'),
    (SELECT feature_id FROM estate.features WHERE feature_name ILIKE 'Elevator')
WHERE NOT EXISTS (SELECT 1 FROM estate.property_features WHERE property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Mogilska') AND feature_id = (SELECT feature_id FROM estate.features WHERE feature_name ILIKE 'Elevator'));

INSERT INTO estate.property_price_history (property_id, historical_price, effective_date)
SELECT (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Floriańska'), 1250000.00, CURRENT_DATE - INTERVAL '3 months'
WHERE NOT EXISTS (SELECT 1 FROM estate.property_price_history WHERE property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Floriańska') AND historical_price = 1250000.00);

INSERT INTO estate.property_price_history (property_id, historical_price, effective_date)
SELECT (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Floriańska'), 1220000.00, CURRENT_DATE - INTERVAL '2.5 months'
WHERE NOT EXISTS (SELECT 1 FROM estate.property_price_history WHERE property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Floriańska') AND historical_price = 1220000.00);

INSERT INTO estate.property_price_history (property_id, historical_price, effective_date)
SELECT (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Królewska'), 1600000.00, CURRENT_DATE - INTERVAL '2 months'
WHERE NOT EXISTS (SELECT 1 FROM estate.property_price_history WHERE property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Królewska') AND historical_price = 1600000.00);

INSERT INTO estate.property_price_history (property_id, historical_price, effective_date)
SELECT (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Kalwaryjska'), 880000.00, CURRENT_DATE - INTERVAL '1 month'
WHERE NOT EXISTS (SELECT 1 FROM estate.property_price_history WHERE property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Kalwaryjska') AND historical_price = 880000.00);

INSERT INTO estate.property_price_history (property_id, historical_price, effective_date)
SELECT (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Aleja Róż'), 2500.00, CURRENT_DATE - INTERVAL '2 months'
WHERE NOT EXISTS (SELECT 1 FROM estate.property_price_history WHERE property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Aleja Róż') AND historical_price = 2500.00);

INSERT INTO estate.property_price_history (property_id, historical_price, effective_date)
SELECT (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Mogilska'), 2200000.00, CURRENT_DATE - INTERVAL '1.5 months'
WHERE NOT EXISTS (SELECT 1 FROM estate.property_price_history WHERE property_id = (SELECT p.property_id FROM estate.properties p JOIN estate.addresses a ON p.address_id = a.address_id WHERE a.street ILIKE 'Mogilska') AND historical_price = 2200000.00);

INSERT INTO estate.transaction_commissions (transaction_id, fee_type, amount, earned_date)
SELECT 
    (SELECT transaction_id FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'michal.z@gmail.com')), 'SALES_TAX', 25000.00, CURRENT_DATE - INTERVAL '2 months'
WHERE NOT EXISTS (SELECT 1 FROM estate.transaction_commissions WHERE transaction_id = (SELECT transaction_id FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'michal.z@gmail.com')));

INSERT INTO estate.transaction_commissions (transaction_id, fee_type, amount, earned_date)
SELECT 
    (SELECT transaction_id FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'tomasz.d@onet.pl')), 'VAT', 805.00, CURRENT_DATE - INTERVAL '45 days'
WHERE NOT EXISTS (SELECT 1 FROM estate.transaction_commissions WHERE transaction_id = (SELECT transaction_id FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'tomasz.d@onet.pl')));

INSERT INTO estate.transaction_commissions (transaction_id, fee_type, amount, earned_date)
SELECT 
    (SELECT transaction_id FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'marcin.j@interia.pl')), 'OTHER', 1500.00, CURRENT_DATE - INTERVAL '1 month'
WHERE NOT EXISTS (SELECT 1 FROM estate.transaction_commissions WHERE transaction_id = (SELECT transaction_id FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'marcin.j@interia.pl')));

INSERT INTO estate.transaction_commissions (transaction_id, fee_type, amount, earned_date)
SELECT 
    (SELECT transaction_id FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'kasia.sz@wp.pl')), 'SALES_TAX', 18000.00, CURRENT_DATE - INTERVAL '20 days'
WHERE NOT EXISTS (SELECT 1 FROM estate.transaction_commissions WHERE transaction_id = (SELECT transaction_id FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'kasia.sz@wp.pl')));

INSERT INTO estate.transaction_commissions (transaction_id, fee_type, amount, earned_date)
SELECT 
    (SELECT transaction_id FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'aga.k@gmail.com')), 'VAT', 483.00, CURRENT_DATE - INTERVAL '10 days'
WHERE NOT EXISTS (SELECT 1 FROM estate.transaction_commissions WHERE transaction_id = (SELECT transaction_id FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'aga.k@gmail.com')));

INSERT INTO estate.transaction_commissions (transaction_id, fee_type, amount, earned_date)
SELECT 
    (SELECT transaction_id FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'ewa.mazur@gmail.com')), 'SALES_TAX', 45000.00, CURRENT_DATE
WHERE NOT EXISTS (SELECT 1 FROM estate.transaction_commissions WHERE transaction_id = (SELECT transaction_id FROM estate.transactions WHERE client_id = (SELECT client_id FROM estate.clients WHERE email ILIKE 'ewa.mazur@gmail.com')));



/*
****** FUNCTIONS ******
*/

CREATE OR REPLACE FUNCTION estate.update_data(
p_id INT,
p_column_name TEXT,
p_new_value TEXT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN
--verifying input data before performing any operation.
	IF p_id IS NULL THEN
        RAISE EXCEPTION 'Specify the employee id!';
    END IF;

    IF p_column_name IS NULL OR trim(p_column_name) = '' THEN
        RAISE EXCEPTION 'Column name cannot be empty!';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM estate.employees WHERE employee_id = p_id) THEN
        RAISE EXCEPTION 'There is no employee with such ID: %!', p_id;
    END IF;
-- Checking if the column exists in the system catalog, 
-- securing the dynamic EXECUTE query.
    IF NOT EXISTS (
        SELECT 1 
        FROM information_schema.columns 
        WHERE table_schema = 'estate' 
          AND table_name = 'employees' 
          AND column_name = p_column_name
    ) THEN
        RAISE EXCEPTION 'There is no such column "%" in employee table!', p_column_name;
    END IF;
   
    EXECUTE 'UPDATE estate.employees SET ' || p_column_name || ' = $1 WHERE employee_id = $2'
    USING p_new_value, p_id;

	EXCEPTION

    WHEN invalid_text_representation THEN
        RAISE EXCEPTION 'Invalid data type! Value "%" is not valid for column "%"!', p_new_value, p_column_name;
    WHEN others THEN
        RAISE EXCEPTION 'System error: %', SQLERRM;

END;
$$;
SELECT first_name FROM estate.employees WHERE employee_id = 1;
SELECT estate.update_data(1, 'first_name', 'Filip');


/* FUNCTION 2*/

CREATE OR REPLACE FUNCTION estate.add_transaction (
p_client_email TEXT,
p_employee_email TEXT,
p_city TEXT,
p_street TEXT,
p_building_number TEXT,
p_final_price NUMERIC,
p_transaction_date TIMESTAMP DEFAULT current_timestamp
)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    v_client_id INT;
    v_employee_id INT;
    v_address_id INT;
    v_property_id INT;
BEGIN
	SELECT client_id INTO v_client_id FROM estate.clients WHERE email = p_client_email;
IF v_client_id IS NULL THEN
RAISE EXCEPTION 'Client with email % not found!', p_client_email;
    END IF;

	SELECT employee_id INTO v_employee_id FROM estate.employees WHERE email = p_employee_email;
	IF v_employee_id IS NULL THEN
	RAISE EXCEPTION 'Employee with email % not found!', p_employee_email;
	END IF;
	
	SELECT address_id INTO v_address_id FROM estate.addresses a INNER JOIN estate.districts d ON 
	a.district_id = d.district_id WHERE d.city ILIKE p_city AND a.street ILIKE p_street AND a.number_of_building ILIKE p_building_number;
	
	IF v_address_id IS NULL THEN
        RAISE EXCEPTION 'Address: %, % % not found in database!', p_city, p_street, p_building_number;
    END IF;
	
	SELECT property_id INTO v_property_id FROM estate.properties WHERE address_id = v_address_id;
	
	IF v_property_id IS NULL THEN
	RAISE EXCEPTION 'No property registered at address: %, % %!', p_city, p_street, p_building_number;
    END IF;
	
	INSERT INTO estate.transactions (
        client_id, 
        employee_id, 
        property_id, 
        final_price, 
        transaction_date
    ) 
    VALUES (
        v_client_id, 
        v_employee_id, 
        v_property_id, 
        p_final_price, 
        p_transaction_date
    );
	
RETURN 'Transaction added to database!' || p_street || ' ' || p_building_number;

END;
$$;


SELECT email FROM estate.clients LIMIT 1;

--michal.z@gmail.com


SELECT email FROM estate.employees LIMIT 1;
--anna.nowak@agency.com


SELECT d.city, a.street, a.number_of_building 
FROM estate.addresses a
INNER JOIN estate.districts d ON a.district_id = d.district_id
INNER JOIN estate.properties p ON p.address_id = a.address_id
LIMIT 1;

--Kraków Floriańska 12

--correct query
SELECT estate.add_transaction(
    'michal.z@gmail.com',         
    'anna.nowak@agency.com',        
    'Kraków',               
    'Floriańska',                 
    '12',                   
    400000.00               
);

-- ERROR: Client with email 32131 not found!
SELECT estate.add_transaction(
    '32131',         
    'anna.nowak@agency.com',        
    'Kraków',               
    'Floriańska',                 
    '12',                   
    400000.00               
);



CREATE OR REPLACE VIEW estate.last_quarter_analytics AS
SELECT 
    e.first_name || ' ' || e.last_name AS employee_name,
    e.email AS employee_email,
    COUNT(t.final_price) AS total_transactions,
    SUM(t.final_price) AS total_sales_volume,
    ROUND(AVG(t.final_price), 2) AS average_sale_price
FROM estate.transactions t
INNER JOIN estate.employees e ON t.employee_id = e.employee_id
-- Restricting results to the last 3 months
WHERE t.transaction_date >= current_date - INTERVAL '3 months'
GROUP BY 
    e.first_name, 
    e.last_name, 
    e.email;


SELECT * FROM estate.last_quarter_analytics;

/* Adding a role */

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'readonly_group') THEN
        CREATE ROLE readonly_group;
    END IF;

    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'manager') THEN
        CREATE ROLE manager WITH LOGIN PASSWORD '123321!'; 
    END IF;
END
$$;

-- Granting usage privileges on the schema
GRANT USAGE ON SCHEMA estate TO readonly_group;

-- Granting read access to all current tables
GRANT SELECT ON ALL TABLES IN SCHEMA estate TO readonly_group;

-- All new tables will automatically be readable for the readonly_group.
ALTER DEFAULT PRIVILEGES IN SCHEMA estate 
GRANT SELECT ON TABLES TO readonly_group;

-- Assigning the readonly group to the manager user
GRANT readonly_group TO manager;

-- check
SET ROLE manager;

SELECT current_role;

SELECT * FROM estate.employees LIMIT 5;

SELECT * FROM estate.last_quarter_analytics;

--ERROR: permission denied for table employees
DELETE FROM estate.employees WHERE employee_id = 1;

RESET ROLE;

SELECT current_role;

