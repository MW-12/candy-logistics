-- Candy Logistics – database schema
-- (also drops the tables of earlier versions: road_distances, cost_formulas)
DROP TABLE IF EXISTS orders_scenarios, sales, road_distances, products, zips, factories,
                     cost_formulas, rate_card, zones CASCADE;

CREATE TABLE factories (
    factory     VARCHAR(50) PRIMARY KEY,
    latitude    NUMERIC(9,6) NOT NULL,
    longitude   NUMERIC(9,6) NOT NULL
);

CREATE TABLE products (
    product_id   VARCHAR(20) PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    division     VARCHAR(20) NOT NULL,
    factory      VARCHAR(50) NOT NULL REFERENCES factories(factory),
    unit_price   NUMERIC(10,2) NOT NULL,
    unit_cost    NUMERIC(10,2) NOT NULL
);

CREATE TABLE zips (
    zip       CHAR(5) PRIMARY KEY,
    lat       NUMERIC(9,6) NOT NULL,
    lng       NUMERIC(9,6) NOT NULL,
    city      VARCHAR(100),
    state_id  CHAR(2)
);

-- USPS zones: distance band in miles (upper limit) → zone
CREATE TABLE zones (
    zone       SMALLINT PRIMARY KEY,
    max_miles  INTEGER NOT NULL
);

-- USPS Ground Advantage – Commercial price list (July 12, 2026): billable weight × zone → price
CREATE TABLE rate_card (
    billable_lb  SMALLINT NOT NULL,
    zone         SMALLINT NOT NULL REFERENCES zones(zone),
    price        NUMERIC(6,2) NOT NULL,
    PRIMARY KEY (billable_lb, zone)
);

-- One row per order (order_no = first part of order_id); shipping results per scenario
-- (parcel = order × factory; costs from notebook 03)
CREATE TABLE orders_scenarios (
    order_no            VARCHAR(20) PRIMARY KEY,
    customer_id         INTEGER NOT NULL,
    postal_code         CHAR(5) NOT NULL REFERENCES zips(zip),
    order_date          DATE NOT NULL,
    ship_mode           VARCHAR(20) NOT NULL,
    units               INTEGER NOT NULL,
    sales               NUMERIC(10,2) NOT NULL,
    gross_profit        NUMERIC(10,2) NOT NULL,
    current_parcels     SMALLINT NOT NULL,
    current_miles       NUMERIC(10,2) NOT NULL,
    current_cost        NUMERIC(8,2) NOT NULL,
    realistic_parcels   SMALLINT NOT NULL,
    realistic_miles     NUMERIC(10,2) NOT NULL,
    realistic_cost      NUMERIC(8,2) NOT NULL,
    optimum_parcels     SMALLINT NOT NULL,
    optimum_miles       NUMERIC(10,2) NOT NULL,
    optimum_cost        NUMERIC(8,2) NOT NULL,
    plan_b_az_parcels   SMALLINT NOT NULL,
    plan_b_az_miles     NUMERIC(10,2) NOT NULL,
    plan_b_az_cost      NUMERIC(8,2) NOT NULL,
    plan_b_ga_parcels   SMALLINT NOT NULL,
    plan_b_ga_miles     NUMERIC(10,2) NOT NULL,
    plan_b_ga_cost      NUMERIC(8,2) NOT NULL
);

CREATE TABLE sales (
    row_id          INTEGER PRIMARY KEY,
    order_id        VARCHAR(30) NOT NULL,
    order_no        VARCHAR(20) NOT NULL REFERENCES orders_scenarios(order_no),
    order_date      DATE NOT NULL,
    ship_date       DATE NOT NULL,
    lead_time_days  INTEGER NOT NULL,
    ship_mode       VARCHAR(20) NOT NULL,
    customer_id     INTEGER NOT NULL,
    city            VARCHAR(100),
    state_province  VARCHAR(50),
    postal_code     CHAR(5) NOT NULL REFERENCES zips(zip),
    region          VARCHAR(20),
    product_id      VARCHAR(20) NOT NULL REFERENCES products(product_id),
    sales           NUMERIC(10,2) NOT NULL,
    units           INTEGER NOT NULL,
    gross_profit    NUMERIC(10,2) NOT NULL,
    cost            NUMERIC(10,2) NOT NULL
);
