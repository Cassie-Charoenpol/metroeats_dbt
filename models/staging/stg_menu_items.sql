-- stg_menu_items: one row per menu item (150 rows).
-- restaurant_id here is the restaurant the MENU assigns. Milestone 1 found that it differs
-- from the restaurant on the order line for 97.4% of lines, so it is kept only as a label.

select
    item_id::integer               as item_id,
    restaurant_id::integer         as menu_restaurant_id,
    trim(item_name)                as item_name,
    initcap(trim(item_category))   as item_category,
    base_price::number(10, 2)      as unit_price
from {{ source('metroeats', 'menu_items') }}
