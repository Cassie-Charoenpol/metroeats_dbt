-- stg_orders: one row per order line from the raw flat orders table (5,011 rows).
-- Staging only cleans, renames and type-casts. No business logic belongs here.
-- The copied customer, restaurant and item description columns on the raw table are
-- dropped on purpose: the dimension tables are the one place those descriptions live.
-- line_total is dropped too, because it is always quantity x unit_price (checked in Milestone 1).

select
    order_id::integer              as order_id,
    order_datetime::timestamp_ntz  as ordered_at,
    customer_id::integer           as customer_id,
    restaurant_id::integer         as restaurant_id,
    driver_id::integer             as driver_id,
    item_id::integer               as item_id,
    unit_price::number(10, 2)      as unit_price,
    quantity::integer              as quantity,
    discount::number(10, 2)        as discount,         -- NULL stays NULL: missing, not zero
    tip::number(10, 2)             as tip,              -- NULL stays NULL: no tip recorded
    lower(trim(payment_method))    as payment_method,   -- 5 spellings become card, paypal, apple_pay
    lower(trim(order_status))      as order_status      -- 5 spellings become delivered, cancelled
from {{ source('metroeats', 'orders') }}
