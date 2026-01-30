{{ config(
    materialized = 'table'
) }}

with energy as (

    select
        power_plant_id,
        power_plant_name,
        date,
        energy_kwh
    from {{ ref('mart_energy_daily') }}
),

weather as (

    select
        power_plant_id,
        power_plant_name,
        date,

        (irradiance_poa_avg_wm2 * 24.0 / 1000.0)
            as irradiance_kwh_m2

    from {{ ref('mart_weather_daily') }}
),

capacity as (

    select distinct
        id as power_plant_id,
        capacity_dc
    from power_plant
    where is_active = true
)

select
    e.power_plant_id,
    e.power_plant_name,
    e.date,

    e.energy_kwh as energy_real_kwh,

    w.irradiance_kwh_m2,
    c.capacity_dc,

    (w.irradiance_kwh_m2 * c.capacity_dc)
        as energy_theoretical_kwh,

    case
        when (w.irradiance_kwh_m2 * c.capacity_dc) > 0
        then
            round(
                e.energy_kwh
                / (w.irradiance_kwh_m2 * c.capacity_dc),
                4
            )
        else null
    end as performance_ratio

from energy e
join weather w
  on w.power_plant_id = e.power_plant_id
 and w.date           = e.date
join capacity c
  on c.power_plant_id = e.power_plant_id
