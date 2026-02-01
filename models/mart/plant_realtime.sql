{{ config(materialized = 'view') }}

with energy_today as (

    select
        power_plant_id,
        energy_kwh
    from {{ ref('mart_energy_daily') }}
    where date = current_date

),

pr_today as (

    select
        power_plant_id,
        performance_ratio
    from {{ ref('mart_performance_ratio_daily') }}
    where date = current_date

),

alarms_today as (

    select
        power_plant_id,
        sum(critical_alarms) as critical_alarms
    from {{ ref('mart_alarm_summary_daily') }}
    where date = current_date
    group by power_plant_id

),

availability_today as (

    select
        power_plant_id,
        avg(availability_pct) as availability_pct
    from {{ ref('mart_device_availability_daily') }}
    where date = current_date
    group by power_plant_id

),

active_power_now as (

    select
        power_plant_id,
        sum(active_power_kw) as active_power_kw,
        max(timestamp)       as last_update
    from {{ ref('int_inverter_analog') }}
    group by power_plant_id

)

select
    p.id   as power_plant_id,
    p.name as power_plant_name,

    ap.last_update,

    -- Produção
    coalesce(ap.active_power_kw, 0)      as active_power_kw,
    coalesce(e.energy_kwh, 0)             as energy_today_kwh,

    -- Performance
    pr.performance_ratio,

    -- Clima (opcional, NÃO bloqueia usina)
    w.irradiance_ghi_wm2,
    w.irradiance_poa_wm2,
    w.air_temperature_c,
    w.module_temperature_c,

    -- Operação
    coalesce(a.availability_pct, 1)       as availability_pct,
    coalesce(al.critical_alarms, 0)       as critical_alarms,

    -- Status geral
    case
        when coalesce(al.critical_alarms, 0) > 0
            then 'ALERT'
        when coalesce(a.availability_pct, 1) < 0.95
            then 'WARNING'
        else 'OK'
    end                                   as plant_status

from power_plant p
left join active_power_now ap
  on ap.power_plant_id = p.id

left join energy_today e
  on e.power_plant_id = p.id

left join pr_today pr
  on pr.power_plant_id = p.id

left join {{ ref('mart_weather_realtime') }} w
  on w.power_plant_id = p.id

left join alarms_today al
  on al.power_plant_id = p.id

left join availability_today a
  on a.power_plant_id = p.id

where p.is_active = true
