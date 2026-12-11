# rodrigo9541 · 2026-10-22
# Diario de bordo: a ponta que o pessoal de negocio ve. Conecto o Looker no
# Snowflake e exponho a fato de vendas. Daqui pra frente eles se viram sozinhos
# nos dashboards (e param de me pedir "so mais um numerinho" no WhatsApp). :)

connection: "snowflake_analytics"

include: "/views/*.view.lkml"

explore: fct_daily_sales {
  label: "Daily Sales"
  description: "Revenue by day and country, converted to USD."
}
