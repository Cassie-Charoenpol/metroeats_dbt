-- Custom test: tip is counted once per order. Total tip in fct_orders must equal the sum of
-- one tip per order taken from the raw lines. Raw lines repeat tip about 1.9 times per order,
-- so this test fails if tip is ever summed at line grain or an order is duplicated.
-- Returns a row only when the two totals differ.

with per_order as (
    select order_id, max(tip) as tip
    from {{ ref('stg_orders') }}
    group by order_id
)

select
    (select sum(tip) from per_order)                  as expected_tip_total,
    (select sum(tip) from {{ ref('fct_orders') }})    as fact_tip_total
where coalesce((select sum(tip) from per_order), 0)
   <> coalesce((select sum(tip) from {{ ref('fct_orders') }}), 0)
