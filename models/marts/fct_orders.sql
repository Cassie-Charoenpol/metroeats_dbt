-- fct_orders: one row per order (2,600 rows expected). Tip lives here because tip belongs
-- to the whole order. At order-line grain it would repeat on every line.
-- Same LEFT JOIN rule as fct_order_lines: failed lookups must show up in the tests.

select
    o.order_id::integer                                      as order_id,        -- degenerate dimension
    c.customer_key,
    r.restaurant_key,
    d.driver_key,
    dt.date_key,
    tm.time_key,
    p.order_profile_key,
    o.tip::number(10, 2)                                     as tip,
    1                                                        as order_count
from {{ ref('int_orders') }} as o
left join {{ ref('dim_customer') }} as c
    on  o.customer_id = c.customer_id
    and o.order_date between c.effective_date and c.end_date
left join {{ ref('dim_restaurant') }} as r
    on  o.restaurant_id = r.restaurant_id
left join {{ ref('dim_driver') }} as d
    on  o.driver_id = d.driver_id
left join {{ ref('dim_date') }} as dt
    on  o.order_date = dt.full_date
left join {{ ref('dim_time_of_day') }} as tm
    on  hour(o.ordered_at) = tm.time_key
left join {{ ref('dim_order_profile') }} as p
    on  o.order_status   = p.order_status
    and o.payment_method = p.payment_method
