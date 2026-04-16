# Contributing Guidelines

## Development Setup

```bash
git clone https://github.com/Snehabankapalli/fintech-data-platform
cd fintech-data-platform

pip install dbt-snowflake==1.7.0
pip install sqlfluff pytest pytest-cov

cp profiles.yml.example ~/.dbt/profiles.yml
# Edit with your Snowflake credentials
```

## Workflow

1. Fork the repository
2. Create feature branch: `git checkout -b feature/your-model`
3. Add dbt model + schema.yml tests
4. Run `dbt test` to validate
5. Commit: `git commit -m 'feat: add your-model'`
6. Open a Pull Request

## Quality Standards

```bash
# SQL lint
sqlfluff lint models/ --dialect snowflake

# dbt run + test
dbt run --select your_model
dbt test --select your_model

# Python unit tests
pytest tests/ -v
```

## dbt Model Standards

- All models need `schema.yml` with `not_null` + `unique` on PKs
- Staging: views only
- Intermediate: materialized views
- Marts: incremental tables with merge strategy
- Custom tests for business rules

## Commit Format

`<type>: <description>` — types: `feat`, `fix`, `refactor`, `docs`, `test`

Questions? Open an issue or contact [@Snehabankapalli](https://github.com/Snehabankapalli)
