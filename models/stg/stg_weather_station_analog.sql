{{ config(
    materialized = 'incremental',
    unique_key = ['timestamp','device_id']
) }}

with base as (
    select
        r.timestamp,
        r.power_plant_id,
        r.device_id,
        r.json_data
    from {{ source('public','raw_weather_station') }} r
    {% if is_incremental() %}
      where r.timestamp > (select max(timestamp) from {{ this }})
    {% endif %}
)

select
    timestamp,
    power_plant_id,
    device_id,

    -- Irradiância
    (json_data ->> 'irradiance_ghi')::numeric  as irradiance_ghi_wm2,
    (json_data ->> 'irradiance_poa')::numeric  as irradiance_poa_wm2,

    -- Temperaturas
    (json_data ->> 'air_temperature')::numeric    as air_temperature_c,
    (json_data ->> 'module_temperature')::numeric as module_temperature_c,

    -- Chuva
    (json_data ->> 'rain_signal')::numeric              as rain_signal,
    (json_data ->> 'accumulated_rain')::numeric         as accumulated_rain_mm,
    (json_data ->> 'hourly_accumulated_rain')::numeric  as hourly_accumulated_rain_mm,
    (json_data ->> 'monthly_accumulated_rain')::numeric as monthly_accumulated_rain_mm

from base
