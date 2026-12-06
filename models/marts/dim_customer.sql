-- dim_customer: who placed the order. One row per customer VERSION.
-- loyalty_tier is Type 2 (history comes from snap_customers).
-- Every other attribute is Type 1: it is read from the current staging row, so a correction
-- overwrites the old value on all versions.
-- The first version of each customer starts on 1900-01-01. The source only holds today's tier,
-- and 45.2% of orders are dated before the customer's signup_date, so using signup_date as the
-- start would leave those orders without a customer version.

with versions as (

    select
        customer_id,
        loyalty_tier,
        dbt_valid_from,
        dbt_valid_to,
        min(dbt_valid_from) over (partition by customer_id) as first_valid_from
    from {{ ref('snap_customers') }}

)

select
    row_number() over (order by v.customer_id, v.dbt_valid_from)::integer  as customer_key,
    v.customer_id::integer                                                  as customer_id,
    c.first_name,
    c.last_name,
    c.city,
    c.state,
    c.zip_code,
    v.loyalty_tier,
    c.signup_date,
    case
        when v.dbt_valid_from = v.first_valid_from then date '1900-01-01'
        else v.dbt_valid_from::date
    end                                                                     as effective_date,
    coalesce(dateadd('day', -1, v.dbt_valid_to::date), date '9999-12-31')   as end_date,
    (v.dbt_valid_to is null)                                                as is_current
from versions as v
join {{ ref('stg_customers') }} as c
    on v.customer_id = c.customer_id
