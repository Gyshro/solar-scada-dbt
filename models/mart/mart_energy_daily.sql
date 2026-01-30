{{ config(
    materialized = 'table'
) }}

with base as (

    select
        power_plant_id,
        power_plant_name,
        date(timestamp) as date,
        timestamp,
        active_power_kw
    from {{ ref('int_inverter_analog') }}
    where active_power_kw is not null
),

energy_calc as (

    select
        power_plant_id,
        power_plant_name,
        date,

        sum(active_power_kw) / 60.0 as energy_kwh

    from base
    group by
        power_plant_id,
        power_plant_name,
        date
)

select
    power_plant_id,
    power_plant_name,
    date,
    round(energy_kwh, 3) as energy_kwh
from energy_calc
