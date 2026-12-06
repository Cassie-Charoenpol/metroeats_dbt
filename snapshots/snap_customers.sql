{% snapshot snap_customers %}

{{
    config(
        target_schema = 'dw_snapshots',
        unique_key    = 'customer_id',
        strategy      = 'check',
        check_cols    = ['loyalty_tier']
    )
}}

-- SCD Type 2 on loyalty_tier only. The check strategy compares the tier on every run and
-- adds a new row when it changed. It is used because the customers table has no reliable
-- updated_at column (it only has signup_date), so the timestamp strategy would have nothing to watch.
select
    customer_id,
    loyalty_tier
from {{ ref('stg_customers') }}

{% endsnapshot %}
