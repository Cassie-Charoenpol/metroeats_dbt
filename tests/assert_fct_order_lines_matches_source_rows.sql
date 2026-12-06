-- Custom test: row reconciliation. fct_order_lines must hold exactly one row for every
-- raw order line (5,011). The test returns a row only when the counts differ.
-- If a join in the fact model ever drops or repeats lines, revenue totals would be silently wrong.

with source_rows as (select count(*) as n from {{ ref('stg_orders') }}),
     fact_rows   as (select count(*) as n from {{ ref('fct_order_lines') }})

select s.n as source_rows, f.n as fact_rows
from source_rows as s
cross join fact_rows as f
where s.n <> f.n
