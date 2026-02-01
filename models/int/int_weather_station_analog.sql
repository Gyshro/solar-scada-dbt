{{ config(materialized = 'view') }}

select
    a.timestamp,
    a.power_plant_id,
    pp.name            as power_plant_name,

    a.device_id,
    d.name             as device_name,
    dt.name            as device_type,

    -- Métricas analógicas
    a.irradiance_ghi_wm2,
    a.irradiance_poa_wm2,
    a.air_temperature_c,
    a.module_temperature_c,
    a.rain_signal,
    a.accumulated_rain_mm,
    a.hourly_accumulated_rain_mm,
    a.monthly_accumulated_rain_mm

from {{ ref('stg_weather_station_analog') }} a
join device d
  on d.id = a.device_id
 and d.is_active = true
join device_type dt
  on dt.id = d.device_type_id
join power_plant pp
  on pp.id = a.power_plant_id
 and pp.is_active = true
