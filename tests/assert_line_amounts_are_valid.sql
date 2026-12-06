-- Custom test: business rule. Every order line must have a positive line_amount, and the
-- discount may never be larger than the line, so net_line_amount cannot go negative.
-- Returns the offending lines. A negative net amount would pull revenue totals down.

select order_id, line_no, line_amount, discount, net_line_amount
from {{ ref('fct_order_lines') }}
where line_amount <= 0
   or net_line_amount < 0
