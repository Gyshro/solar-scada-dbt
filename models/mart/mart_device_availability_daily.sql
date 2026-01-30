{{ config(
    materialized = 'table'
) }}

with base as (

    select
        power_plant_id,
        power_plant_name,

        device_id,
        device_name,
        device_type,

        timestamp,
        date(timestamp) as date,

        event_type,
        severity,
        event_value

    from {{ ref('int_alarm_event') }}
    where
        event_type = 'alarm'
        and severity in ('critical', 'high')
        and event_value = true
),

alarm_minutes as (

    select
        power_plant_id,
        power_plant_name,

        device_id,
        device_name,
        device_type,

        date,

        count(*) as downtime_minutes

    from base
    group by
        power_plant_id,
        power_plant_name,
        device_id,
        device_name,
        device_type,
        date
),

availability as (

    select
        power_plant_id,
        power_plant_name,

        device_id,
        device_name,
        device_type,

        date,

        1440                          as total_minutes,
        coalesce(downtime_minutes, 0) as downtime_minutes,

        (1440 - coalesce(downtime_minutes, 0))
                                      as uptime_minutes,

        round(
            (1440 - coalesce(downtime_minutes, 0))::numeric / 1440,
            4
        )                             as availability_pct

    from alarm_minutes
)

select *
from availability
