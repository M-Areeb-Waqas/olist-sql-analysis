# Business Questions & SQL Answers

Every answer below is taken from the output of the queries in `sql/analysis_queries.sql`
(full outputs: `results/query_results.md` and `results/csv/Qnn.csv`). Money is in Brazilian Real (R$).
Revenue = item prices on revenue orders (see `data_dictionary.md`). "Trend window" = Jan 2017 - Aug 2018.

---
### BQ01 - How big is the business and how healthy are its headline KPIs?  *(Q01, Q05, Q34)*
**Answer.** 99,441 orders from 96,096 unique customers, 3,095 sellers and 32,951 products between 2016-09-04 and 2018-10-17.
Revenue orders generated **R$13,494,400.74** of item revenue (+R$2,241,126.29 freight = **R$15,735,527.03 GMV**) across 98,199 orders;
average order value is **R$137.42**; orders per paying customer is 1.034.
**Meaning.** A mid-size marketplace with strong operations (93.23% on-time delivery, 4.07 average review) but almost no repeat purchasing (see BQ08).

### BQ02 - How fast is revenue growing?  *(Q05, Q19, Q29, Q35)*
**Answer.** Revenue was R$6.11M in 2017 and R$7.34M in 2018 (2018 data runs to Oct but is thin after Aug). Monthly revenue rose from R$120k (Jan 2017) to a first R$1M month in Nov 2017 (R$1,003,862), then plateaued at roughly R$0.85-0.99M per month in 2018. Year-over-year growth falls month by month, from +687.2% (Jan 2018) to +49.4% (Aug 2018). By Aug 2018 the business had accumulated R$13.45M inside the trend window.
**Meaning.** Hyper-growth in 2017 has matured into a plateau; the declining YoY rate is partly a base effect, but month-level revenue has fallen from R$992,872 (May 2018) to R$848,860 (Aug 2018), a 14.5% decline.

### BQ03 - Is there seasonality?  *(Q19, Q30, Q33)*
**Answer.** Yes. November 2017 was the peak: 7,421 orders (+52.1% revenue vs Oct) before falling 26.1% in Dec. The 3-month moving average of orders climbs from 787 (Jan 2017) to about 6,300-7,000 through 2018. `watches_gifts` is the #1 category for Oct-Dec 2017, and `health_beauty` leads Jun-Aug 2018.
**Meaning.** Plan stock, ads and carrier capacity for Black-Friday-driven November demand; gifts dominate the holiday quarter.

### BQ04 - Which categories drive revenue, and how concentrated is it?  *(Q03, Q07, Q11, Q23)*
**Answer.** Top categories: `health_beauty` R$1,255,695.13, `watches_gifts` R$1,198,185.21, `bed_bath_table` R$1,035,964.06 (most units: 11,097), `sports_leisure` R$979,740.92, `computers_accessories` R$904,322.02. **18 of 74 categories generate 80% of revenue**; the top 5 alone are 39.82%. The priciest single items (R$3,999.90 - R$6,735.00) sit in housewares, computers, art and small appliances.
**Meaning.** `watches_gifts` earns almost as much as `health_beauty` with 38% fewer units because its average price is R$200.70 - a high-margin-potential niche.

### BQ05 - Where do customers live?  *(Q06)*
**Answer.** São Paulo (SP) alone is **38.27%** of revenue (R$5.16M, 41,125 orders); SP + RJ (13.43%) + MG (11.66%) = 63.36%. Smaller states have higher basket sizes, e.g. BA R$151.65 and SC R$144.09 vs SP R$125.57.
**Meaning.** Demand is concentrated in the south-east; outside SP, states such as BA have bigger baskets but suffer longer delivery times (BQ10).

### BQ06 - What does a typical order look like?  *(Q15, Q24)*
**Answer.** 29.26% of orders are above the R$137.42 average and they produce **66.78%** of revenue. By tier: orders under R$50 are 29.80% of orders but 6.90% of revenue; R$500+ orders are 3.67% of orders but **24.77%** of revenue.
**Meaning.** Revenue depends on a minority of larger baskets; protecting high-ticket conversion (payment options, delivery reliability) matters more than lifting tiny orders.

### BQ07 - How do customers pay?  *(Q08, Q26)*
**Answer.** Credit card is 78.34% of payment value (average 3.51 installments), boleto 17.92%, vouchers 2.37%, debit card 1.36%. Orders paid in full average R$100.16, but 7-10 installments average **R$301.20** and 11+ average R$323.14.
**Meaning.** Instalments unlock larger purchases; offering interest-free instalments on high-ticket categories is a lever for AOV.

### BQ08 - Are customers loyal?  *(Q18, Q20, Q31, Q34)*
**Answer.** **96.96%** of customers ordered once; only 3.04% (2,887) are repeat buyers and they provide 5.56% of revenue (4.82% + 0.74%). Of 43,034 customers who bought in 2017, only **664 (1.54%)** bought again in 2018. For those who do reorder, the median gap is 28.1 days (mean 80.8), and 31.04% place the second order within one day of the first.
**Meaning.** Olist behaves like a one-shot acquisition engine. Repeat purchase is the biggest untapped growth lever. The same-day second orders suggest split baskets rather than loyalty.

### BQ09 - Who are the most valuable customers?  *(Q16, Q21, Q38)*
**Answer.** 1,985 customers spent more than 5x the average customer; the top spender made one order of R$13,440.00. Segmentation: the two big-spender one-time groups (top spend quartile, 22,027 customers = 23.19%) hold **57.86% of revenue**, while active repeat buyers are only 1.67% of customers. Nearly all top-10 customers have a single order.
**Meaning.** High-value customers are acquired once and not retained; a VIP/follow-up program targeted at the ~11k "recent big-spend newcomers" could convert that value into repeat revenue.

### BQ10 - How fast and reliable is delivery?  *(Q04, Q14, Q22, Q34)*
**Answer.** Average delivery is 12.6 days with 93.23% on-time. Cross-state shipments (63.8% of items) average 15.0 days, 7.81% late and R$23.63 freight vs 7.9 days, 4.45% late and R$13.45 freight for same-state. Slowest states (>=300 orders): AL 24.5 days (21.41% late), PA 23.8, MA 21.6 (17.43% late), SE 21.5, CE 21.3. The worst individual delay was 188 days; seven of the ten worst deliveries were completed on the same date (2017-09-19).
**Meaning.** Logistics performance is geography-dependent; North-East/North states need regional hubs or sellers. The repeating 2017-09-19 date is a pattern worth investigating (batch-cleared stuck parcels).

### BQ11 - Does late delivery hurt satisfaction?  *(Q10, Q25)*
**Answer.** Strongly. On-time/early orders average **4.28** stars with 9.55% negative (1-2 star) reviews; 1-3 days late: 3.28 / 32.41%; 4-7 days late: 2.09 / 68.04%; **8+ days late: 1.69 / 79.49%**. Overall, 57.42% of reviews are 5-star and 15.10% are 1-2 star.
**Meaning.** Late delivery is very strongly associated with bad reviews (association, not proven causation); the negative-review rate climbs from 9.55% (on time) to 32.41%-79.49% (late), so lateness is the single clearest lever on ratings in this data.

### BQ12 - Which categories disappoint customers?  *(Q17)*
**Answer.** Against a marketplace average of 4.10: `office_furniture` **3.48**, products with unknown category 3.84, `bed_bath_table` 3.88, `furniture_living_room` 3.89, `furniture_decor` 3.90, `computers_accessories` 3.94, `telephony` 3.94.
**Meaning.** Furniture-type categories score worst, and they are also the heaviest on freight (BQ14). `bed_bath_table` is a top-3 revenue category with below-average ratings, a high-impact quality fix.

### BQ13 - How dependent is the marketplace on a few sellers?  *(Q09, Q28, Q32)*
**Answer.** The top 10% of sellers (306) generate **67.50%** of revenue and the top 20% generate 82.61%; the bottom 50% generate just 3.24%. The #1 seller (SP) earned R$229,237.63 from 1,131 orders. In some states one seller dominates: a single BA seller is 78.08% of that state's seller revenue and a PE seller 60.60%, versus 2.64% for SP's top seller.
**Meaning.** A power-law supplier base - losing a handful of sellers would move GMV materially, while thousands of long-tail sellers contribute almost nothing.

### BQ14 - Where does freight hurt?  *(Q11, Q14, Q36)*
**Answer.** Freight is 29.5% of item price in `electronics`, 26.1% in `furniture_living_room`, 25.0% in `office_furniture` (average freight R$40.53 per item, the highest in the top-15 revenue categories), 23.7% in `furniture_decor`. Cross-state freight averages R$23.63 vs R$13.45 same-state (+76%).
**Meaning.** Bulky/low-price categories carry shipping costs that may suppress conversion; regional fulfilment centres or seller-side free-shipping thresholds would help.

### BQ15 - How many orders fail?  *(Q02, Q12, Q37)*
**Answer.** 97.02% of orders are delivered; 0.63% canceled and 0.61% unavailable. 603 of the 609 "unavailable" orders (99.01%) never had any item attached, as did 26.24% of canceled orders. Monthly failure rates ranged from 0.29% (Apr 2018) to 3.48% (Feb 2017); Aug 2018 saw 84 cancellations (1.40% failed), the highest cancellation count of the window.
**Meaning.** Failures are mostly stock-outs at checkout, not post-shipping problems. The rising Aug-2018 cancellations deserve follow-up.

### BQ16 - What do different regions and seasons buy?  *(Q27, Q33)*
**Answer.** Top category by state: SP `bed_bath_table` (9.25% of state revenue), RJ `watches_gifts` (10.15%), MG `health_beauty` (10.01%), PR `watches_gifts` (8.84%), RS `bed_bath_table` (8.12%).
**Meaning.** The same top categories appear everywhere, but with different order, so assortment can be broadly shared with light regional tuning.

### BQ17 - Is there a feedback blind spot?  *(Q13)*
**Answer.** In this dataset snapshot every one of the 96,478 delivered orders has at least one review (0.00% unreviewed).
**Meaning.** Satisfaction metrics cover all delivered orders - a strong basis for the delivery/satisfaction conclusions above (potential survey-response bias is not testable from this data).
