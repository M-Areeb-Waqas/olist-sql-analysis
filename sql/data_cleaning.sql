-- =============================================================================
-- data_cleaning.sql  |  staging.* (raw text)  ->  olist.* (typed, constrained)
-- Run after schema.sql and data_import.sql:
--     psql -d olist_analysis -f sql/data_cleaning.sql
-- Every issue handled below was FOUND by profiling the real data (Part A).
-- =============================================================================
\pset pager off
\echo ==== PART A: DATA-QUALITY AUDIT ON RAW STAGING DATA ====

SELECT issue, affected_rows FROM (
  SELECT 1 AS n, 'Products with missing category'                         AS issue, count(*) AS affected_rows
    FROM staging.products WHERE NULLIF(product_category_name,'') IS NULL
  UNION ALL SELECT 2, 'Products whose category has no English translation', count(*)
    FROM staging.products p
    WHERE NULLIF(product_category_name,'') IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM staging.category_translation t WHERE t.product_category_name = p.product_category_name)
  UNION ALL SELECT 3, 'Products with missing weight/dimensions', count(*)
    FROM staging.products WHERE NULLIF(product_weight_g,'') IS NULL
  UNION ALL SELECT 4, 'review_id values reused across different orders', count(*) - count(DISTINCT review_id)
    FROM staging.order_reviews
  UNION ALL SELECT 5, 'Orders with no order_items (never reached a purchasable state)', count(*)
    FROM staging.orders o WHERE NOT EXISTS (SELECT 1 FROM staging.order_items i WHERE i.order_id = o.order_id)
  UNION ALL SELECT 6, 'Orders with no payment record', count(*)
    FROM staging.orders o WHERE NOT EXISTS (SELECT 1 FROM staging.order_payments p WHERE p.order_id = o.order_id)
  UNION ALL SELECT 7, 'Orders marked delivered but missing customer delivery date', count(*)
    FROM staging.orders WHERE order_status = 'delivered' AND NULLIF(order_delivered_customer_date,'') IS NULL
  UNION ALL SELECT 8, 'Payments with value = 0', count(*)
    FROM staging.order_payments WHERE payment_value::numeric = 0
  UNION ALL SELECT 9, 'Payments with payment_type = not_defined', count(*)
    FROM staging.order_payments WHERE payment_type = 'not_defined'
  UNION ALL SELECT 10, 'Geolocation rows with coordinates outside Brazil', count(*)
    FROM staging.geolocation
    WHERE geolocation_lat::float8 NOT BETWEEN -33.8 AND 5.3 OR geolocation_lng::float8 NOT BETWEEN -73.99 AND -34.7
  UNION ALL SELECT 11, 'Geolocation rows (raw) vs distinct zip prefixes', count(*) - count(DISTINCT geolocation_zip_code_prefix)
    FROM staging.geolocation
) a ORDER BY n;

\echo ==== PART B: BUILD CLEAN TABLES ====
BEGIN;

TRUNCATE olist.order_reviews, olist.order_payments, olist.order_items, olist.orders,
         olist.products, olist.product_categories, olist.sellers, olist.customers, olist.geolocation CASCADE;

-- B1. customers: trim, left-pad zip codes to 5 chars, Title-case city names
INSERT INTO olist.customers
SELECT trim(customer_id), trim(customer_unique_id),
       lpad(trim(customer_zip_code_prefix), 5, '0'),
       initcap(trim(customer_city)), upper(trim(customer_state))
FROM staging.customers;

-- B2. sellers
INSERT INTO olist.sellers
SELECT trim(seller_id), lpad(trim(seller_zip_code_prefix), 5, '0'),
       initcap(trim(seller_city)), upper(trim(seller_state))
FROM staging.sellers;

-- B3. category dimension: official translation file + 2 categories missing from it.
--     (Analyst-added English labels for the two untranslated Portuguese categories.)
INSERT INTO olist.product_categories
SELECT trim(product_category_name), trim(product_category_name_english)
FROM staging.category_translation;
INSERT INTO olist.product_categories VALUES
  ('pc_gamer', 'pc_gamer'),
  ('portateis_cozinha_e_preparadores_de_alimentos', 'portable_kitchen_food_preparers');

-- B4. products: fix the 'lenght' typo in the source headers, cast to integers,
--     label missing categories 'unknown' instead of leaving NULLs in group-bys
INSERT INTO olist.products
SELECT trim(p.product_id),
       NULLIF(trim(p.product_category_name), ''),
       COALESCE(c.category_name_en, 'unknown'),
       NULLIF(p.product_name_lenght, '')::numeric::int,
       NULLIF(p.product_description_lenght, '')::numeric::int,
       NULLIF(p.product_photos_qty, '')::numeric::int,
       NULLIF(p.product_weight_g, '')::numeric::int,
       NULLIF(p.product_length_cm, '')::numeric::int,
       NULLIF(p.product_height_cm, '')::numeric::int,
       NULLIF(p.product_width_cm, '')::numeric::int
FROM staging.products p
LEFT JOIN olist.product_categories c ON c.category_name_pt = NULLIF(trim(p.product_category_name), '');

-- B5. orders: text -> timestamp, empty string -> NULL
INSERT INTO olist.orders
SELECT trim(order_id), trim(customer_id), trim(order_status),
       order_purchase_timestamp::timestamp,
       NULLIF(order_approved_at, '')::timestamp,
       NULLIF(order_delivered_carrier_date, '')::timestamp,
       NULLIF(order_delivered_customer_date, '')::timestamp,
       NULLIF(order_estimated_delivery_date, '')::timestamp::date
FROM staging.orders;

-- B6. order_items
INSERT INTO olist.order_items
SELECT trim(order_id), order_item_id::int, trim(product_id), trim(seller_id),
       NULLIF(shipping_limit_date, '')::timestamp, price::numeric(10,2), freight_value::numeric(10,2)
FROM staging.order_items;

-- B7. order_payments
INSERT INTO olist.order_payments
SELECT trim(order_id), payment_sequential::int, trim(payment_type),
       payment_installments::int, payment_value::numeric(10,2)
FROM staging.order_payments;

-- B8. order_reviews: blank comments -> NULL
INSERT INTO olist.order_reviews
SELECT trim(review_id), trim(order_id), review_score::smallint,
       NULLIF(trim(review_comment_title), ''), NULLIF(trim(review_comment_message), ''),
       NULLIF(review_creation_date, '')::timestamp, NULLIF(review_answer_timestamp, '')::timestamp
FROM staging.order_reviews;

-- B9. geolocation: drop out-of-Brazil points, collapse ~1M rows to one row per zip prefix
INSERT INTO olist.geolocation
SELECT lpad(trim(geolocation_zip_code_prefix), 5, '0'),
       avg(geolocation_lat::float8), avg(geolocation_lng::float8),
       initcap(mode() WITHIN GROUP (ORDER BY trim(geolocation_city))),
       upper(mode() WITHIN GROUP (ORDER BY trim(geolocation_state)))
FROM staging.geolocation
WHERE geolocation_lat::float8 BETWEEN -33.8 AND 5.3
  AND geolocation_lng::float8 BETWEEN -73.99 AND -34.7
GROUP BY lpad(trim(geolocation_zip_code_prefix), 5, '0');

COMMIT;

-- =============================================================================
-- PART C: ANALYTICS VIEWS (business-ready, grain documented)
-- =============================================================================
\echo ==== PART C: ANALYTICS VIEWS ====

-- One row per order. Items and payments are pre-aggregated in separate CTEs
-- so that joining both can never multiply (fan-out) revenue.
CREATE OR REPLACE VIEW analytics.order_summary AS
WITH items AS (
    SELECT order_id,
           count(*)                         AS items_qty,
           count(DISTINCT seller_id)        AS sellers_count,
           sum(price)                       AS items_revenue,
           sum(freight_value)               AS freight_total
    FROM olist.order_items GROUP BY order_id
), pays AS (
    SELECT order_id, sum(payment_value) AS payment_total,
           max(installments) AS max_installments
    FROM olist.order_payments GROUP BY order_id
), rev AS (   -- latest review per order (some orders have >1)
    SELECT DISTINCT ON (order_id) order_id, review_score
    FROM olist.order_reviews
    ORDER BY order_id, creation_date DESC, answer_ts DESC
)
SELECT o.order_id, o.customer_id, c.customer_unique_id, c.state AS customer_state, c.city AS customer_city,
       o.order_status, o.purchase_ts,
       date_trunc('month', o.purchase_ts)::date AS purchase_month,
       extract(year FROM o.purchase_ts)::int    AS purchase_year,
       COALESCE(i.items_qty, 0)        AS items_qty,
       COALESCE(i.items_revenue, 0)    AS items_revenue,
       COALESCE(i.freight_total, 0)    AS freight_total,
       COALESCE(i.items_revenue, 0) + COALESCE(i.freight_total, 0) AS gmv,
       p.payment_total, p.max_installments,
       r.review_score,
       o.delivered_customer_ts, o.estimated_delivery_date,
       CASE WHEN o.delivered_customer_ts IS NOT NULL
            THEN round(extract(epoch FROM (o.delivered_customer_ts - o.purchase_ts)) / 86400.0, 1) END AS delivery_days,
       CASE WHEN o.delivered_customer_ts IS NOT NULL
            THEN o.delivered_customer_ts::date > o.estimated_delivery_date END AS is_late,
       -- Revenue-generating order = has items AND was not canceled / unavailable
       (o.order_status NOT IN ('canceled','unavailable') AND COALESCE(i.items_qty, 0) > 0) AS is_revenue_order
FROM olist.orders o
JOIN olist.customers c ON c.customer_id = o.customer_id
LEFT JOIN items i ON i.order_id = o.order_id
LEFT JOIN pays  p ON p.order_id = o.order_id
LEFT JOIN rev   r ON r.order_id = o.order_id;

-- One row per order item with product / seller attributes attached.
CREATE OR REPLACE VIEW analytics.item_detail AS
SELECT oi.order_id, oi.order_item_id, oi.product_id, oi.seller_id,
       oi.price, oi.freight_value, o.order_status, o.purchase_ts,
       date_trunc('month', o.purchase_ts)::date AS purchase_month,
       (o.order_status NOT IN ('canceled','unavailable')) AS is_revenue_order,
       pr.category_name_en AS category, s.state AS seller_state, s.city AS seller_city
FROM olist.order_items oi
JOIN olist.orders   o  ON o.order_id   = oi.order_id
JOIN olist.products pr ON pr.product_id = oi.product_id
JOIN olist.sellers  s  ON s.seller_id   = oi.seller_id;

-- =============================================================================
-- PART D: POST-CLEANING VALIDATION (clean layer must reconcile with staging)
-- =============================================================================
\echo ==== PART D: RECONCILIATION (staging rows vs clean rows) ====
SELECT t.table_name, t.staging_rows, t.clean_rows,
       CASE WHEN t.staging_rows = t.clean_rows THEN 'OK' ELSE 'DIFF (expected only for geolocation)' END AS status
FROM (
  SELECT 'customers'   AS table_name, (SELECT count(*) FROM staging.customers)       AS staging_rows, (SELECT count(*) FROM olist.customers)       AS clean_rows
  UNION ALL SELECT 'sellers',        (SELECT count(*) FROM staging.sellers),        (SELECT count(*) FROM olist.sellers)
  UNION ALL SELECT 'products',       (SELECT count(*) FROM staging.products),       (SELECT count(*) FROM olist.products)
  UNION ALL SELECT 'orders',         (SELECT count(*) FROM staging.orders),         (SELECT count(*) FROM olist.orders)
  UNION ALL SELECT 'order_items',    (SELECT count(*) FROM staging.order_items),    (SELECT count(*) FROM olist.order_items)
  UNION ALL SELECT 'order_payments', (SELECT count(*) FROM staging.order_payments), (SELECT count(*) FROM olist.order_payments)
  UNION ALL SELECT 'order_reviews',  (SELECT count(*) FROM staging.order_reviews),  (SELECT count(*) FROM olist.order_reviews)
  UNION ALL SELECT 'geolocation (rows -> distinct zip prefixes)', (SELECT count(*) FROM staging.geolocation), (SELECT count(*) FROM olist.geolocation)
) t;

\echo Revenue reconciliation: items price total must equal raw staging total
SELECT (SELECT sum(price) FROM olist.order_items)                      AS clean_items_revenue,
       (SELECT sum(price::numeric) FROM staging.order_items)           AS raw_items_revenue,
       (SELECT sum(items_revenue) FROM analytics.order_summary)        AS view_items_revenue;

ANALYZE;
