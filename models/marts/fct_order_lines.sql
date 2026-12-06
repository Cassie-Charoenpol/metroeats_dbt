-- fct_order_lines: one row per order line (5,011 rows expected).
-- LEFT JOINs are used on purpose. If a dimension lookup fails, the foreign key comes back NULL
-- and the not_null and relationships tests fail loudly. An inner join would drop the line
-- silently and the revenue total would be wrong without any warning.
-- The customer is matched by DATE RANGE, so each order points to the loyalty tier the
-- customer had on the day of the order.

select
    l.order_id::integer                                      as order_id,        -- degenerate dimension
    l.line_no::integer                                       as line_no,         -- degenerate dimension
    c.customer_key,
    r.restaurant_key,
    i.item_key,
    d.driver_key,
    dt.date_key,
    tm.time_key,
    p.order_profile_key,
    l.quantity::integer                                      as quantity,
    l.line_amount::number(12, 2)                             as line_amount,
    l.discount::number(10, 2)                                as discount,
    l.net_line_amount::number(12, 2)                         as net_line_amount,
    1                                                        as line_count,
    l.is_quantity_outlier
from {{ ref('int_order_lines') }} as l
left join {{ ref('dim_customer') }} as c
    on  l.customer_id = c.customer_id
    and l.order_date between c.effective_date and c.end_date
left join {{ ref('dim_restaurant') }} as r
    on  l.restaurant_id = r.restaurant_id
left join {{ ref('dim_item') }} as i
    on  l.item_id = i.item_id
left join {{ ref('dim_driver') }} as d
    on  l.driver_id = d.driver_id
left join {{ ref('dim_date') }} as dt
    on  l.order_date = dt.full_date
left join {{ ref('dim_time_of_day') }} as tm
    on  hour(l.ordered_at) = tm.time_key
left join {{ ref('dim_order_profile') }} as p
    on  l.order_status   = p.order_status
    and l.payment_method = p.payment_method
