# Data Source & Provenance

**Dataset:** *Brazilian E-Commerce Public Dataset by Olist* (real, anonymised orders placed at Olist stores in Brazil, 2016-2018).

| | |
|---|---|
| Kaggle page (original publisher) | https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce |
| Files in this repo downloaded from | https://github.com/mara/mara-olist-ecommerce-data  (commit `663660edff1b4cd711a172027081915771628b9f`, 21 Jul 2020) |
| Download method | `git clone --depth 1` of the GitHub repository, files copied unmodified |

## Why a GitHub copy instead of a direct Kaggle download?
The build environment used to create this project could not reach `kaggle.com` (network allow-list). The Mara project
publishes the **unmodified Olist CSV files** on GitHub, so those were used. The files were **not edited** by this project;
all cleaning happens in SQL (`sql/data_cleaning.sql`). Verification performed:

* All 9 file names and column headers match the Kaggle dataset's file list.
* Row counts match the numbers Olist publishes for the Kaggle files for 8 of 9 files
  (orders/customers 99,441; items 112,650; payments 103,886; products 32,951; sellers 3,095; geolocation 1,000,163; category translation 71).
* **Difference:** `olist_order_reviews_dataset.csv` has **100,000** rows here; the current Kaggle version is, to the best of my knowledge, 99,224 rows.
  This copy therefore looks like an earlier snapshot of the review file. It does not affect any revenue figure.
* If you want to use the Kaggle-hosted files instead, download them from the Kaggle page above and overwrite `data/raw/`; every script will run unchanged
  (row counts in the analysis may differ slightly for reviews).

## File checksums (first 16 hex chars of SHA-256) and sizes
| File | Rows | SHA-256 (prefix) |
|---|---|---|
| olist_customers_dataset.csv | 99,441 | 983a422239e1712d |
| olist_geolocation_dataset.csv | 1,000,163 | b514f6fc991b9566 |
| olist_order_items_dataset.csv | 112,650 | 0bc4d068c4fe38cb |
| olist_order_payments_dataset.csv | 103,886 | 4f713964f2815dbb |
| olist_order_reviews_dataset.csv | 100,000 | 0dff69f6fed33a13 |
| olist_orders_dataset.csv | 99,441 | 8df58ef3d2d7e994 |
| olist_products_dataset.csv | 32,951 | 3e6569628a17fbc7 |
| olist_sellers_dataset.csv | 3,095 | 1f643d2b950373b8 |
| product_category_name_translation.csv | 71 | a81f0d1f27b27e72 |

## License / attribution
Olist publishes this dataset on Kaggle under a Creative Commons licence (CC BY-NC-SA 4.0 as shown on the Kaggle page - please confirm on the page).
Use for non-commercial portfolio/learning purposes and credit **Olist** as the data provider. Customer and seller identifiers are anonymised by Olist.
