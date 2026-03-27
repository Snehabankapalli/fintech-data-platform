-- stg_card_transactions.sql
-- Standardizes raw card transaction events from Snowpipe landing table.
-- Casts types, renames columns to snake_case, deduplicates on transaction_id.
-- Incremental: processes only new records since last run.

{{
  config(
    materialized  = 'incremental',
    unique_key    = 'transaction_id',
    incremental_strategy = 'merge',
    cluster_by    = ['event_date'],
    tags          = ['fintech', 'staging', 'daily']
  )
}}

with source as (

    select *
    from {{ source('raw', 'raw_card_transactions') }}

    {% if is_incremental() %}
    -- Lookback 3 days to capture late-arriving events and reprocessing
    where ingested_at >= dateadd('day', -3, (select max(ingested_at) from {{ this }}))
    {% endif %}

),

deduped as (

    select *,
        row_number() over (
            partition by transaction_id
            order by ingested_at desc
        ) as row_num
    from source

),

renamed as (

    select
        -- Keys
        transaction_id,
        {{ dbt_utils.generate_surrogate_key(['transaction_id']) }}  as transaction_sk,

        -- Account / cardholder
        account_id_token                                            as account_token,
        card_last_four,

        -- Transaction details
        {{ fiserv_json_parse('payload', 'amount_cents') }}          as amount_cents,
        {{ fiserv_json_parse('payload', 'currency_code') }}         as currency_code,
        upper(trim(event_type))                                     as event_type,

        -- Merchant
        merchant_id,
        merchant_category_code                                      as mcc_code,

        -- Flags
        is_international,
        is_high_value,

        -- Dates
        event_ts::timestamp_ntz                                     as event_ts,
        event_ts::date                                              as event_date,
        date_trunc('month', event_ts::date)                         as event_month,

        -- Metadata
        ingested_at,
        kafka_partition,
        kafka_offset

    from deduped
    where row_num = 1
      and transaction_id is not null
      and amount_cents is not null
      and amount_cents >= 0   -- Guard against data quality issues

)

select * from renamed
