{{ config(materialized = 'view') }}

select
    s.timestamp,
    s.power_plant_id,
    pp.name            as power_plant_name,

    s.device_id,
    d.name             as device_name,
    dt.name            as device_type,

    s.string_index,
    s.string_current   as string_current_a

from {{ ref('stg_inverter_string') }} s
join device d
  on d.id = s.device_id
 and d.is_active = true
join device_type dt
  on dt.id = d.device_type_id
join power_plant pp
  on pp.id = s.power_plant_id
 and pp.is_active = true
