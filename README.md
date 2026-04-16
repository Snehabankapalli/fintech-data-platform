# Snowflake + dbt Fintech Data Platform

[![CI](https://github.com/Snehabankapalli/fintech-data-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/Snehabankapalli/fintech-data-platform/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Production dbt project for a fintech credit card platform. Processes **100M+ daily events**, supports **1M+ active cardholders**, and powers same-day credit reporting and CFPB regulatory compliance.

Built to reduce pipeline runtime **83%** (24h → 4h) and deliver **$140K annual cost savings** through Snowflake optimization.

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     DATA SOURCES                                │
│  Fiserv Payments API  ·  Card Events  ·  Auth Systems  ·  CRM  │
└───────────────────────────┬─────────────────────────────────────┘
                            │  S3 → Snowpipe (continuous)
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                   SNOWFLAKE LAYERS                              │
│                                                                 │
│  RAW        ← Snowpipe from S3, append-only, 90-day retention  │
│     │                                                           │
│  STAGING    ← dbt: type-cast, rename, deduplicate              │
│     │                                                           │
│  INTERMEDIATE ← dbt: business logic, joins, enrichment         │
│     │                                                           │
│  MARTS      ← dbt: dimensional models, CFPB reports, analytics │
└───────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│             CONSUMERS                                           │
│  BI (Looker/Tableau)  ·  CFPB Reporting  ·  Risk Analytics     │
│  Fraud Detection      ·  Executive Dashboards                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## Performance Optimizations

| Optimization | Impact |
|-------------|--------|
| Clustering keys on `event_date` | 60% query time reduction |
| Materialized views for aggregations | p95 dashboard latency: 2s → 800ms |
| Result caching for common queries | 40% warehouse credit reduction |
| Zero-copy clones for dev/staging | Zero storage cost for non-prod |
| Incremental dbt models (merge strategy) | 83% pipeline runtime reduction |

---

## Project Structure

```
snowflake-dbt-fintech/
├── models/
│   ├── staging/
│   │   ├── stg_card_transactions.sql      # Raw → standardized transactions
│   │   ├── stg_card_authorizations.sql    # Auth events
│   │   ├── stg_fiserv_settlements.sql     # Fiserv payment processor events
│   │   └── stg_cardholders.sql            # Cardholder master data
│   ├── intermediate/
│   │   ├── int_transaction_enriched.sql   # Joined with merchant + MCC data
│   │   ├── int_daily_spend.sql            # Daily spend aggregations
│   │   └── int_fraud_signals.sql          # Fraud indicator enrichment
│   └── marts/
│       ├── fct_transactions.sql           # Transaction fact table
│       ├── dim_cardholders.sql            # Cardholder dimension
│       ├── dim_merchants.sql              # Merchant dimension
│       ├── rpt_cfpb_monthly.sql           # CFPB regulatory report
│       └── rpt_executive_dashboard.sql    # Executive KPI mart
├── macros/
│   ├── fiserv_json_parse.sql              # Fiserv payload parsing
│   ├── safe_divide.sql                    # Null-safe division
│   ├── generate_surrogate_key.sql         # Consistent SK generation
│   └── assert_positive_amount.sql         # Custom data test macro
├── tests/
│   ├── assert_no_negative_amounts.sql
│   ├── assert_cfpb_completeness.sql
│   └── assert_settlement_balance.sql
├── docs/
│   └── overview.md
├── dbt_project.yml
├── profiles.yml.example
└── schema.yml
```

---

## Key dbt Patterns

### Incremental Strategy (Merge)
All fact tables use `incremental` materialization with `merge` strategy to enable:
- 83% faster runs vs full-refresh
- Idempotent loads (safe to re-run)
- Late-arriving data handling via configurable lookback window

### Fiserv JSON Parsing Macro
Custom macro to standardize Fiserv payment processor payloads across 50+ models:

```sql
{{ fiserv_json_parse('payload_col', 'transaction_amount') }}
-- Generates: TRY_CAST(payload_col:transaction_amount::STRING AS DECIMAL(18,2))
```

### dbt Tests
Every model includes:
- `not_null` on all primary keys and critical dimensions
- `unique` on surrogate keys
- `accepted_values` on status/type enums
- Custom tests for business rules (e.g., settlement amounts must balance)

---

## Snowflake Infrastructure

```sql
-- Warehouse sizing for pipeline runs
CREATE WAREHOUSE PIPELINE_WH
  WAREHOUSE_SIZE = 'MEDIUM'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  MAX_CLUSTER_COUNT = 3       -- Multi-cluster for concurrent loads
  MIN_CLUSTER_COUNT = 1
  SCALING_POLICY = 'ECONOMY';

-- Zero-copy clone for dev (no storage cost)
CREATE DATABASE FINTECH_DEV CLONE FINTECH_PROD;
```

---

## Getting Started

```bash
# Install dbt
pip install dbt-snowflake==1.7.0

# Configure connection
cp profiles.yml.example ~/.dbt/profiles.yml
# Edit with your Snowflake credentials

# Run all models
dbt run --select tag:fintech

# Run tests
dbt test --select tag:fintech

# Generate docs
dbt docs generate && dbt docs serve
```

---

## Stack

- **Snowflake** - Cloud data warehouse (Multi-cluster, result caching, zero-copy clones)
- **dbt** v1.7 - Transformations, testing, documentation
- **Apache Airflow** - Orchestration
- **AWS S3** - Data lake and Snowpipe source
- **Terraform** - Snowflake + AWS infrastructure
- **GitHub Actions** - CI/CD with dbt slim CI

---

## Contributing

See [CONTRIBUTING.md](.github/CONTRIBUTING.md).

---

## License

MIT License — see [LICENSE](LICENSE) for details.
