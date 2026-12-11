-- rodrigo9541 · 2026-10-16
-- Diario de bordo: dimensao de cliente pra cruzar com a fato. Primeira e ultima
-- compra, quanto gastou no total. Simples, mas e o que todo dashboard pede.

-- Mart: one row per customer with lifetime metrics. Reads the stg_orders view.
select
    s.customer_id,
    min(cast(s.order_ts as date))                  as first_order_date,
    max(cast(s.order_ts as date))                  as last_order_date,
    count(distinct s.order_id)                     as total_orders,
    round(sum(s.amount * fx.rate_to_usd), 2)       as lifetime_revenue_usd
from stg_orders s
join fx_rates fx
    on s.currency = fx.currency
where s.status in ('PLACED', 'SHIPPED', 'DELIVERED')
  and s.customer_id is not null
group by 1
