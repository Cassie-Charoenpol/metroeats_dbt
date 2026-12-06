-- dim_restaurant: where the order was made. One row per restaurant that has orders (40 rows).
-- Restaurants 41 and 42 are apparent duplicates with no orders, so they are left out,
-- the same decision made in Milestone 1.
-- The restaurant on the ORDER is used for the fact tables, not the restaurant on the menu.

select
    row_number() over (order by r.restaurant_id)::integer  as restaurant_key,
    r.restaurant_id,
    r.restaurant_name,
    r.cuisine,
    r.city,
    r.state,
    r.zip_code,
    r.commission_rate,
    r.is_active
from {{ ref('stg_restaurants') }} as r
where r.restaurant_id in (select distinct restaurant_id from {{ ref('stg_orders') }})
