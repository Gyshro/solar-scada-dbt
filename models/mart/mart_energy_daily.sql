{{ config(materialized = 'table') }}

with base as (

    select
        power_plant_id,
        power_plant_name,
        timestamp,
        date(timestamp) as date,
        active_power_kw,

        lag(timestamp) over (
            partition by power_plant_id
            order by timestamp
        ) as prev_timestamp

    from {{ ref('int_inverter_analog') }}
    where active_power_kw is not null
),

energy_integrated as (

    select
        power_plant_id,
        power_plant_name,
        date,

        extract(epoch from (timestamp - prev_timestamp)) / 3600.0
            * active_power_kw as energy_kwh

    from base
    where prev_timestamp is not null
),

energy_daily as (

    select
        power_plant_id,
        power_plant_name,
        date,
        sum(energy_kwh) as energy_kwh

    from energy_integrated
    group by
        power_plant_id,
        power_plant_name,
        date
)

select
    power_plant_id,
    power_plant_name,
    date,
    round(coalesce(energy_kwh, 0), 3) as energy_kwh

from energy_daily
