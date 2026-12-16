-- =============================================================================
-- analysis_queries.sql  |  38 business queries on the Olist Brazilian E-Commerce data
-- Run all:  psql -d olist_analysis -f sql/analysis_queries.sql
-- Or run + export every result to results/:  python scripts/run_queries.py
--
-- DEFINITIONS USED THROUGHOUT
--   Revenue            = SUM(order_items.price)  (freight reported separately)
--   Revenue order      = order has items AND status NOT IN ('canceled','unavailable')
--   GMV                = items revenue + freight
--   Trend window       = Jan-2017 .. Aug-2018 (months outside it hold < 330 orders
--                        each, so they are partial/ramp-up/cut-off data)
--   Late delivery      = delivered date > estimated delivery date
-- Each query block starts with:  -- [Qnn] Title | Topic | Business question id
-- =============================================================================

-- ############################ SECTION 1: SELECT / WHERE / ORDER BY ############################

-- [Q01] Dataset overview | SELECT, scalar subqueries | BQ01
-- Meaning: sizes the business (orders, buyers, sellers, catalogue) and the time period covered.
SELECT (SELECT count(*) FROM olist.orders)                                   AS total_orders,
       (SELECT count(DISTINCT customer_unique_id) FROM olist.customers)      AS unique_customers,
       (SELECT count(*) FROM olist.sellers)                                  AS sellers,
       (SELECT count(*) FROM olist.products)                                 AS products,
       (SELECT count(*) FROM olist.order_items)                              AS order_items,
       (SELECT min(purchase_ts)::date FROM olist.orders)                     AS first_order_date,
       (SELECT max(purchase_ts)::date FROM olist.orders)                     AS last_order_date;

-- [Q02] Order status distribution | GROUP BY + window % | BQ15
-- Meaning: shows how many orders fail to complete; the delivered share is the core fulfilment KPI.
SELECT order_status,
       count(*)                                              AS orders,
       round(100.0 * count(*) / sum(count(*)) OVER (), 2)    AS pct_of_orders
FROM olist.orders
GROUP BY order_status
ORDER BY orders DESC;

-- [Q03] Ten most expensive items sold (price > R$1,000, delivered) | WHERE, ORDER BY, JOIN | BQ04
-- Meaning: identifies the premium end of the catalogue and which categories hold high-ticket products.
SELECT oi.order_id, pr.category_name_en AS category, oi.price, oi.freight_value,
       o.purchase_ts::date AS order_date
FROM olist.order_items oi
JOIN olist.products pr USING (product_id)
JOIN olist.orders   o  USING (order_id)
WHERE oi.price > 1000 AND o.order_status = 'delivered'
ORDER BY oi.price DESC
LIMIT 10;

-- [Q04] Ten most delayed deliveries vs the promised date | WHERE, ORDER BY | BQ10
-- Meaning: surfaces worst-case logistics failures to investigate (carrier, region, seller).
SELECT order_id, customer_state, estimated_delivery_date,
       delivered_customer_ts::date                              AS delivered_on,
       (delivered_customer_ts::date - estimated_delivery_date)  AS days_late,
       review_score
FROM analytics.order_summary
WHERE is_late
ORDER BY days_late DESC
LIMIT 10;

-- ############################ SECTION 2: GROUP BY / HAVING ############################

-- [Q05] Revenue by year | GROUP BY, aggregates | BQ01, BQ02
-- Meaning: yearly orders, buyers, revenue and average order value (AOV). 2016 and 2018 are partial years.
SELECT purchase_year,
       count(*)                                  AS orders,
       count(DISTINCT customer_unique_id)        AS customers,
       round(sum(items_revenue), 2)              AS items_revenue,
       round(sum(freight_total), 2)              AS freight,
       round(sum(items_revenue) / count(*), 2)   AS avg_order_value
FROM analytics.order_summary
WHERE is_revenue_order
GROUP BY purchase_year
ORDER BY purchase_year;

-- [Q06] Top 10 customer states by revenue | GROUP BY + window share | BQ05
-- Meaning: geographic concentration of demand; tells marketing / logistics where to invest.
SELECT customer_state,
       count(*)                                                                 AS orders,
       round(sum(items_revenue), 2)                                             AS revenue,
       round(100.0 * sum(items_revenue) / sum(sum(items_revenue)) OVER (), 2)   AS pct_of_revenue,
       round(avg(items_revenue), 2)                                             AS avg_order_value
FROM analytics.order_summary
WHERE is_revenue_order
GROUP BY customer_state
ORDER BY revenue DESC
LIMIT 10;

-- [Q07] Categories with at least 500 items sold | GROUP BY + HAVING | BQ04
-- Meaning: filters out long-tail noise so category comparisons rest on meaningful volume.
SELECT category,
       count(*)                      AS units_sold,
       round(sum(price), 2)          AS revenue,
       round(avg(price), 2)          AS avg_item_price
FROM analytics.item_detail
WHERE is_revenue_order
GROUP BY category
HAVING count(*) >= 500
ORDER BY revenue DESC
LIMIT 15;

-- [Q08] Payment method mix | GROUP BY + window share | BQ07
-- Meaning: how customers pay; credit-card dominance and boleto usage drive cash-flow and fraud policy.
SELECT payment_type,
       count(*)                                                                    AS payments,
       count(DISTINCT order_id)                                                    AS orders,
       round(sum(payment_value), 2)                                                AS total_value,
       round(100.0 * sum(payment_value) / sum(sum(payment_value)) OVER (), 2)      AS pct_of_value,
       round(avg(installments), 2)                                                 AS avg_installments,
       round(avg(payment_value), 2)                                                AS avg_payment
FROM olist.order_payments
GROUP BY payment_type
ORDER BY total_value DESC;

-- [Q09] Sellers with more than 100 orders | GROUP BY + HAVING | BQ13
-- Meaning: the marketplace's high-volume sellers, i.e. the partners whose performance matters most.
SELECT seller_id, seller_state,
       count(DISTINCT order_id)  AS orders,
       count(*)                  AS items,
       round(sum(price), 2)      AS revenue
FROM analytics.item_detail
WHERE is_revenue_order
GROUP BY seller_id, seller_state
HAVING count(DISTINCT order_id) > 100
ORDER BY revenue DESC
LIMIT 15;

-- [Q10] Review score distribution | GROUP BY + window % | BQ11
-- Meaning: baseline customer satisfaction; the 1-2 star share is the dissatisfaction rate.
SELECT review_score,
       count(*)                                              AS reviews,
       round(100.0 * count(*) / sum(count(*)) OVER (), 2)    AS pct_of_reviews
FROM olist.order_reviews
GROUP BY review_score
ORDER BY review_score DESC;

-- ############################ SECTION 3: INNER JOIN / LEFT JOIN ############################

-- [Q11] Top 15 categories by revenue (3-table INNER JOIN) | INNER JOIN | BQ04
-- Meaning: where the money is made; adds units, order count, average price and freight per item.
SELECT pr.category_name_en                  AS category,
       count(*)                             AS units,
       count(DISTINCT oi.order_id)          AS orders,
       round(sum(oi.price), 2)              AS revenue,
       round(avg(oi.price), 2)              AS avg_price,
       round(avg(oi.freight_value), 2)      AS avg_freight
FROM olist.order_items oi
INNER JOIN olist.products pr ON pr.product_id = oi.product_id
INNER JOIN olist.orders   o  ON o.order_id    = oi.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY pr.category_name_en
ORDER BY revenue DESC
LIMIT 15;

-- [Q12] Orders that never had an item, by status | LEFT JOIN + FILTER | BQ15
-- Meaning: orders without items are phantom demand (never fulfilled); shows which statuses they sit in.
SELECT o.order_status,
       count(*)                                                       AS orders_total,
       count(*) FILTER (WHERE oi.order_id IS NULL)                    AS orders_without_items,
       round(100.0 * count(*) FILTER (WHERE oi.order_id IS NULL) / count(*), 2) AS pct_without_items
FROM olist.orders o
LEFT JOIN (SELECT DISTINCT order_id FROM olist.order_items) oi ON oi.order_id = o.order_id
GROUP BY o.order_status
ORDER BY orders_without_items DESC;

-- [Q13] Delivered orders that received no review | LEFT JOIN anti-pattern | BQ17
-- Meaning: measures the blind spot in feedback; unreviewed orders hide unknown satisfaction.
SELECT count(*)                                                          AS delivered_orders,
       count(*) FILTER (WHERE r.order_id IS NULL)                        AS without_review,
       round(100.0 * count(*) FILTER (WHERE r.order_id IS NULL) / count(*), 2) AS pct_without_review
FROM olist.orders o
LEFT JOIN (SELECT DISTINCT order_id FROM olist.order_reviews) r ON r.order_id = o.order_id
WHERE o.order_status = 'delivered';

-- [Q14] Same-state vs cross-state fulfilment | multi-table INNER JOIN + CASE | BQ10, BQ14
-- Meaning: quantifies the logistics penalty (freight, days, lateness) when seller and buyer are in different states.
SELECT CASE WHEN s.state = c.state THEN 'Same state' ELSE 'Cross-state' END AS shipping_type,
       count(*)                                         AS items,
       round(avg(oi.freight_value), 2)                  AS avg_freight,
       round(avg(os.delivery_days), 1)                  AS avg_delivery_days,
       round(100.0 * avg(os.is_late::int), 2)           AS pct_late
FROM olist.order_items oi
JOIN olist.sellers s              ON s.seller_id = oi.seller_id
JOIN analytics.order_summary os   ON os.order_id = oi.order_id
JOIN olist.customers c            ON c.customer_id = os.customer_id
WHERE os.order_status = 'delivered' AND os.delivery_days IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- ############################ SECTION 4: SUBQUERIES ############################

-- [Q15] Orders above the average order value | scalar subquery | BQ06
-- Meaning: how much of the revenue comes from the minority of larger-than-average baskets.
SELECT round((SELECT avg(items_revenue) FROM analytics.order_summary WHERE is_revenue_order), 2) AS avg_order_value,
       count(*) AS orders_above_avg,
       round(100.0 * count(*) / (SELECT count(*) FROM analytics.order_summary WHERE is_revenue_order), 2)          AS pct_of_orders,
       round(100.0 * sum(items_revenue) / (SELECT sum(items_revenue) FROM analytics.order_summary WHERE is_revenue_order), 2) AS pct_of_revenue
FROM analytics.order_summary
WHERE is_revenue_order
  AND items_revenue > (SELECT avg(items_revenue) FROM analytics.order_summary WHERE is_revenue_order);

-- [Q16] Customers spending more than 5x the average customer | subquery in HAVING | BQ09
-- Meaning: finds the high-value "whales"; the window count shows how many qualify in total.
SELECT customer_unique_id,
       count(*)                       AS orders,
       round(sum(items_revenue), 2)   AS total_spend,
       count(*) OVER ()               AS customers_above_threshold_before_limit
FROM analytics.order_summary
WHERE is_revenue_order
GROUP BY customer_unique_id
HAVING sum(items_revenue) > 5 * (SELECT avg(spend)
                                 FROM (SELECT sum(items_revenue) AS spend
                                       FROM analytics.order_summary
                                       WHERE is_revenue_order GROUP BY customer_unique_id) t)
ORDER BY total_spend DESC
LIMIT 10;

-- [Q17] Categories rated below the marketplace average | subquery in HAVING | BQ12
-- Meaning: product areas that disappoint buyers most; candidates for quality audits or delisting.
SELECT d.category,
       count(*)                            AS reviewed_items,
       round(avg(os.review_score), 2)      AS avg_review_score,
       (SELECT round(avg(review_score), 2) FROM analytics.order_summary
         WHERE review_score IS NOT NULL AND is_revenue_order) AS marketplace_avg
FROM analytics.item_detail d
JOIN analytics.order_summary os ON os.order_id = d.order_id
WHERE d.is_revenue_order AND os.review_score IS NOT NULL
GROUP BY d.category
HAVING count(*) >= 500
   AND avg(os.review_score) < (SELECT avg(review_score) FROM analytics.order_summary
                               WHERE review_score IS NOT NULL AND is_revenue_order)
ORDER BY avg_review_score
LIMIT 10;

-- [Q18] 2017 buyers who bought again in 2018 | correlated EXISTS subquery | BQ08
-- Meaning: year-over-year customer retention for the cohort that existed in 2017.
SELECT count(*) AS customers_buying_in_2017,
       count(*) FILTER (WHERE EXISTS (
            SELECT 1 FROM olist.orders o2
            JOIN olist.customers c2 ON c2.customer_id = o2.customer_id
            WHERE c2.customer_unique_id = u.customer_unique_id
              AND extract(year FROM o2.purchase_ts) = 2018
              AND o2.order_status NOT IN ('canceled', 'unavailable'))) AS also_bought_in_2018,
       round(100.0 * count(*) FILTER (WHERE EXISTS (
            SELECT 1 FROM olist.orders o2
            JOIN olist.customers c2 ON c2.customer_id = o2.customer_id
            WHERE c2.customer_unique_id = u.customer_unique_id
              AND extract(year FROM o2.purchase_ts) = 2018
              AND o2.order_status NOT IN ('canceled', 'unavailable'))) / count(*), 2) AS retention_pct
FROM (SELECT DISTINCT c.customer_unique_id
      FROM olist.orders o JOIN olist.customers c ON c.customer_id = o.customer_id
      WHERE extract(year FROM o.purchase_ts) = 2017
        AND o.order_status NOT IN ('canceled', 'unavailable')) u;

-- ############################ SECTION 5: CTEs ############################

-- [Q19] Monthly revenue with month-over-month growth | CTE + LAG | BQ02, BQ03
-- Meaning: the growth curve and seasonality (watch the November spike).
WITH monthly AS (
    SELECT purchase_month, count(*) AS orders, sum(items_revenue) AS revenue
    FROM analytics.order_summary
    WHERE is_revenue_order
    GROUP BY purchase_month
), growth AS (
    SELECT purchase_month, orders, revenue,
           LAG(revenue) OVER (ORDER BY purchase_month) AS prev_revenue
    FROM monthly
)
SELECT purchase_month, orders, round(revenue, 2) AS revenue,
       round(100.0 * (revenue - prev_revenue) / NULLIF(prev_revenue, 0), 1) AS mom_growth_pct
FROM growth
WHERE purchase_month BETWEEN '2017-02-01' AND '2018-08-01'
ORDER BY purchase_month;

-- [Q20] One-time vs repeat customers | CTE + CASE | BQ08
-- Meaning: the loyalty structure of the customer base and how much revenue repeaters contribute.
WITH cust AS (
    SELECT customer_unique_id, count(*) AS orders, sum(items_revenue) AS spend
    FROM analytics.order_summary
    WHERE is_revenue_order
    GROUP BY customer_unique_id
)
SELECT CASE WHEN orders = 1 THEN '1 order (one-time)'
            WHEN orders = 2 THEN '2 orders'
            ELSE '3+ orders' END                                         AS customer_type,
       count(*)                                                          AS customers,
       round(100.0 * count(*) / sum(count(*)) OVER (), 2)                AS pct_of_customers,
       round(sum(spend), 2)                                              AS revenue,
       round(100.0 * sum(spend) / sum(sum(spend)) OVER (), 2)            AS pct_of_revenue,
       round(avg(spend), 2)                                              AS avg_spend_per_customer
FROM cust
GROUP BY 1
ORDER BY 1;

-- [Q21] RFM-style customer segmentation | multi-step CTE + NTILE + CASE | BQ09
-- Meaning: turns 96k customers into actionable marketing segments (recency quartile, frequency, spend quartile).
WITH cust AS (
    SELECT customer_unique_id,
           max(purchase_ts)               AS last_order_ts,
           count(*)                       AS frequency,
           sum(items_revenue)             AS monetary
    FROM analytics.order_summary
    WHERE is_revenue_order
    GROUP BY customer_unique_id
), scored AS (
    SELECT *,
           NTILE(4) OVER (ORDER BY last_order_ts) AS r_quartile,   -- 4 = most recent
           NTILE(4) OVER (ORDER BY monetary)      AS m_quartile    -- 4 = biggest spenders
    FROM cust
)
SELECT CASE WHEN frequency >= 2 AND r_quartile >= 3 THEN '1) Active repeat buyers'
            WHEN frequency >= 2                      THEN '2) Lapsed repeat buyers'
            WHEN m_quartile = 4 AND r_quartile >= 3  THEN '3) Recent big-spend newcomers'
            WHEN m_quartile = 4                      THEN '4) Dormant big spenders'
            WHEN r_quartile >= 3                     THEN '5) Recent small one-timers'
            ELSE '6) Dormant small one-timers' END   AS segment,
       count(*)                                      AS customers,
       round(100.0 * count(*) / sum(count(*)) OVER (), 2)       AS pct_of_customers,
       round(sum(monetary), 2)                       AS revenue,
       round(100.0 * sum(monetary) / sum(sum(monetary)) OVER (), 2) AS pct_of_revenue,
       round(avg(monetary), 2)                       AS avg_spend
FROM scored
GROUP BY 1
ORDER BY 1;

-- [Q22] Slowest states for delivery | CTE + HAVING | BQ10
-- Meaning: regions where customers wait longest and receive late; basis for carrier or hub decisions.
WITH d AS (
    SELECT customer_state, delivery_days, is_late
    FROM analytics.order_summary
    WHERE order_status = 'delivered' AND delivery_days IS NOT NULL
)
SELECT customer_state,
       count(*)                              AS delivered_orders,
       round(avg(delivery_days), 1)          AS avg_delivery_days,
       round(100.0 * avg(is_late::int), 2)   AS pct_late
FROM d
GROUP BY customer_state
HAVING count(*) >= 300
ORDER BY avg_delivery_days DESC
LIMIT 10;

-- [Q23] Pareto of category revenue | CTE + running-sum window | BQ04
-- Meaning: how concentrated revenue is; also reports how many categories make up 80% of revenue.
WITH cat AS (
    SELECT category, sum(price) AS revenue
    FROM analytics.item_detail
    WHERE is_revenue_order
    GROUP BY category
), ranked AS (
    SELECT category, revenue,
           rank() OVER (ORDER BY revenue DESC)                                   AS rnk,
           sum(revenue) OVER (ORDER BY revenue DESC) / sum(revenue) OVER ()      AS cum_share
    FROM cat
)
SELECT rnk AS rank, category, round(revenue, 2) AS revenue,
       round(100 * cum_share, 2)                                   AS cumulative_pct,
       (SELECT min(rnk) FROM ranked WHERE cum_share >= 0.8)        AS categories_needed_for_80pct,
       (SELECT count(*) FROM ranked)                               AS total_categories
FROM ranked
WHERE rnk <= 15
ORDER BY rnk;

-- ############################ SECTION 6: CASE STATEMENTS ############################

-- [Q24] Order value tiers | CASE + window share | BQ06
-- Meaning: basket-size distribution; shows whether volume or value comes from small or large orders.
SELECT CASE WHEN items_revenue < 50  THEN '1) Under R$50'
            WHEN items_revenue < 150 THEN '2) R$50 - 149.99'
            WHEN items_revenue < 500 THEN '3) R$150 - 499.99'
            ELSE '4) R$500+' END                                              AS order_value_tier,
       count(*)                                                               AS orders,
       round(100.0 * count(*) / sum(count(*)) OVER (), 2)                     AS pct_of_orders,
       round(sum(items_revenue), 2)                                           AS revenue,
       round(100.0 * sum(items_revenue) / sum(sum(items_revenue)) OVER (), 2) AS pct_of_revenue
FROM analytics.order_summary
WHERE is_revenue_order
GROUP BY 1
ORDER BY 1;

-- [Q25] Delivery timeliness vs customer satisfaction | CTE + CASE | BQ11
-- Meaning: the commercial cost of late delivery, measured in review scores and negative-review rate.
WITH t AS (
    SELECT order_id, review_score,
           (delivered_customer_ts::date - estimated_delivery_date) AS days_vs_estimate
    FROM analytics.order_summary
    WHERE order_status = 'delivered' AND delivered_customer_ts IS NOT NULL AND review_score IS NOT NULL
)
SELECT CASE WHEN days_vs_estimate <= 0 THEN '1) On time or early'
            WHEN days_vs_estimate <= 3 THEN '2) 1-3 days late'
            WHEN days_vs_estimate <= 7 THEN '3) 4-7 days late'
            ELSE '4) 8+ days late' END                       AS delivery_timeliness,
       count(*)                                              AS orders,
       round(avg(review_score), 2)                           AS avg_review_score,
       round(100.0 * avg((review_score <= 2)::int), 2)       AS pct_negative_reviews
FROM t
GROUP BY 1
ORDER BY 1;

-- [Q26] Order value by installment plan | CASE | BQ07
-- Meaning: whether credit (installments) enables larger baskets.
SELECT CASE WHEN max_installments <= 1  THEN '1) Pay in full (1x)'
            WHEN max_installments <= 6  THEN '2) 2-6 installments'
            WHEN max_installments <= 10 THEN '3) 7-10 installments'
            ELSE '4) 11+ installments' END     AS installment_plan,
       count(*)                                AS orders,
       round(avg(items_revenue), 2)            AS avg_order_value,
       round(sum(items_revenue), 2)            AS revenue
FROM analytics.order_summary
WHERE is_revenue_order AND max_installments IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- ############################ SECTION 7: WINDOW FUNCTIONS & RANKING ############################

-- [Q27] Top 3 categories inside each of the top 5 states | ROW_NUMBER partitioned | BQ16
-- Meaning: regional product preferences; supports localised merchandising.
WITH top_states AS (
    SELECT customer_state
    FROM analytics.order_summary
    WHERE is_revenue_order
    GROUP BY customer_state
    ORDER BY sum(items_revenue) DESC
    LIMIT 5
), cat_state AS (
    SELECT os.customer_state, d.category, sum(d.price) AS revenue
    FROM analytics.item_detail d
    JOIN analytics.order_summary os ON os.order_id = d.order_id
    WHERE d.is_revenue_order AND os.customer_state IN (SELECT customer_state FROM top_states)
    GROUP BY os.customer_state, d.category
), r AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY customer_state ORDER BY revenue DESC) AS rn,
           round(100.0 * revenue / sum(revenue) OVER (PARTITION BY customer_state), 2) AS pct_of_state_revenue
    FROM cat_state
)
SELECT customer_state, rn AS rank_in_state, category, round(revenue, 2) AS revenue, pct_of_state_revenue
FROM r
WHERE rn <= 3
ORDER BY customer_state, rn;

-- [Q28] Number-one seller in each seller state | RANK partitioned | BQ13
-- Meaning: reveals dependency on single sellers inside each state's supply base.
WITH s AS (
    SELECT seller_state, seller_id, sum(price) AS revenue, count(DISTINCT order_id) AS orders
    FROM analytics.item_detail
    WHERE is_revenue_order
    GROUP BY seller_state, seller_id
), r AS (
    SELECT *, RANK() OVER (PARTITION BY seller_state ORDER BY revenue DESC)                  AS rk,
              sum(revenue) OVER (PARTITION BY seller_state)                                   AS state_revenue,
              round(100.0 * revenue / sum(revenue) OVER (PARTITION BY seller_state), 2)      AS pct_of_state_revenue
    FROM s
)
SELECT seller_state, seller_id, orders, round(revenue, 2) AS revenue, pct_of_state_revenue
FROM r
WHERE rk = 1
ORDER BY state_revenue DESC
LIMIT 10;

-- [Q29] Cumulative revenue by month | running total window | BQ02
-- Meaning: how quickly the business accumulated revenue over the 20-month trend window.
WITH m AS (
    SELECT purchase_month, sum(items_revenue) AS revenue
    FROM analytics.order_summary
    WHERE is_revenue_order AND purchase_month BETWEEN '2017-01-01' AND '2018-08-01'
    GROUP BY purchase_month
)
SELECT purchase_month,
       round(revenue, 2)                                                       AS revenue,
       round(sum(revenue) OVER (ORDER BY purchase_month), 2)                   AS cumulative_revenue,
       round(100.0 * sum(revenue) OVER (ORDER BY purchase_month) / sum(revenue) OVER (), 1) AS cumulative_pct
FROM m
ORDER BY purchase_month;

-- [Q30] 3-month moving average of orders | moving-frame window | BQ03
-- Meaning: smooths one-off spikes (e.g. Black Friday) to reveal the underlying demand trend.
WITH m AS (
    SELECT purchase_month, count(*) AS orders
    FROM analytics.order_summary
    WHERE is_revenue_order AND purchase_month BETWEEN '2017-01-01' AND '2018-08-01'
    GROUP BY purchase_month
)
SELECT purchase_month, orders,
       round(avg(orders) OVER (ORDER BY purchase_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 0) AS orders_3m_moving_avg
FROM m
ORDER BY purchase_month;

-- [Q31] Days between a customer's 1st and 2nd order | ROW_NUMBER + LAG | BQ08
-- Meaning: the retention window; tells CRM when a win-back campaign must fire.
WITH o AS (
    SELECT customer_unique_id, purchase_ts,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY purchase_ts) AS n,
           LAG(purchase_ts) OVER (PARTITION BY customer_unique_id ORDER BY purchase_ts) AS prev_ts
    FROM analytics.order_summary
    WHERE is_revenue_order
)
SELECT count(*)                                                                       AS customers_with_2nd_order,
       round(avg(extract(epoch FROM purchase_ts - prev_ts) / 86400)::numeric, 1)      AS avg_days_to_2nd_order,
       round((percentile_cont(0.5) WITHIN GROUP
              (ORDER BY extract(epoch FROM purchase_ts - prev_ts) / 86400))::numeric, 1) AS median_days_to_2nd_order,
       round(100.0 * avg(((purchase_ts - prev_ts) <= interval '1 day')::int), 2)      AS pct_second_order_within_1_day,
       round(100.0 * avg(((purchase_ts - prev_ts) <= interval '90 days')::int), 2)    AS pct_second_order_within_90_days
FROM o
WHERE n = 2;

-- [Q32] Seller revenue deciles | NTILE | BQ13
-- Meaning: supplier concentration risk - what share of GMV rests on the top 10% of sellers.
WITH s AS (
    SELECT seller_id, sum(price) AS revenue
    FROM analytics.item_detail
    WHERE is_revenue_order
    GROUP BY seller_id
), d AS (
    SELECT *, NTILE(10) OVER (ORDER BY revenue DESC) AS decile FROM s
)
SELECT decile, count(*) AS sellers, round(sum(revenue), 2) AS revenue,
       round(100.0 * sum(revenue) / sum(sum(revenue)) OVER (), 2) AS pct_of_revenue,
       round(avg(revenue), 2) AS avg_revenue_per_seller
FROM d
GROUP BY decile
ORDER BY decile;

-- [Q33] Best-selling category in every month | RANK partitioned by month | BQ03, BQ16
-- Meaning: seasonal product mix shifts - what to stock before each peak.
WITH m AS (
    SELECT purchase_month, category, sum(price) AS revenue
    FROM analytics.item_detail
    WHERE is_revenue_order AND purchase_month BETWEEN '2017-01-01' AND '2018-08-01'
    GROUP BY purchase_month, category
), r AS (
    SELECT *, RANK() OVER (PARTITION BY purchase_month ORDER BY revenue DESC) AS rk,
           round(100.0 * revenue / sum(revenue) OVER (PARTITION BY purchase_month), 1) AS pct_of_month
    FROM m
)
SELECT purchase_month, category AS top_category, round(revenue, 2) AS revenue, pct_of_month
FROM r
WHERE rk = 1
ORDER BY purchase_month;

-- ############################ SECTION 8: BUSINESS KPIs ############################

-- [Q34] Executive KPI scorecard | CTE + scalar subqueries | BQ01
-- Meaning: one-row health check of revenue, customers, fulfilment and satisfaction.
WITH v AS (SELECT * FROM analytics.order_summary WHERE is_revenue_order),
     cust AS (SELECT customer_unique_id, count(*) AS n FROM v GROUP BY customer_unique_id)
SELECT round(sum(items_revenue), 2)                                              AS items_revenue_brl,
       round(sum(freight_total), 2)                                              AS freight_brl,
       round(sum(gmv), 2)                                                        AS gmv_brl,
       count(*)                                                                  AS revenue_orders,
       round(avg(items_revenue), 2)                                              AS avg_order_value_brl,
       (SELECT count(*) FROM cust)                                               AS paying_customers,
       round(count(*)::numeric / (SELECT count(*) FROM cust), 3)                 AS orders_per_customer,
       round(100.0 * (SELECT count(*) FILTER (WHERE n > 1) FROM cust) / (SELECT count(*) FROM cust), 2) AS repeat_customer_rate_pct,
       (SELECT round(avg(delivery_days), 1) FROM analytics.order_summary
         WHERE order_status = 'delivered' AND delivery_days IS NOT NULL)         AS avg_delivery_days,
       (SELECT round(100.0 * avg((NOT is_late)::int), 2) FROM analytics.order_summary
         WHERE order_status = 'delivered' AND is_late IS NOT NULL)               AS on_time_delivery_pct,
       (SELECT round(avg(review_score), 2) FROM analytics.order_summary
         WHERE review_score IS NOT NULL)                                         AS avg_review_score,
       (SELECT round(100.0 * count(*) FILTER (WHERE order_status = 'canceled') / count(*), 2)
          FROM olist.orders)                                                     AS cancellation_rate_pct
FROM v;

-- [Q35] Year-over-year growth, Jan-Aug 2018 vs Jan-Aug 2017 | self-join on CTE | BQ02
-- Meaning: like-for-like growth with seasonality removed.
WITH m AS (
    SELECT purchase_month, sum(items_revenue) AS revenue, count(*) AS orders
    FROM analytics.order_summary
    WHERE is_revenue_order
    GROUP BY purchase_month
)
SELECT cur.purchase_month,
       round(cur.revenue, 2)  AS revenue,
       round(prev.revenue, 2) AS revenue_same_month_prior_year,
       round(100.0 * (cur.revenue - prev.revenue) / prev.revenue, 1) AS yoy_growth_pct
FROM m cur
LEFT JOIN m prev ON prev.purchase_month = (cur.purchase_month - interval '12 months')::date
WHERE cur.purchase_month BETWEEN '2018-01-01' AND '2018-08-01'
ORDER BY cur.purchase_month;

-- [Q36] Freight burden by category | GROUP BY + HAVING | BQ14
-- Meaning: categories where shipping eats the largest share of item price - a conversion and margin risk.
SELECT category,
       count(*)                                         AS units,
       round(sum(price), 2)                             AS revenue,
       round(sum(freight_value), 2)                     AS freight,
       round(100.0 * sum(freight_value) / sum(price), 1) AS freight_pct_of_price
FROM analytics.item_detail
WHERE is_revenue_order
GROUP BY category
HAVING count(*) >= 500
ORDER BY freight_pct_of_price DESC
LIMIT 10;

-- [Q37] Failed-order rate by month (canceled + unavailable) | conditional aggregation | BQ15
-- Meaning: operational reliability trend; spikes point to stock-outs or fulfilment breakdowns.
SELECT date_trunc('month', purchase_ts)::date AS purchase_month,
       count(*)                                                       AS orders,
       count(*) FILTER (WHERE order_status = 'canceled')              AS canceled,
       count(*) FILTER (WHERE order_status = 'unavailable')           AS unavailable,
       round(100.0 * count(*) FILTER (WHERE order_status IN ('canceled', 'unavailable')) / count(*), 2) AS failed_pct
FROM olist.orders
WHERE purchase_ts >= '2017-01-01' AND purchase_ts < '2018-09-01'
GROUP BY 1
ORDER BY 1;

-- [Q38] Top 10 customers by lifetime spend | GROUP BY + mode() | BQ09
-- Meaning: the named VIP list for retention programmes.
SELECT customer_unique_id,
       count(*)                                          AS orders,
       round(sum(items_revenue), 2)                      AS total_spend,
       min(purchase_ts)::date                            AS first_order,
       max(purchase_ts)::date                            AS last_order,
       mode() WITHIN GROUP (ORDER BY customer_state)     AS state
FROM analytics.order_summary
WHERE is_revenue_order
GROUP BY customer_unique_id
ORDER BY total_spend DESC
LIMIT 10;
