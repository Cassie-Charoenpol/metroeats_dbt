-- stg_restaurants: one row per restaurant (42 rows).
-- IDs 41 and 42 look like duplicates of IDs 1 and 2 and have no orders. They are kept here
-- and removed later, in dim_restaurant, so the decision is visible in one place.

select
    restaurant_id::integer             as restaurant_id,
    trim(restaurant_name)              as restaurant_name,
    case when upper(trim(cuisine)) = 'BBQ' then 'BBQ'
     else initcap(trim(cuisine))
end                                as cuisine,
    lpad(zip::varchar, 5, '0')         as zip_code,
    trim(city)                         as city,
    upper(trim(state))                 as state,
    commission_rate::number(5, 2)      as commission_rate,
    (is_active = 1)                    as is_active          -- 1 and 0 become true and false
from {{ source('metroeats', 'restaurants') }}
