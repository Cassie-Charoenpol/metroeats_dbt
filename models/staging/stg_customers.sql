-- stg_customers: one row per customer (200 rows).
-- email and phone are left out: they are personal data and the star schema does not need them.

select
    customer_id::integer                        as customer_id,
    trim(first_name)                            as first_name,
    trim(last_name)                             as last_name,
    trim(city)                                  as city,
    upper(trim(state))                          as state,
    lpad(zip::varchar, 5, '0')                  as zip_code,      -- zip is a number in the raw file, so 02108 lost its zero
    initcap(trim(loyalty_tier))                 as loyalty_tier,
    signup_date::date                           as signup_date
from {{ source('metroeats', 'customers') }}
