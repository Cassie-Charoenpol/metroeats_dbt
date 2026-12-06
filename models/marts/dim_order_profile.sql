-- dim_order_profile: junk dimension for order status and payment method.
-- Built from every valid combination (2 statuses x 3 methods = 6 rows), not from the data,
-- so a combination that has no orders yet still has a row.
-- payment_type and is_digital_wallet are convenience columns for reporting.

with statuses as (
    select 'delivered' as order_status
    union all select 'cancelled'
),

methods as (
    select 'card' as payment_method
    union all select 'paypal'
    union all select 'apple_pay'
)

select
    row_number() over (order by s.order_status, m.payment_method)::integer  as order_profile_key,
    s.order_status,
    (s.order_status = 'delivered')                                           as is_delivered,
    m.payment_method,
    iff(m.payment_method = 'card', 'Card', 'Digital wallet')                 as payment_type,
    (m.payment_method <> 'card')                                             as is_digital_wallet
from statuses as s
cross join methods as m
