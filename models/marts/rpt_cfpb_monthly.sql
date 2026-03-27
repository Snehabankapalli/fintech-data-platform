-- rpt_cfpb_monthly.sql
-- CFPB monthly regulatory report for credit card platform.
-- Aggregates transaction volume, dispute rates, and fee disclosures
-- required under the Truth in Lending Act (TILA) and CARD Act.
-- Materialized as a TABLE for fast regulatory query response times.

{{
  config(
    materialized = 'table',
    tags         = ['fintech', 'regulatory', 'cfpb', 'monthly'],
    post_hook    = "grant select on {{ this }} to role COMPLIANCE_READER"
  )
}}

with transactions as (

    select *
    from {{ ref('fct_transactions') }}
    where event_date >= dateadd('month', -13, current_date())  -- 13 months for YoY

),

monthly_volume as (

    select
        event_month,
        count(*)                                    as total_transactions,
        count(distinct account_token)               as unique_cardholders,
        sum(amount_cents) / 100.0                   as total_volume_usd,
        avg(amount_cents) / 100.0                   as avg_transaction_usd,
        sum(case when is_international then 1 end)  as international_transactions,
        sum(case when is_high_value    then 1 end)  as high_value_transactions,
        sum(case when event_type = 'DISPUTE_OPENED'   then 1 else 0 end) as disputes_opened,
        sum(case when event_type = 'DISPUTE_RESOLVED' then 1 else 0 end) as disputes_resolved,
        sum(case when event_type = 'CHARGEBACK'       then 1 else 0 end) as chargebacks

    from transactions
    group by 1

),

dispute_rates as (

    select
        event_month,
        total_transactions,
        disputes_opened,
        chargebacks,
        {{ safe_divide('disputes_opened', 'total_transactions') }} * 100  as dispute_rate_pct,
        {{ safe_divide('chargebacks',     'total_transactions') }} * 100  as chargeback_rate_pct,
        unique_cardholders,
        total_volume_usd,
        avg_transaction_usd,
        international_transactions,
        high_value_transactions

    from monthly_volume

)

select
    event_month,
    total_transactions,
    unique_cardholders,
    round(total_volume_usd, 2)                                      as total_volume_usd,
    round(avg_transaction_usd, 2)                                   as avg_transaction_usd,
    international_transactions,
    high_value_transactions,
    disputes_opened,
    disputes_resolved,
    chargebacks,
    round(dispute_rate_pct, 4)                                      as dispute_rate_pct,
    round(chargeback_rate_pct, 4)                                   as chargeback_rate_pct,
    -- CFPB-required disclosure flag: dispute rate > 1% triggers enhanced reporting
    case when dispute_rate_pct > 1.0 then true else false end        as requires_enhanced_reporting,
    current_timestamp()                                             as report_generated_at

from dispute_rates
order by event_month desc
