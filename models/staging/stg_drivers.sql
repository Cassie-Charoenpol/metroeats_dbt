-- stg_drivers: one row per driver (30 rows).

select
    driver_id::integer             as driver_id,
    trim(driver_name)              as driver_name,
    initcap(trim(vehicle_type))    as vehicle_type,
    initcap(trim(region))          as region,
    initcap(trim(status))          as status,
    hire_date::date                as hire_date
from {{ source('metroeats', 'drivers') }}
