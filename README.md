# Ethereum Analytics — dbt Core + Snowflake

Analytics on Ethereum mainnet activity: raw blockchain data loaded into Snowflake, modelled with dbt Core into staging and mart layers, tested, and deployed through GitHub Actions slim CI and continuous deployment.

The project follows a dbt Analytics Engineering course and extends it: a Snowflake account migration, an S3 raw-data load, CI/CD fixes, a Snowpark Python model and a Power BI reporting layer.

## Architecture

```mermaid
flowchart LR
    S3[(AWS public blockchain<br/>S3 parquet)] -->|COPY INTO| RAW[(Snowflake<br/>ETH.ETH_SCHEMA)]
    RAW --> BASE[base<br/>stg_transactions<br/>stg_token_transfers<br/>stg_contracts]
    BASE --> STG[staging<br/>stg_transactions_enriched<br/>stg_fraud]
    SEED[seed<br/>stablecoins] --> MARTS
    STG --> MARTS[marts<br/>analytics · fraud]
    BASE --> MARTS
    MARTS --> REP[reporting<br/>dim_date · dim_stablecoin]
    REP --> PBI[Power BI]
    MARTS --> PBI
```

| Layer | Models | Notes |
|---|---|---|
| Sources | `transactions`, `token_transfers`, `contracts` | ~175M rows for November 2026, loaded from `s3://aws-public-blockchain/v1.0/eth/` |
| Base | `stg_transactions` (incremental, merge), `stg_token_transfers`, `stg_contracts` | Light renaming and typing |
| Staging | `stg_transactions_enriched` (incremental, append), `stg_fraud` | Transaction categories, token transfer counts |
| Marts / analytics | `eth_activity_per_day`, `stablecoin_activity_per_day` (v1, v2), `fiat_backed_activity_per_day`, `token_activity_per_day`, `python_model` | Daily facts; v1 is contract-enforced; `python_model` flags French holidays in Snowpark |
| Marts / fraud | `confirmed_frauds` | Private access within the `fraud_risk` group |
| Marts / reporting | `dim_date`, `dim_stablecoin` | Star-schema dimensions for Power BI |

## dbt features used

- **Materializations:** views, tables, incremental (`merge`, `append`, `on_schema_change`), Python models on Snowpark
- **Governance:** model contracts, model versions with deprecation dates, groups and access levels, grants and post-hooks
- **Reuse:** macros (unit conversion, `star` override through `dispatch`, latest-version view), vars, seeds, packages (`dbt_utils`, `codegen`, `audit_helper`)
- **Tests:** generic (`unique`, `not_null`), singular and custom generic data tests
- **Environments:** dev, CI (per-PR schemas `pr_<n>`) and prod targets, key-pair authentication

## CI/CD

| Workflow | Trigger | What it does |
|---|---|---|
| `dbt-ci.yml` | Pull request to `master` | Builds a manifest from `master`, `dbt clone`s impacted incremental models, then `dbt build --select state:modified+ --defer` into `pr_<n>` |
| `dbt-cd-deploy.yml` | Push to `master` | Seeds and builds the prod target |
| `cleanup.yml` | Daily 02:00 UTC | Drops stale `pr_<n>` schemas from the CI database |

## Run locally

```bash
python -m venv venv && venv\Scripts\activate
pip install dbt-core==1.9.4 dbt-snowflake==1.9.4
dbt deps
dbt debug            # profile in ~/.dbt/profiles.yml, key-pair auth
dbt seed && dbt build
```

Raw tables are created once in Snowsight with `INFER_SCHEMA` + `COPY INTO ... MATCH_BY_COLUMN_NAME` from the public S3 bucket.
