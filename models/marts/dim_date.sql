-- dim_date: the calendar day of the order. date_key is YYYYMMDD.
-- Covers 2024-01-01 to 2025-12-31 (731 days); orders run from 2024-01-01 to 2025-02-04.

with days as (

    select
        dateadd('day', row_number() over (order by seq4()) - 1, date '2024-01-01') as full_date
    from table(generator(rowcount => 731))

)

select
    to_number(to_char(full_date, 'YYYYMMDD'))::integer  as date_key,
    full_date,
    decode(dayname(full_date),
        'Mon', 'Monday', 'Tue', 'Tuesday', 'Wed', 'Wednesday', 'Thu', 'Thursday',
        'Fri', 'Friday', 'Sat', 'Saturday', 'Sun', 'Sunday')  as day_of_week,
    weekofyear(full_date)::integer                       as week_of_year,
    to_char(full_date, 'MMMM')                           as month_name,
    quarter(full_date)::integer                          as quarter,
    year(full_date)::integer                             as year,
    (dayname(full_date) in ('Sat', 'Sun'))               as is_weekend
from days
