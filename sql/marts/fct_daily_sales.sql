-- rodrigo9541 · 2026-10-15
-- Diario de bordo: a tabela que o pessoal de negocio realmente abre no Looker.
-- Converte tudo pra USD (a galera vende em BRL, EUR, MXN...) e so conta pedido
-- que virou receita. Cancelado nao entra, senao o chefe pergunta e eu sofro.

-- Mart: revenue per day and country, in USD. Reads the stg_orders view.
select
    cast(s.order_ts as date)                       as order_date,
    s.country,
    count(distinct s.order_id)                     as orders,
    count(distinct s.customer_id)                  as customers,
    round(sum(s.amount * fx.rate_to_usd), 2)       as revenue_usd
from stg_orders s
join fx_rates fx
    on s.currency = fx.currency
where s.status in ('PLACED', 'SHIPPED', 'DELIVERED')
  and s.amount is not null
group by 1, 2
