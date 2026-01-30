{{ config(materialized = 'view') }}

select
    a.timestamp,
    a.power_plant_id,
    pp.name               as power_plant_name,
    pp.capacity_ac,
    pp.capacity_dc,

    a.device_id,
    d.name                as device_name,
    dt.name               as device_type,

    -- Potência / energia
    a.active_power_kw,
    a.power_reactive_kvar,
    a.power_input_kw,
    a.power_factor,
    a.daily_active_energy_kwh,
    a.cumulative_active_energy_kwh,

    -- Elétrico
    a.frequency_hz,
    a.current_phase_a_a,
    a.current_phase_b_a,
    a.current_phase_c_a,
    a.line_voltage_ab_v,
    a.line_voltage_bc_v,
    a.line_voltage_ca_v,
    a.string_voltage_v,

    -- Estado / condição
    a.temperature_internal_c,
    a.resistance_insulation_mohm,
    a.state_operation

from {{ ref('stg_inverter_analog') }} a
join device d
  on d.id = a.device_id
 and d.is_active = true
join device_type dt
  on dt.id = d.device_type_id
join power_plant pp
  on pp.id = a.power_plant_id
 and pp.is_active = true
