--create our API tables
CREATE SCHEMA api;

CREATE TABLE IF NOT EXISTS api.products (
	id SERIAL PRIMARY KEY,
	name VARCHAR(36) NOT NULL,
	category VARCHAR(24),
	price MONEY NOT NULL DEFAULT 0.00);

CREATE TABLE IF NOT EXISTS api.units (
	id SERIAL PRIMARY KEY,
	name VARCHAR(12) NOT NULL UNIQUE
	);

-- List of units that we can track stock as.
-- likely, 'case' will be the only thing used.
-- 'unit' is for individual item counts in case
-- we want to count individual items, like furniture.
INSERT INTO api.units (id,name) VALUES
	(1,'case'),
	(2, 'pounds'),
	(3, 'unit');



CREATE TABLE IF NOT EXISTS api.stock (
	product_id int REFERENCES api.products (id), 
	location VARCHAR(20) NOT NULL,
	unit int DEFAULT 1 REFERENCES api.units (id), -- default unit is id 1 which is 'case'
	amount INTEGER NOT NULL,
	date_received DATE NOT NULL DEFAULT CURRENT_DATE,
	date_expired DATE,
	PRIMARY KEY(product_id, location, unit));

-- Create our API roles
CREATE ROLE web_anon NOLOGIN;

GRANT USAGE ON SCHEMA api TO web_anon;
GRANT SELECT ON api.products TO web_anon;
GRANT SELECT ON api.stock TO web_anon;
GRANT SELECT ON api.units TO web_anon;

-- The authenticator role is used by PostgREST. It is not a user login.
CREATE ROLE authenticator NOINHERIT LOGIN PASSWORD 'mysecretpassword';
GRANT web_anon TO authenticator;

-- The trusted user role is for gettin write access to the tables.
CREATE ROLE trusted NOLOGIN;
GRANT trusted TO authenticator;

GRANT USAGE ON SCHEMA api TO trusted;
GRANT ALL ON api.stock TO trusted;
GRANT ALL ON api.products TO trusted;

-- User authentication
CREATE SCHEMA basic_auth;
CREATE TABLE basic_auth.users (
	username TEXT PRIMARY KEY,
	pass TEXT NOT NULL CHECK(length(pass) < 512),
	role NAME NOT NULL CHECK (length(role) <512)
);
