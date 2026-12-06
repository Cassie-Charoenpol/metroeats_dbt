-- int_order_lines: reshapes staging into the grain of fct_order_lines, one row per order line.
-- The real reshaping happens here, so the marts stay thin.
--   * line_no is created, because the raw table has no line number
--     (order_id + item_id is not unique: 4,988 distinct pairs for 5,011 lines)
--   * line_amount is quantity x unit_price, before discount
--   * net_line_amount subtracts the discount, treating a missing discount as 0 in this
--     calculation only; the discount column itself keeps its NULLs
--   * is_quantity_outlier flags the 62 lines with quantity 99 instead of deleting them

select
    o.order_id,
    row_number() over (
        partition by o.order_id
        order by o.item_id, o.quantity, o.discount nulls first
    )                                                       as line_no,
    o.ordered_at,
    o.ordered_at::date                                      as order_date,
    o.customer_id,
    o.restaurant_id,
    o.driver_id,
    o.item_id,
    o.order_status,
    o.payment_method,
    o.quantity,
    o.unit_price,
    o.quantity * o.unit_price                               as line_amount,
    o.discount,
    (o.quantity * o.unit_price) - coalesce(o.discount, 0)   as net_line_amount,
    (o.quantity = 99)                                       as is_quantity_outlier
from {{ ref('stg_orders') }} as o
