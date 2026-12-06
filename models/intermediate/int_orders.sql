-- int_orders: collapses order lines to one row per order (2,600 rows).
-- Order-level facts such as tip are stored once per order in the raw data, so they must be
-- taken once per order here. Summing tip at line grain would count it about 1.9 times.
-- Customer, restaurant, driver, status and payment never vary within an order
-- (checked by tests/assert_order_attributes_consistent_within_order.sql).

select
    order_id,
    min(ordered_at)          as ordered_at,
    min(ordered_at)::date    as order_date,
    min(customer_id)         as customer_id,
    min(restaurant_id)       as restaurant_id,
    min(driver_id)           as driver_id,
    min(order_status)        as order_status,
    min(payment_method)      as payment_method,
    max(tip)                 as tip              -- max ignores NULL; stays NULL if no tip was recorded
from {{ ref('stg_orders') }}
group by order_id
