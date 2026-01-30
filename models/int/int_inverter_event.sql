{{ config(
    materialized = 'incremental',
    unique_key = ['timestamp', 'device_id', 'event_code']
) }}

with exploded as (

    select
        s.timestamp,
        s.power_plant_id,
        s.device_id,

        -- extrai apenas o número do ID (ID17 → 17)
        regexp_replace(kv.key, '[^0-9]', '', 'g')::int as event_code,
        kv.value::boolean                              as event_value

    from {{ ref('stg_inverter_event') }} s
    cross join lateral jsonb_each_text(s.discrete_data_json) kv

    -- 🔒 PROTEÇÃO ABSOLUTA
    where regexp_replace(kv.key, '[^0-9]', '', 'g') <> ''

),

catalog_join as (

    select
        e.timestamp,
        e.power_plant_id,
        e.device_id,

        e.event_code,
        c.name        as event_name,
        c.event_type,
        c.severity,

        e.event_value

    from exploded e
    join {{ source('public', 'event_catalog') }} c
      on c.code = e.event_code
     and c.device_type_id = (
        select id
        from {{ source('public', 'device_type') }}
        where name = 'inverter'
     )
)

select *
from catalog_join

{% if is_incremental() %}
where timestamp > (
    select coalesce(max(timestamp), '1970-01-01')
    from {{ this }}
)
{% endif %}
