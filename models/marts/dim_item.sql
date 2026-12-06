-- dim_item: what was bought. One row per menu item (150 rows).
-- price_band is a derived grouping: Low under 8, Medium 8 to under 16, High 16 and above.
-- menu_restaurant_id is a plain label with no link to dim_restaurant, so the star stays a star.

select
    row_number() over (order by i.item_id)::integer  as item_key,
    i.item_id,
    i.item_name,
    i.item_category,
    i.unit_price,
    case
        when i.unit_price < 8  then 'Low'
        when i.unit_price < 16 then 'Medium'
        else 'High'
    end                                              as price_band,
    i.menu_restaurant_id
from {{ ref('stg_menu_items') }} as i
