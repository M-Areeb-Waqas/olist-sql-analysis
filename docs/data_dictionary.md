# Data Dictionary

Two layers exist in PostgreSQL. **`staging.*`** = raw CSV text (never queried for analysis). **`olist.*`** = cleaned, typed tables.
**`analytics.*`** = business-ready views. Currency is Brazilian Real (R$ / BRL).

## Entity-relationship overview
```
customers 1───< orders >───1 (order_summary view)
orders    1───< order_items >───1 products >───1 product_categories
orders    1───< order_payments
orders    1───< order_reviews
order_items >───1 sellers
customers/sellers ──(zip prefix)──> geolocation
```
`customers.customer_id` is generated **per order**; `customer_unique_id` identifies the real person (use it for any customer-level analysis).

## olist.customers (99,441 rows)
| Column | Type | Description |
|---|---|---|
| customer_id | char(32) PK | Key used by `orders` (one per order) |
| customer_unique_id | char(32) | Real customer identity across orders |
| zip_code_prefix | char(5) | First 5 digits of the zip code (left-padded with zeros) |
| city / state | text / char(2) | Customer city (Title Case) and Brazilian state code |

## olist.sellers (3,095 rows)
| Column | Type | Description |
|---|---|---|
| seller_id | char(32) PK | Seller identifier |
| zip_code_prefix, city, state | char(5), text, char(2) | Seller location |

## olist.product_categories (73 rows)
| Column | Description |
|---|---|
| category_name_pt (PK) | Category name in Portuguese |
| category_name_en | English name. 71 from the official translation file + 2 analyst-added (`pc_gamer`, `portateis_cozinha_e_preparadores_de_alimentos`) |

## olist.products (32,951 rows)
| Column | Type | Description |
|---|---|---|
| product_id | char(32) PK | Product identifier |
| category_name_pt | text, FK | Original category (NULL for 610 products) |
| category_name_en | text | English category; `'unknown'` when category missing |
| name_length, description_length | int | Characters in product name / description (source typo `lenght` fixed) |
| photos_qty | int | Number of product photos |
| weight_g, length_cm, height_cm, width_cm | int | Physical attributes |

## olist.orders (99,441 rows)
| Column | Type | Description |
|---|---|---|
| order_id | char(32) PK | Order identifier |
| customer_id | char(32) FK | Links to `customers` |
| order_status | text | created, approved, invoiced, processing, shipped, delivered, unavailable, canceled |
| purchase_ts | timestamp | When the customer placed the order |
| approved_ts | timestamp | Payment approval time |
| delivered_carrier_ts | timestamp | Handed to logistics partner |
| delivered_customer_ts | timestamp | Delivered to the customer (NULL if not delivered) |
| estimated_delivery_date | date | Delivery date promised at purchase |

## olist.order_items (112,650 rows) - grain: one product line within an order
| Column | Type | Description |
|---|---|---|
| order_id, order_item_id | PK | Order and line number (1,2,3...) |
| product_id, seller_id | FK | Product sold and who sold it |
| shipping_limit_ts | timestamp | Seller's deadline to hand over to the carrier |
| price | numeric(10,2) | Item price (R$) - **this is the revenue measure** |
| freight_value | numeric(10,2) | Shipping charge for the item (R$) |

## olist.order_payments (103,886 rows)
| Column | Description |
|---|---|
| order_id, payment_sequential (PK) | An order can be paid with several methods (sequential = 1,2,...) |
| payment_type | credit_card, boleto, voucher, debit_card, not_defined |
| installments | Number of instalments chosen |
| payment_value | Amount paid with this method (R$) |

## olist.order_reviews (100,000 rows)
| Column | Description |
|---|---|
| review_id, order_id (PK) | `review_id` is reused across orders in the source, so the key is the pair |
| review_score | 1 (worst) - 5 (best) |
| comment_title, comment_message | Free text (Portuguese); blank -> NULL |
| creation_date, answer_ts | Survey sent / answered timestamps |

## olist.geolocation (19,010 rows)
One row per zip prefix, averaged from 1,000,163 raw coordinates (points outside Brazil removed): `zip_code_prefix` (PK), `lat`, `lng`, `city`, `state`.

## analytics.order_summary (view) - grain: one row per order
| Column | Description |
|---|---|
| customer_unique_id, customer_state, customer_city | Buyer identity and location |
| purchase_month / purchase_year | Derived from `purchase_ts` |
| items_qty, items_revenue, freight_total, gmv | Item count, sum of price, sum of freight, price + freight |
| payment_total, max_installments | Aggregated from payments (aggregated before joining, so revenue never double counts) |
| review_score | Latest review for the order (NULL if none) |
| delivery_days | purchase -> customer delivery, in days (NULL if not delivered) |
| is_late | delivered date later than estimated date |
| **is_revenue_order** | TRUE if the order has items and status is not canceled/unavailable |

## analytics.item_detail (view) - grain: one row per order item
Item with `category` (English), `seller_state/seller_city`, `purchase_month`, and `is_revenue_order`.

## Key business definitions
* **Revenue** = SUM(order_items.price) on revenue orders. **GMV** = revenue + freight.
* **AOV (average order value)** = revenue / revenue orders.
* **Repeat customer** = a `customer_unique_id` with 2+ revenue orders.
* **Late** = delivered after the estimated delivery date.
