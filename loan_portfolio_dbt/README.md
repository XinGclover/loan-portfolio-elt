# Loan Portfolio dbt

This dbt Core project transforms raw loan account, customer, and payment data in SQL Server into a star schema for loan portfolio analysis.

## Models

| Layer | Model | Purpose |
| --- | --- | --- |
| Staging | `stg_loan_account`, `stg_loan_customer`, `stg_loan_payment` | Clean and standardize the three raw sources. |
| Snapshot | `snap_loan_account` | Track observed changes to selected loan account attributes. |
| Dimension | `dim_loan_account` | Expose one row per observed account version, with validity dates and a flag for the current version. |
| Dimension | `dim_date` | Provide calendar attributes for date-based reporting. |
| Fact | `fact_loan_transaction` | Support analysis of loan transactions. |
| Fact | `fact_loan_balance` | Support analysis of loan balances by reporting date. |

Loan account history starts with the first snapshot run. Subsequent runs record changes observed in the source. Both fact models currently join to the current account version.

## Data quality

The project defines tests for required values, key uniqueness, and relationships between facts and dimensions. A separate test checks that each loan account has at most one current version.

## Run locally

The project uses the `dbt-sqlserver` adapter and Microsoft ODBC Driver 18 for SQL Server.

1. Configure the `loan_portfolio_dbt` profile in `~/.dbt/profiles.yml` to connect to the `LoanPortfolio` database.
2. Set the `LOAN_DBT_PASSWORD` environment variable referenced by the profile.
3. From the `loan_portfolio_dbt` directory, check the connection and run the models, snapshot, and tests.

```bash
dbt debug
dbt build
```

To rerun the data tests against the existing tables and views:

```bash
dbt test
```
