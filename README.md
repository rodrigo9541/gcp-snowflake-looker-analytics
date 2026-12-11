# GCP + Snowflake + Looker Analytics

![CI](https://github.com/rodrigo9541/gcp-snowflake-looker-analytics/actions/workflows/ci.yml/badge.svg)
![GCP](https://img.shields.io/badge/GCP-GCS-4285F4?logo=googlecloud&logoColor=white)
![Snowflake](https://img.shields.io/badge/Snowflake-Snowpipe-29B5E8?logo=snowflake&logoColor=white)
![Looker](https://img.shields.io/badge/Looker-LookML-5F43E9?logo=looker&logoColor=white)
![dbt-style SQL](https://img.shields.io/badge/SQL-staging%20%E2%86%92%20marts-003545)
![DuckDB tested](https://img.shields.io/badge/tested%20on-DuckDB-FFF000)

An analytics pipeline that lands order events in **Google Cloud Storage**, auto-ingests them into **Snowflake** with **Snowpipe**, transforms them with **staging -> marts SQL models**, and serves them to business users through a **Looker (LookML)** model. The SQL models are tested on every push by running the *exact same files* against **DuckDB** with seed data.

## Architecture

```mermaid
flowchart LR
    app[Order service] -->|JSON files| gcs[(GCS bucket<br/>orders-landing)]
    gcs -->|Snowpipe auto-ingest| raw[raw_orders]
    subgraph Snowflake
        raw --> stg[stg_orders<br/>typed + cleaned view]
        stg --> fct[fct_daily_sales]
        stg --> dim[dim_customers]
    end
    fct --> looker[Looker / LookML]
    dim --> looker
    looker --> biz[Business users]
```

## What's here

| Area | File(s) | What it does |
|---|---|---|
| Ingestion | `snowflake/snowpipe_setup.sql` | Storage integration, external stage on GCS, landing table and auto-ingest pipe |
| Staging | `sql/staging/stg_orders.sql` | Trim/upper, `try_cast` types, drop null keys |
| Marts | `sql/marts/fct_daily_sales.sql`, `dim_customers.sql` | Revenue by day/country in USD; per-customer lifetime metrics |
| Runner | `load/run_models.py` | Wraps each model as a view and runs them in order (Snowflake, or `--duckdb` locally) |
| BI | `looker/*.lkml` | Looker model + view with dimensions and USD-formatted measures |
| Tests | `tests/test_models.py` | Runs the real `.sql` files on DuckDB seed data and asserts the numbers |

## Why this is built the way it is

- **The SQL you test is the SQL you ship.** `tests/` reads the files in `sql/` and executes them in DuckDB; there are no copies to drift. Standard SQL (`try_cast`, `coalesce`, window-free aggregates) keeps them valid on both engines.
- **FX conversion lives in one place.** Orders arrive in BRL/EUR/MXN; every revenue number is converted to USD through a single `fx_rates` join, so marts never disagree.
- **Revenue excludes cancellations.** Only `PLACED / SHIPPED / DELIVERED` count, enforced in SQL and asserted in tests.
- **Auto-ingest, not cron.** Snowpipe loads files as they land in GCS instead of a scheduled pull.

## Run the models locally

```bash
pip install -r requirements.txt
python -m load.run_models --duckdb local.duckdb   # build the views in DuckDB
pytest -q                                          # run the model tests
```

Against Snowflake, set `SNOWFLAKE_ACCOUNT`, `SNOWFLAKE_USER`, `SNOWFLAKE_PASSWORD` (plus warehouse/database/schema) and run `python -m load.run_models`.
