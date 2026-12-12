# Power BI report — Ethereum Activity on Snowflake

![Report overview](screenshots/overview.png)

A one-page Power BI report on the dbt marts, saved as a Power BI Project (`.pbip`, TMDL model) so the whole report is reviewable as text.

## Model

![Star schema](screenshots/model.png)

| Table | dbt model | Role |
|---|---|---|
| Date | `dim_date` | Date dimension (marked date table) |
| Stablecoin | `dim_stablecoin` | Stablecoin dimension |
| ETH Activity | `eth_activity_per_day` | Fact: daily transactions and ETH value by category |
| Stablecoin Activity | `stablecoin_activity_per_day` (v1) | Fact: daily USD transfer volume by token |

Measures: Total Transactions, ETH Transferred, Avg Daily Transactions, Contract Deployments, Stablecoin Volume.

## Data source

The `DataSource` parameter switches the source of every table:

| Value | Reads from | Use |
|---|---|---|
| `CSV` (default) | `data/*.csv`, a snapshot of the marts (November 2026) | Works offline and after the Snowflake trial ends |
| `Snowflake` | `PROD.PROD_SCHEMA_MARTS` on the account set in `SnowflakeServer` | Live data; sign in with your Snowflake user |

To open it: open `EthereumAnalytics.pbip` in Power BI Desktop, then click **Refresh**. If the repo is cloned to another folder, first set the `CsvFolder` parameter to the full path of `powerbi/data/` (Transform data → Edit parameters).
