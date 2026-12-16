# Olist E-Commerce - SQL Business Analysis (PostgreSQL)

A complete SQL portfolio project built on **real data**: ~100k orders placed on the Brazilian marketplace **Olist** (2016-2018).
The project goes from raw CSV files to a typed relational schema, SQL data cleaning, **38 analysis queries**, **17 answered business questions** and a written insights report.

* **Dataset:** *Brazilian E-Commerce Public Dataset by Olist* - Kaggle: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
* **Copy used:** unmodified CSVs from https://github.com/mara/mara-olist-ecommerce-data (the build environment could not reach Kaggle). Provenance, checksums and caveats: [`data/raw/SOURCE.md`](data/raw/SOURCE.md).
* **Stack:** PostgreSQL 13+ (developed and tested on 16), `psql`, optional Python 3 + `psycopg2` for exporting results.

## Headline results (from the actual queries)
| KPI | Value |
|---|---|
| Orders / unique customers / sellers | 99,441 / 96,096 / 3,095 |
| Item revenue (completed orders) | R$13,494,400.74 (GMV R$15,735,527.03) |
| Average order value | R$137.42 |
| On-time delivery / avg review | 93.23% / 4.07 |
| One-time customers | 96.96% |
| Revenue from São Paulo | 38.27% |
| Negative reviews: on-time vs 8+ days late | 9.55% vs 79.49% |

Full story: [`docs/business_insights.md`](docs/business_insights.md).

## Repository structure
```
olist-sql-analysis/
├── README.md
├── data/raw/                     # 9 original CSVs (+ SOURCE.md with provenance and checksums)
├── sql/
│   ├── schema.sql                # staging (raw text) + olist (typed, PK/FK/CHECK) + analytics schemas
│   ├── data_import.sql           # \copy CSVs -> staging
│   ├── data_cleaning.sql         # audit -> clean typed tables -> analytics views -> reconciliation
│   └── analysis_queries.sql      # 38 queries (Q01-Q38), commented with business meaning
├── scripts/
│   ├── run_all.sh                # rebuild everything end-to-end
│   └── run_queries.py            # run every query, export results/csv/Qnn.csv + results/query_results.md
├── results/
│   ├── data_cleaning_log.txt     # audit + reconciliation output
│   ├── query_results.md          # all query outputs (generated from the database)
│   └── csv/Q01.csv ... Q38.csv
└── docs/
    ├── data_dictionary.md
    ├── business_questions.md     # 17 business questions answered with SQL results
    └── business_insights.md      # final insights report and recommendations
```

## How to run
**Prerequisites:** PostgreSQL 13+ with `psql` on your PATH; Python 3 and `pip install psycopg2-binary` (only for `run_queries.py`).

```bash
git clone <your-repo-url> olist-sql-analysis && cd olist-sql-analysis

createdb olist_analysis                 # use your own role/host via PGUSER, PGHOST, PGPORT as needed

# One command (rebuilds everything and regenerates results/):
bash scripts/run_all.sh olist_analysis

# ...or step by step (run from the repository root - \copy uses relative paths):
psql -d olist_analysis -f sql/schema.sql
psql -d olist_analysis -f sql/data_import.sql
psql -d olist_analysis -f sql/data_cleaning.sql
psql -d olist_analysis -f sql/analysis_queries.sql      # prints all 38 result sets
PGDATABASE=olist_analysis python3 scripts/run_queries.py # exports CSV + markdown
```
The import takes well under a minute; the full pipeline runs in about a minute on a laptop.

## Design in one minute
1. **Staging layer** - every CSV lands in `staging.*` as text, exactly as downloaded (nothing can fail on load).
2. **Clean layer** (`olist.*`) - typed columns, primary/foreign keys and CHECK constraints. Data issues found by profiling and fixed in SQL:
   610 products without a category, 2 categories missing from the translation file, reused `review_id`s (key = review_id + order_id),
   775 orders without items, 8 delivered orders without delivery date, 42 geolocation points outside Brazil, ~1M geolocation rows collapsed to 19,010 zip prefixes, misspelled `lenght` columns.
3. **Analytics views** - `analytics.order_summary` (one row per order, pre-aggregated to avoid join fan-out) and `analytics.item_detail`.
4. **Validation** - clean row counts reconcile with staging and total item revenue (R$13,591,643.70) matches across raw, clean and view layers.

## SQL skills demonstrated
SELECT / WHERE / ORDER BY - GROUP BY / HAVING - INNER and LEFT JOIN (incl. anti-join) - scalar, IN/HAVING and correlated EXISTS subqueries - CTEs (multi-step) -
CASE segmentation - window functions (`LAG`, `ROW_NUMBER`, `RANK`, `NTILE`, running totals, moving averages, partitioned shares) -
conditional aggregation (`FILTER`) - ordered-set aggregates (`percentile_cont`, `mode`) - views - constraints and indexing - reconciliation checks.

## Notes
* Money is in Brazilian Real (R$). Revenue = item price (freight reported separately); no cost or margin data exists in the dataset.
* Data licence: see `data/raw/SOURCE.md` (Olist, Creative Commons - non-commercial, attribution). Code in this repo: MIT-style, use freely for learning.
