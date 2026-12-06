-- Custom test: fct_orders must hold exactly one row per distinct order (2,600).
-- Returns a row only when the counts differ. A repeated order would count its tip twice.

with source_orders as (select count(distinct order_id) as n from {{ ref('stg_orders') }}),
     fact_orders   as (select count(*) as n from {{ ref('fct_orders') }})

select s.n as source_orders, f.n as fact_orders
from source_orders as s
cross join fact_orders as f
where s.n <> f.n
