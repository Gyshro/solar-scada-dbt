{{ config(
    materialized = 'incremental',
    unique_key = ['power_plant_id', 'device_id', 'event_code']
) }}

with alarm_events as (

    select
        e.timestamp,
        e.power_plant_id,
        e.power_plant_name,

        e.device_id,
        e.device_name,
        e.device_type,

        e.event_code,
        e.event_name,
        e.severity,

        e.event_value
    from {{ ref('int_alarm_event') }} e
    where e.event_type = 'alarm'

),

last_event as (

    select
        *,
        row_number() over (
            partition by power_plant_id, device_id, event_code
            order by timestamp desc
        ) as rn
    from alarm_events

),

current_state as (

    select
        power_plant_id,
        power_plant_name,

        device_id,
        device_name,
        device_type,

        event_code,
        event_name,
        severity,

        timestamp as last_event_ts,

        case
            when event_value = true  then 'ACTIVE'
            when event_value = false then 'CLEARED'
        end as alarm_state

    from last_event
    where rn = 1
)

select *
from current_state

{% if is_incremental() %}
where last_event_ts > (
    select coalesce(max(last_event_ts), '1970-01-01')
    from {{ this }}
)
{% endif %}
