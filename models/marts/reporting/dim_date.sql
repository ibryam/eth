-- Calendar dimension for Power BI, bounded by the loaded transaction dates

with spine as (
    {{ dbt_utils.date_spine(
        datepart = "day",
        start_date = "(select min(date) from " ~ ref('stg_transactions') ~ ")",
        end_date = "(select dateadd(day, 1, max(date)) from " ~ ref('stg_transactions') ~ ")"
    ) }}
)

select
    cast(date_day as date) as date,
    year(date_day) as year,
    quarter(date_day) as quarter,
    month(date_day) as month,
    monthname(date_day) as month_name,
    weekofyear(date_day) as week_of_year,
    dayofweekiso(date_day) as day_of_week,
    dayname(date_day) as day_name,
    dayofweekiso(date_day) in (6, 7) as is_weekend
from spine
