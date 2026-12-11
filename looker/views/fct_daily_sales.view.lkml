# rodrigo9541 · 2026-10-22
# Diario de bordo: a view do Looker em cima da fato. Dimensoes pra filtrar e
# measures pra somar. Caprichei nos nomes pra ninguem me perguntar o que e cada um.

view: fct_daily_sales {
  sql_table_name: ANALYTICS.PUBLIC.FCT_DAILY_SALES ;;

  dimension: order_date {
    type: date
    sql: ${TABLE}.ORDER_DATE ;;
  }

  dimension: country {
    type: string
    sql: ${TABLE}.COUNTRY ;;
  }

  measure: total_orders {
    type: sum
    sql: ${TABLE}.ORDERS ;;
  }

  measure: total_customers {
    type: sum
    sql: ${TABLE}.CUSTOMERS ;;
  }

  measure: revenue_usd {
    type: sum
    value_format_name: usd
    sql: ${TABLE}.REVENUE_USD ;;
  }

  measure: avg_order_value_usd {
    type: number
    value_format_name: usd
    sql: 1.0 * ${revenue_usd} / nullif(${total_orders}, 0) ;;
  }
}
