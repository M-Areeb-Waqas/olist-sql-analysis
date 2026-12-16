-- =============================================================================
-- data_import.sql  |  Loads the ORIGINAL Kaggle/Olist CSVs into staging.*
-- Uses psql's client-side \copy, so run it from the repository root:
--     psql -d olist_analysis -f sql/data_import.sql
-- =============================================================================
\echo Loading raw CSV files into staging schema ...

\copy staging.customers            FROM 'data/raw/olist_customers_dataset.csv'          WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.geolocation          FROM 'data/raw/olist_geolocation_dataset.csv'        WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.orders               FROM 'data/raw/olist_orders_dataset.csv'             WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.order_items          FROM 'data/raw/olist_order_items_dataset.csv'        WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.order_payments       FROM 'data/raw/olist_order_payments_dataset.csv'     WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.order_reviews        FROM 'data/raw/olist_order_reviews_dataset.csv'      WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.products             FROM 'data/raw/olist_products_dataset.csv'           WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.sellers              FROM 'data/raw/olist_sellers_dataset.csv'            WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.category_translation FROM 'data/raw/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

\echo Row counts after import (compare with the CSV row counts in the README):
SELECT 'customers' AS table_name, count(*) AS rows FROM staging.customers
UNION ALL SELECT 'geolocation',          count(*) FROM staging.geolocation
UNION ALL SELECT 'orders',               count(*) FROM staging.orders
UNION ALL SELECT 'order_items',          count(*) FROM staging.order_items
UNION ALL SELECT 'order_payments',       count(*) FROM staging.order_payments
UNION ALL SELECT 'order_reviews',        count(*) FROM staging.order_reviews
UNION ALL SELECT 'products',             count(*) FROM staging.products
UNION ALL SELECT 'sellers',              count(*) FROM staging.sellers
UNION ALL SELECT 'category_translation', count(*) FROM staging.category_translation
ORDER BY 1;
