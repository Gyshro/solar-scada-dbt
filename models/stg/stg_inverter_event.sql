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
        select coalesce(max(timestamp), '1970-01-01')
        from {{ this }}
      )
    {% endif %}

),

discrete_only as (

    select
        timestamp,
        power_plant_id,
        device_id,
        jsonb_object_agg(key, value) as discrete_data_json
    from (
        select
            timestamp,
            power_plant_id,
            device_id,
            key,
            value
        from base
        cross join lateral jsonb_each(json_data)
        where
            key like 'ID%'
            or key in (
                'communication_fault',
                'working_status',
                'inverter_status'
            )
    ) d
    group by
        timestamp,
        power_plant_id,
        device_id
)

select *
from discrete_only
