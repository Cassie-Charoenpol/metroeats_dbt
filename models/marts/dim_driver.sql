-- dim_driver: who delivered the order. One row per driver (30 rows).
-- No tenure column on purpose: 27.9% of orders are dated before the driver's hire_date.

select
    row_number() over (order by d.driver_id)::integer  as driver_key,
    d.driver_id,
    d.driver_name,
    d.vehicle_type,
    d.region,
    d.status,
    d.hire_date
from {{ ref('stg_drivers') }} as d
