# Business Insights Report - Olist Brazilian E-Commerce (2016-2018)

*Prepared from SQL results on the real Olist dataset. Every number is traceable to a query (Qnn) in `sql/analysis_queries.sql`
and its output in `results/query_results.md`. Currency: R$ (BRL). Revenue = item prices on completed, non-canceled orders.*

## 1. Executive summary
Olist is a marketplace that grew very quickly through 2017 and then flattened. It earned **R$13.49M item revenue / R$15.74M GMV** from
**98,199 revenue orders** and 94,983 paying customers (Q34). Fulfilment is generally good (97.02% of orders delivered, 93.23% on time, 4.07 average review)
but three structural weaknesses stand out:

1. **Almost no repeat business** - 96.96% of customers buy once; only 1.54% of 2017 buyers returned in 2018 (Q20, Q18).
2. **Late delivery destroys satisfaction** - negative reviews jump from 9.55% (on time) to 79.49% (8+ days late) (Q25).
3. **Revenue is concentrated** in a few states (SP 38.27%), categories (18 of 74 = 80%) and sellers (top 10% = 67.50%) (Q06, Q23, Q32).

## 2. Key findings

### 2.1 Growth has plateaued (Q05, Q19, Q29, Q35)
* Revenue: R$6.11M (2017) vs R$7.34M (2018, to October).
* Monthly revenue crossed R$1M once (Nov 2017: R$1,003,862) and has run at R$0.85M-0.99M since Jan 2018; it slipped from R$992,872 in May 2018 to R$848,860 in Aug 2018 (-14.5%).
* YoY growth decays every month: +687.2% (Jan 2018) -> +97.3% (May) -> +49.4% (Aug) - partly a base effect, but the monthly level is no longer rising.

### 2.2 Seasonality is real (Q19, Q30, Q33)
November 2017 had 7,421 orders versus 4,547 in October (+63%); revenue rose 52.1% in the month and fell 26.1% in December. Gift-type products (`watches_gifts`) top the Oct-Dec ranking.

### 2.3 Customers buy once (Q18, Q20, Q21, Q31)
* 92,096 of 94,983 customers (96.96%) ordered once and provide 94.44% of revenue.
* Repeat customers spend more each (avg R$245.55 for 2 orders; R$421.63 for 3+ vs R$138.38 for one-time) but are only 3.04% of the base.
* Median time to a second order is 28.1 days; 68.27% of second orders happen within 90 days, so the **retention window is short**.
* The top-quartile one-time spenders (22,027 customers) hold 57.86% of revenue - the largest un-retained pool.

### 2.4 Delivery is the satisfaction lever (Q14, Q22, Q25)
| Delivery vs promised date | Orders | Avg review | Negative reviews |
|---|---|---|---|
| On time or early | 89,936 | 4.28 | 9.55% |
| 1-3 days late | 1,870 | 3.28 | 32.41% |
| 4-7 days late | 1,802 | 2.09 | 68.04% |
| 8+ days late | 2,862 | 1.69 | 79.49% |

Cross-state orders (63.8% of items) take 15.0 days vs 7.9 for same-state and cost R$23.63 vs R$13.45 in freight. North/North-East states are slowest:
Alagoas 24.5 days (21.41% late), Pará 23.8, Maranhão 21.6 (17.43% late).

### 2.5 Revenue concentration (Q06, Q09, Q23, Q28, Q32)
* **Geography:** SP 38.27%, RJ 13.43%, MG 11.66% (63.36% combined).
* **Products:** `health_beauty`, `watches_gifts` and `bed_bath_table` lead; `watches_gifts` has the highest average item price among leaders (R$200.70).
* **Sellers:** top decile 67.50% of revenue, bottom half 3.24%. One Bahia seller makes up 78.08% of its state's seller revenue.

### 2.6 Big baskets matter; instalments enable them (Q15, Q24, Q26)
Orders over R$500 are 3.67% of orders but 24.77% of revenue. Orders paid in 7-10 instalments average R$301.20 vs R$100.16 paid in full.

### 2.7 Category quality and freight problems overlap (Q11, Q17, Q36)
`office_furniture` has the lowest rating among large categories (3.48 vs 4.10 average) and the highest freight cost per item among the top-15 revenue categories (R$40.53, 25.0% of price).
`bed_bath_table` is #3 in revenue yet rated 3.88. Electronics carry the heaviest freight burden (29.5% of price).

### 2.8 Order failures are small but traceable (Q02, Q12, Q37)
0.63% of orders are canceled and 0.61% unavailable; 603 of 609 unavailable orders had no item at all. Failure rates fell through early 2018 (0.29% in April) but cancellations rose again to 84 in August 2018 (1.40% failure rate).

## 3. Recommendations (each linked to evidence)
| # | Recommendation | Evidence | Expected effect |
|---|---|---|---|
| 1 | Launch a **post-purchase retention program** (day 7-30 email/voucher, VIP follow-up for first orders above ~R$300) | Q18, Q20, Q21, Q31 | Even a small lift on 92k one-time buyers is large; the 28-day median is the timing target |
| 2 | **Prevent late deliveries**: tighter estimated dates, proactive delay notifications, carrier SLAs on the North/North-East lanes | Q22, Q25 | Late orders carry 32%-79% negative reviews vs 9.55% |
| 3 | **Regional fulfilment / local seller recruitment** in BA, PE, CE, PA, MA, AL | Q14, Q22, Q28 | Shorter delivery, lower freight (+76% cross-state) |
| 4 | **Seller quality programme**: key-account management for the top decile, onboarding or pruning for the long tail | Q32, Q28 | Reduces dependence on a handful of sellers |
| 5 | **Audit furniture categories** (carrier choice, packaging, size classes, free-shipping thresholds) | Q17, Q36, Q11 | Fix the lowest ratings and highest freight burden |
| 6 | **Instalment promotions** on high-ticket categories | Q24, Q26 | Larger baskets (R$301+ with 7-10 instalments) |
| 7 | Prepare **November peak capacity** (stock, carriers, support) | Q19, Q30 | Avoid delays when volume jumps ~63% in a month |
| 8 | Investigate the **Aug-2018 cancellation rise** and the missing-category product records (610 products) | Q37, Q17, data audit | Protect conversion and improve reporting |

## 4. Data limitations (read before using these numbers)
* **Snapshot & window:** orders run 2016-09 to 2018-10; 2016 and late-2018 months are sparse, so trends use Jan 2017 - Aug 2018.
* **Revenue, not profit:** the data holds prices and freight only - no costs, margins or marketing spend.
* **Customer identity:** a person is identified by `customer_unique_id`. The 1.54% retention and 3.04% repeat rate are measured inside a 2-year window.
* **Correlation:** the delivery/review link is strong but observational; product quality and other factors are not controlled for.
* **Data source:** files come from a GitHub mirror of the Olist/Kaggle data (see `data/raw/SOURCE.md`); the review file has 100,000 rows vs about 99,224 in the current Kaggle version.
* **Analyst decisions:** two untranslated categories were given English labels, 610 products without category are labeled `unknown`, and geolocation points outside Brazil were dropped (see `sql/data_cleaning.sql`).
