-- rodrigo9541 · 2026-10-12
-- Diario de bordo: a primeira camada, onde a bagunca vira dado limpo. Escrevi
-- esse SQL pra rodar IGUAL no Snowflake e no DuckDB (que uso pra testar local).
-- Truque: so SQL padrao, nada de funcao exotica. Assim o teste no CI vale de verdade.

-- Staging: type and standardize the raw orders landed from GCS.
-- Materialized as a view in Snowflake; the marts below read from it by name.
select
    cast(order_id as varchar)                 as order_id,
    cast(customer_id as varchar)              as customer_id,
    upper(trim(country))                      as country,
    upper(trim(status))                       as status,
    try_cast(amount as decimal(12, 2))        as amount,
    coalesce(upper(trim(currency)), 'USD')    as currency,
    try_cast(order_ts as timestamp)           as order_ts
from raw_orders
where order_id is not null
