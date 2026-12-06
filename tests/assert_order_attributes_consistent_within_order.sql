-- Custom test: int_orders takes customer, restaurant, driver, status and payment with min(),
-- which is only safe if they never vary within an order (true in Milestone 1, test A2).
-- Returns any order whose lines disagree. If one did, min() would silently pick one value
-- and the order would be credited to the wrong customer or restaurant.

select order_id
from {{ ref('stg_orders') }}
group by order_id
having count(distinct customer_id)    > 1
    or count(distinct restaurant_id)  > 1
    or count(distinct driver_id)      > 1
    or count(distinct order_status)   > 1
    or count(distinct payment_method) > 1
