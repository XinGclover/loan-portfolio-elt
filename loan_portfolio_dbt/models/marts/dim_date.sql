-- Generate one row per calendar day within the configured date range.
-- Use a YYYYMMDD integer key to join transaction and balance dates.
-- Provide Swedish calendar labels and use Monday as the first day of the week.

with date_bounds as (
    select
        cast('20170101' as date) as start_date,
        cast('20301231' as date) as end_date
),

digits as (
    select digit
    from (values (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) as d(digit)
),

-- Generate day offsets from 0 to 99,999 without a recursive CTE.
day_offsets as (
    select
        ones.digit
        + tens.digit * 10
        + hundreds.digit * 100
        + thousands.digit * 1000
        + ten_thousands.digit * 10000 as day_offset
    from digits as ones
    cross join digits as tens
    cross join digits as hundreds
    cross join digits as thousands
    cross join digits as ten_thousands
),

calendar as (
    select dateadd(day, day_offsets.day_offset, bounds.start_date) as full_date
    from day_offsets
    cross join date_bounds as bounds
    where day_offsets.day_offset <= datediff(day, bounds.start_date, bounds.end_date)
),

date_parts as (
    select
        full_date,
        day(full_date) as day_number,
        -- 1900-01-01 was a Monday. The result is independent of SET DATEFIRST.
        ((datediff(day, cast('19000101' as date), full_date) % 7 + 7) % 7) + 1
            as day_of_week,
        datepart(dayofyear, full_date) as day_of_year,
        datepart(iso_week, full_date) as week_of_year,
        month(full_date) as month_number,
        datepart(quarter, full_date) as quarter_number,
        year(full_date) as year_number
    from calendar
)

select
    convert(int, convert(char(8), full_date, 112)) as date_key,
    full_date,
    day_number,
    choose(day_of_week, N'Måndag', N'Tisdag', N'Onsdag', N'Torsdag',
        N'Fredag', N'Lördag', N'Söndag') as day_name,
    day_of_week,
    day_of_year,
    week_of_year,
    month_number,
    choose(month_number, N'Januari', N'Februari', N'Mars', N'April',
        N'Maj', N'Juni', N'Juli', N'Augusti', N'September',
        N'Oktober', N'November', N'December') as month_name,
    quarter_number,
    cast(concat('Q', quarter_number) as varchar(2)) as quarter_name,
    year_number,
    cast(case when day_of_week in (6, 7) then 1 else 0 end as bit) as is_weekend
from date_parts