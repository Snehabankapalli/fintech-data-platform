# Fintech Data Platform Architecture

A production dbt and Snowflake fintech data platform. Models cover card transactions, merchants, users, and disputes. CFPB reporting is treated as a first-class consumer, with governance enforced through SQLFluff, dbt tests, and pre-commit hooks.

## Goals

- Trustworthy card transaction models for analytics and regulatory reporting
- Cost-aware Snowflake usage through tiered materialization
- Shift-left data quality, every model has tests before it merges
- Reproducible CI so every PR runs the same checks maintainers run locally

## dbt Layer Model

```mermaid
flowchart LR
    SRC[(Raw sources in Snowflake)] --> STG[staging views]
    STG --> INT[intermediate materialized views]
    INT --> MART[marts tables for BI and reporting]
    MART --> BI[BI tools, CFPB exports]
```

| Layer | Materialization | Purpose |
|---|---|---|
| Sources | External tables or raw schemas | Landing zone for ingested data |
| Staging | `view` | Column renames, type casts, light cleaning, one model per source table |
| Intermediate | `materialized_view` | Reusable joins and business logic, not exposed to BI |
| Marts | `table` | Query-optimized surfaces for BI and CFPB reporting |

## Source Domains

```mermaid
flowchart TB
    subgraph Sources
        CT[card_transactions]
        M[merchants]
        U[users]
        D[disputes]
    end
    CT --> STG_CT[stg_card_transactions]
    M --> STG_M[stg_merchants]
    U --> STG_U[stg_users]
    D --> STG_D[stg_disputes]
    STG_CT --> INT_TX[int_enriched_transactions]
    STG_M --> INT_TX
    STG_U --> INT_TX
    STG_D --> INT_DISP[int_dispute_lifecycle]
    INT_TX --> FM[fct_transactions]
    INT_TX --> DM[dim_merchants]
    INT_TX --> DU[dim_users]
    INT_DISP --> FD[fct_disputes]
    FM --> CFPB[cfpb_reporting_mart]
    FD --> CFPB
```

## Testing Strategy

```mermaid
flowchart LR
    PR[PR opened] --> PC[pre-commit: SQLFluff]
    PC --> CI[GitHub Actions]
    CI --> L[SQLFluff lint]
    L --> CO[dbt compile]
    CO --> T[dbt test]
    T --> G{all green?}
    G -->|yes| MR[ready to merge]
    G -->|no| FX[fix and push]
    FX --> PR
```

Test coverage includes:

- Generic tests: `unique`, `not_null`, `accepted_values`, `relationships`
- Custom CFPB rules encoded as dbt tests under `tests/`
- SQLFluff linting with the project's Snowflake dialect config
- Pre-commit hooks mirror the CI checks so failures surface locally

## CI Flow

```mermaid
flowchart LR
    P[git push] --> H[pre-commit]
    H --> A[GitHub Actions]
    A --> S[SQLFluff]
    S --> DC[dbt compile]
    DC --> DT[dbt test --profiles-dir ./]
    DT --> R{green?}
    R -->|yes| OK[merge allowed]
    R -->|no| FAIL[block merge]
```

## Tech Stack

| Layer | Choice |
|---|---|
| Warehouse | Snowflake |
| Transformation | dbt-snowflake |
| Linting | SQLFluff with Snowflake dialect |
| Pre-commit | `pre-commit` framework with SQLFluff and dbt hooks |
| CI | GitHub Actions |
| Orchestration | Airflow or dbt Cloud, pluggable |

## Repository Layout

```
fintech-data-platform/
  models/
    staging/
    intermediate/
    marts/
      cfpb/
  macros/
  tests/                  # Custom CFPB tests and dbt singular tests
  docs/
  schema.yml              # Project-level doc config
  dbt_project.yml
  packages.yml
  README.md
```

## Governance

- Every model has a `schema.yml` entry with description and at least one test.
- CFPB-relevant models are tagged `cfpb` so lineage and cost can be tracked per program.
- Sensitive columns are tagged `pii` and masked in non-production environments using Snowflake masking policies.
- Changes to CFPB marts require a second reviewer on pull requests.

## Extension Points

- New source: add a `stg_<source>.sql` model and a `sources:` entry in `schema.yml`.
- New reporting surface: add a mart under `models/marts/<program>/` and link it to the CFPB umbrella only if applicable.
- New test: add a singular test under `tests/` or a generic test macro under `macros/`.
