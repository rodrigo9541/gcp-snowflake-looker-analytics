-- rodrigo9541 · 2026-10-10
-- Diario de bordo: o encanamento entre o GCS e o Snowflake. Depois que o Snowpipe
-- ta de pe, e so jogar arquivo no bucket que ele aparece na tabela sozinho. Magica
-- (bem, quase: levei uma tarde pra acertar a integracao de storage, mas valeu).

-- One-time setup: auto-ingest orders from a GCS bucket into Snowflake via Snowpipe.

-- 1) Let Snowflake talk to GCS (creates a service account you grant on the bucket).
create storage integration if not exists gcs_orders_int
    type = external_stage
    storage_provider = 'GCS'
    enabled = true
    storage_allowed_locations = ('gcs://orders-landing/raw/');

-- 2) File format + external stage pointing at the landing prefix.
create file format if not exists ff_orders_json type = json strip_outer_array = true;

create stage if not exists stg_orders_gcs
    url = 'gcs://orders-landing/raw/'
    storage_integration = gcs_orders_int
    file_format = ff_orders_json;

-- 3) Landing table + pipe that auto-loads new files as they arrive.
create table if not exists raw_orders (
    order_id     string,
    customer_id  string,
    country      string,
    status       string,
    amount       string,
    currency     string,
    order_ts     string,
    _loaded_at   timestamp default current_timestamp()
);

create pipe if not exists pipe_orders auto_ingest = true as
    copy into raw_orders (order_id, customer_id, country, status, amount, currency, order_ts)
    from (
        select $1:order_id, $1:customer_id, $1:country, $1:status,
               $1:amount, $1:currency, $1:order_ts
        from @stg_orders_gcs
    );
