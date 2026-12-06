-- dim_time_of_day: the hour of the order. time_key is the hour, 0 to 23.
-- daypart is built around meals, because this is a food delivery business.
-- is_peak marks the lunch (11 to 13) and dinner (17 to 20) hours.

with hours as (

    select row_number() over (order by seq4()) - 1 as hour_24
    from table(generator(rowcount => 24))

)

select
    hour_24::integer                                             as time_key,
    (case when hour_24 = 0 then 12
          when hour_24 > 12 then hour_24 - 12
          else hour_24 end)::integer                             as hour_12,
    iff(hour_24 < 12, 'AM', 'PM')                                as am_pm,
    (case when hour_24 = 0 then 12
          when hour_24 > 12 then hour_24 - 12
          else hour_24 end)::varchar
        || ' ' || iff(hour_24 < 12, 'AM', 'PM')                  as time_label,
    case
        when hour_24 between 5 and 10  then 'Morning'
        when hour_24 between 11 and 13 then 'Lunch'
        when hour_24 between 14 and 16 then 'Afternoon'
        when hour_24 between 17 and 20 then 'Dinner'
        else 'Late night'
    end                                                          as daypart,
    (hour_24 between 11 and 13) or (hour_24 between 17 and 20)   as is_peak
from hours
