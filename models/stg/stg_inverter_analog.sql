{{ config(
    materialized = 'incremental',
    unique_key = ['timestamp', 'device_id']
) }}

with base as (

    select
        r.timestamp,
        r.power_plant_id,
        r.device_id,
        r.json_data
    from {{ source('public', 'raw_inverter') }} r

    {% if is_incremental() %}
      where r.timestamp >= (
        select coalesce(max(timestamp), '1970-01-01') - interval '5 minutes'
        from {{ this }}
      )
    {% endif %}

),

dedup as (

    select
        *,
        row_number() over (
            partition by
                timestamp,
                device_id
            order by timestamp
        ) as rn
    from base
)

select
    timestamp,
    power_plant_id,
    device_id,

    -- POTÊNCIAS
    (json_data ->> 'active_power')::numeric              as active_power_kw,
    (json_data ->> 'reactive_power')::numeric            as power_reactive_kvar,
    (json_data ->> 'power_input')::numeric               as power_input_kw,
    (json_data ->> 'power_factor')::numeric              as power_factor,

    -- ENERGIA
    (json_data ->> 'total_daily_energy')::numeric        as daily_active_energy_kwh,
    (json_data ->> 'total_energy')::numeric              as cumulative_active_energy_kwh,

    -- FREQUÊNCIA / EFICIÊNCIA
    (json_data ->> 'frequency')::numeric                 as frequency_hz,
    (json_data ->> 'efficiency')::numeric                as efficiency_pct,

    -- CORRENTES AC
    (json_data ->> 'current_ac_phase_a')::numeric        as current_phase_a_a,
    (json_data ->> 'current_ac_phase_b')::numeric        as current_phase_b_a,
    (json_data ->> 'current_ac_phase_c')::numeric        as current_phase_c_a,

    -- TENSÕES AC (LINHA)
    (json_data ->> 'voltage_ac_phase_ab')::numeric       as line_voltage_ab_v,
    (json_data ->> 'voltage_ac_phase_bc')::numeric       as line_voltage_bc_v,
    (json_data ->> 'voltage_ac_phase_ca')::numeric       as line_voltage_ca_v,

    -- DC
    (json_data ->> 'voltage_dc')::numeric                as string_voltage_v,
    (json_data ->> 'power_dc')::numeric                  as power_dc_kw,

    -- TEMPERATURA / ISOLAÇÃO
    (json_data ->> 'temperature_current')::numeric       as temperature_internal_c,
    (json_data ->> 'isolation')::numeric                 as resistance_insulation_mohm,

    -- ESTADO OPERACIONAL
    (json_data ->> 'working_status')::numeric            as state_operation

from dedup
where rn = 1
