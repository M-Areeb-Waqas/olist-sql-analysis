-- =============================================================================
-- schema.sql  |  Olist Brazilian E-Commerce  |  PostgreSQL 13+
-- Two layers:
--   staging.*  : raw landing tables, every column TEXT, loaded 1:1 from the CSVs
--   olist.*    : clean, typed, constrained tables used for all analysis
-- Run from the repository root:  psql -d olist_analysis -f sql/schema.sql
-- =============================================================================

DROP SCHEMA IF EXISTS analytics CASCADE;
DROP SCHEMA IF EXISTS olist     CASCADE;
DROP SCHEMA IF EXISTS staging   CASCADE;
CREATE SCHEMA staging;
CREATE SCHEMA olist;
CREATE SCHEMA analytics;

-- -----------------------------------------------------------------------------
-- 1. STAGING LAYER (raw, untouched text; column names follow the CSV headers)
-- -----------------------------------------------------------------------------
CREATE TABLE staging.customers (
    customer_id text, customer_unique_id text,
    customer_zip_code_prefix text, customer_city text, customer_state text
);
CREATE TABLE staging.geolocation (
    geolocation_zip_code_prefix text, geolocation_lat text, geolocation_lng text,
    geolocation_city text, geolocation_state text
);
CREATE TABLE staging.order_items (
    order_id text, order_item_id text, product_id text, seller_id text,
    shipping_limit_date text, price text, freight_value text
);
CREATE TABLE staging.order_payments (
    order_id text, payment_sequential text, payment_type text,
    payment_installments text, payment_value text
);
CREATE TABLE staging.order_reviews (
    review_id text, order_id text, review_score text, review_comment_title text,
    review_comment_message text, review_creation_date text, review_answer_timestamp text
);
CREATE TABLE staging.orders (
    order_id text, customer_id text, order_status text, order_purchase_timestamp text,
    order_approved_at text, order_delivered_carrier_date text,
    order_delivered_customer_date text, order_estimated_delivery_date text
);
CREATE TABLE staging.products (
    product_id text, product_category_name text, product_name_lenght text,
    product_description_lenght text, product_photos_qty text, product_weight_g text,
    product_length_cm text, product_height_cm text, product_width_cm text
);
CREATE TABLE staging.sellers (
    seller_id text, seller_zip_code_prefix text, seller_city text, seller_state text
);
CREATE TABLE staging.category_translation (
    product_category_name text, product_category_name_english text
);

-- -----------------------------------------------------------------------------
-- 2. CLEAN LAYER (typed + constrained). Populated by sql/data_cleaning.sql
-- -----------------------------------------------------------------------------
CREATE TABLE olist.customers (
    customer_id         char(32) PRIMARY KEY,          -- one id PER ORDER
    customer_unique_id  char(32) NOT NULL,             -- the real person
    zip_code_prefix     char(5)  NOT NULL,
    city                text     NOT NULL,
    state               char(2)  NOT NULL
);

CREATE TABLE olist.sellers (
    seller_id        char(32) PRIMARY KEY,
    zip_code_prefix  char(5)  NOT NULL,
    city             text     NOT NULL,
    state            char(2)  NOT NULL
);

CREATE TABLE olist.product_categories (
    category_name_pt  text PRIMARY KEY,
    category_name_en  text NOT NULL
);

CREATE TABLE olist.products (
    product_id          char(32) PRIMARY KEY,
    category_name_pt    text REFERENCES olist.product_categories(category_name_pt),
    category_name_en    text NOT NULL,                 -- 'unknown' when category missing
    name_length         integer,
    description_length  integer,
    photos_qty          integer,
    weight_g            integer,
    length_cm           integer,
    height_cm           integer,
    width_cm            integer
);

CREATE TABLE olist.orders (
    order_id                 char(32) PRIMARY KEY,
    customer_id              char(32) NOT NULL REFERENCES olist.customers(customer_id),
    order_status             text NOT NULL CHECK (order_status IN
        ('created','approved','invoiced','processing','shipped','delivered','unavailable','canceled')),
    purchase_ts              timestamp NOT NULL,
    approved_ts              timestamp,
    delivered_carrier_ts     timestamp,
    delivered_customer_ts    timestamp,
    estimated_delivery_date  date
);

CREATE TABLE olist.order_items (
    order_id         char(32) NOT NULL REFERENCES olist.orders(order_id),
    order_item_id    integer  NOT NULL,
    product_id       char(32) NOT NULL REFERENCES olist.products(product_id),
    seller_id        char(32) NOT NULL REFERENCES olist.sellers(seller_id),
    shipping_limit_ts timestamp,
    price            numeric(10,2) NOT NULL CHECK (price >= 0),
    freight_value    numeric(10,2) NOT NULL CHECK (freight_value >= 0),
    PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE olist.order_payments (
    order_id              char(32) NOT NULL REFERENCES olist.orders(order_id),
    payment_sequential    integer  NOT NULL,
    payment_type          text     NOT NULL,
    installments          integer  NOT NULL,
    payment_value         numeric(10,2) NOT NULL CHECK (payment_value >= 0),
    PRIMARY KEY (order_id, payment_sequential)
);

CREATE TABLE olist.order_reviews (
    review_id         char(32) NOT NULL,
    order_id          char(32) NOT NULL REFERENCES olist.orders(order_id),
    review_score      smallint NOT NULL CHECK (review_score BETWEEN 1 AND 5),
    comment_title     text,
    comment_message   text,
    creation_date     timestamp,
    answer_ts         timestamp,
    PRIMARY KEY (review_id, order_id)
);

-- zip-prefix level geography (the raw file has ~1M rows, many per zip prefix)
CREATE TABLE olist.geolocation (
    zip_code_prefix  char(5) PRIMARY KEY,
    lat              double precision NOT NULL,
    lng              double precision NOT NULL,
    city             text,
    state            char(2)
);

-- Helpful indexes for join-heavy analysis
CREATE INDEX idx_orders_customer   ON olist.orders(customer_id);
CREATE INDEX idx_orders_purchase   ON olist.orders(purchase_ts);
CREATE INDEX idx_items_product     ON olist.order_items(product_id);
CREATE INDEX idx_items_seller      ON olist.order_items(seller_id);
CREATE INDEX idx_customers_unique  ON olist.customers(customer_unique_id);
CREATE INDEX idx_reviews_order     ON olist.order_reviews(order_id);
