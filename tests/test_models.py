# rodrigo9541 · 2026-10-20
# Diario de bordo: aqui mora minha paz de espirito. Carrego um CSV de mentira no
# DuckDB, rodo os MESMOS arquivos .sql que vao pro Snowflake, e confiro os numeros.
# Se eu quebrar a logica da receita, o CI grita antes do chefe. Perfeito.
"""Run the real .sql model files against DuckDB with seed data and check results.

DuckDB speaks standard SQL just like Snowflake for these models, so the files
in sql/ are tested exactly as they ship - no copies, no mocks.
"""

import duckdb
import pytest

from load.run_models import build_view_statements


@pytest.fixture
def con():
    c = duckdb.connect(":memory:")
    # Seed data: messy on purpose (lowercase, spaces, a cancelled order, a null id).
    c.execute(
        """
        create table raw_orders as select * from (values
            ('1001', 'C-1', ' br ', 'placed',    '100.00', 'BRL', '2024-06-01 10:00:00'),
            ('1002', 'C-2', 'us',   'delivered',  '50.00', 'USD', '2024-06-01 11:00:00'),
            ('1003', 'C-2', 'US',   'cancelled',  '20.00', 'USD', '2024-06-01 12:00:00'),
            (null,   'C-9', 'US',   'placed',     '99.00', 'USD', '2024-06-01 13:00:00')
        ) as t(order_id, customer_id, country, status, amount, currency, order_ts)
        """
    )
    c.execute(
        """
        create table fx_rates as select * from (values
            ('USD', 1.0), ('BRL', 0.2)
        ) as t(currency, rate_to_usd)
        """
    )
    for _name, stmt in build_view_statements():
        c.execute(stmt)
    yield c
    c.close()


def test_staging_drops_null_ids_and_cleans(con):
    rows = con.execute("select order_id, country, currency from stg_orders order by order_id").fetchall()
    assert len(rows) == 3  # the null order_id row is gone
    assert rows[0] == ("1001", "BR", "BRL")  # trimmed + uppercased


def test_fct_daily_sales_converts_and_excludes_cancelled(con):
    rows = con.execute(
        "select country, orders, revenue_usd from fct_daily_sales order by country"
    ).fetchall()
    result = {r[0]: (r[1], float(r[2])) for r in rows}
    # BR: 100 BRL * 0.2 = 20 USD ; US: only the delivered 50 USD (cancelled excluded)
    assert result["BR"] == (1, 20.0)
    assert result["US"] == (1, 50.0)


def test_dim_customers_lifetime(con):
    rows = con.execute(
        "select customer_id, total_orders, lifetime_revenue_usd from dim_customers order by customer_id"
    ).fetchall()
    ltv = {r[0]: (r[1], float(r[2])) for r in rows}
    assert ltv["C-1"] == (1, 20.0)
    assert ltv["C-2"] == (1, 50.0)  # cancelled order not counted
