# rodrigo9541 · 2026-10-18
# Diario de bordo: o "mini dbt" caseiro. Le os arquivos .sql na ordem certa e
# cria as views no Snowflake. Nada de magica: so pra eu nao ter que copiar e
# colar SQL no console toda vez. O -- duckdb roda a mesma coisa local pra testar.
"""Run the SQL models (staging -> marts) against Snowflake, or DuckDB for local dev.

    python -m load.run_models                 # uses SNOWFLAKE_* env vars
    python -m load.run_models --duckdb db.db  # run everything locally in DuckDB

The marts reference the staging view by name, so order matters: staging first.
"""

from __future__ import annotations

import argparse
import os

# Views are created in this order so each mart can see the staging view.
MODEL_ORDER = [
    ("stg_orders", "sql/staging/stg_orders.sql"),
    ("fct_daily_sales", "sql/marts/fct_daily_sales.sql"),
    ("dim_customers", "sql/marts/dim_customers.sql"),
]


def read_sql(path: str) -> str:
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def build_view_statements() -> list[tuple[str, str]]:
    """Wrap each model's SELECT in CREATE OR REPLACE VIEW <name> AS ..."""
    statements = []
    for name, path in MODEL_ORDER:
        body = read_sql(path)
        statements.append((name, f"create or replace view {name} as\n{body}"))
    return statements


def run_snowflake() -> None:
    import snowflake.connector

    conn = snowflake.connector.connect(
        account=os.environ["SNOWFLAKE_ACCOUNT"],
        user=os.environ["SNOWFLAKE_USER"],
        password=os.environ["SNOWFLAKE_PASSWORD"],
        warehouse=os.environ.get("SNOWFLAKE_WAREHOUSE", "COMPUTE_WH"),
        database=os.environ.get("SNOWFLAKE_DATABASE", "ANALYTICS"),
        schema=os.environ.get("SNOWFLAKE_SCHEMA", "PUBLIC"),
    )
    try:
        cur = conn.cursor()
        for name, stmt in build_view_statements():
            print(f"creating view {name}")
            cur.execute(stmt)
    finally:
        conn.close()


def run_duckdb(db_path: str) -> None:
    import duckdb

    con = duckdb.connect(db_path)
    for name, stmt in build_view_statements():
        print(f"creating view {name}")
        con.execute(stmt)
    con.close()


def main(argv: list[str] | None = None) -> None:
    parser = argparse.ArgumentParser(description="Run SQL models")
    parser.add_argument("--duckdb", metavar="PATH", help="run against a local DuckDB file instead")
    args = parser.parse_args(argv)
    if args.duckdb:
        run_duckdb(args.duckdb)
    else:
        run_snowflake()


if __name__ == "__main__":
    main()
