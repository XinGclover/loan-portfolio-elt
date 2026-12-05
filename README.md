# Loan Portfolio ELT

Nackademin Data Engineering · Assignment 2 – End-to-End ETL

This project turns three CSV extracts for loan accounts, balances, and transactions into a Power BI report. SSIS loads the extracts into SQL Server and orchestrates the pipeline. dbt runs in a Docker container and builds the analytical tables in SQL Server. SSAS Tabular provides the semantic model, and Power BI queries it through a live connection.

## Review and run the project

The submission ZIP includes the SSIS and SSAS source projects, the Power BI
report, and screenshots of the SSIS Control Flow, SSAS model diagram, and
Power BI dashboard.

To run the full pipeline, follow the
[setup and execution instructions on GitHub](https://github.com/XinGclover/loan-portfolio-elt#operations).

## Architecture

Solid arrows show data flow. Dashed arrows show orchestration, image retrieval, and deployment.

```mermaid
flowchart TD
    CSV["Loan Account, Balance, and Transaction CSVs"]
    SSIS["⚙️ SSIS Control Flow"]
    RAW[("SQL Server · LoanPortfolio · Landing and raw")]
    HUB["🐳 Docker Hub · cloverxin/loan-portfolio-dbt:1.0"]
    DBT["🐳 Docker container · 🛠️ dbt build"]
    MARTS[("SQL Server · LoanPortfolio · Reporting marts")]
    SSAS["🧊 SSAS Tabular · LoanPortfolioTabular"]
    PBI["Power BI report"]

    CSV -->|SSIS loads and publishes| RAW
    RAW -->|dbt reads raw tables| DBT
    DBT -->|writes dimensions and facts| MARTS
    MARTS -->|SSAS reads during processing| SSAS
    SSAS -->|serves live queries| PBI

    SSIS -.->|creates database and runs raw load| RAW
    SSIS -.->|grants dbt access, then starts Docker| DBT
    HUB -.->|Docker pulls image if missing locally| DBT
    SSIS -.->|deploys and processes model| SSAS
```

After the raw load succeeds, SSIS reads the dbt login name from `dbt.env`
and grants that login access to `LoanPortfolio`. The `Build dbt Models`
task then calls `docker run --pull=missing` with the dbt image and the
`build` argument.
Docker pulls the image from Docker Hub if it is missing locally, then
starts the container. `dbt build` builds the staging and mart models,
updates the snapshot, and runs data tests. See the [dbt model lineage](loan_portfolio_dbt/README.md#model-lineage)
for dependencies between models.

After `dbt build` succeeds, SSIS grants the SSAS service account read access
to the marts, deploys the Tabular model, and processes it. Power BI queries
the processed model through a live connection.

The system diagram is embedded in this README and available to anyone with access to the repository.

### Repository layout

| Path | Contents |
| --- | --- |
| `ssis/` | SSIS packages, database setup, CSV loading, and pipeline orchestration |
| `loan_portfolio_dbt/` | dbt sources, staging models, snapshot, marts, tests, and Docker configuration |
| `ssas/` | SSAS Tabular project, including `Model.bim`, relationships, and DAX measures |
| `power_bi/` | Power BI report connected to the deployed Tabular model |

## Schema Specs

| Layer | Where to inspect the schema |
| --- | --- |
| Source CSVs | Source file headers and the SSIS flat-file connection definitions |
| SQL Server landing and raw | Table creation SQL in the SSIS project |
| dbt models and reporting marts | Model SQL and schema YAML in `loan_portfolio_dbt/`. SQL Server exposes the resulting column types and nullability after a build. |
| SSAS output | Tables, columns, and relationships in the Tabular project, including `Model.bim` |

A consolidated field-level reference for input and output types and nullability is still pending. dbt data tests describe data expectations and can be checked alongside the physical SQL Server schema.

## Lineage

### dbt data lineage

![dbt model lineage](docs/images/dbt-lineage.png)

The dbt lineage graph shows the dependencies between raw sources, staging models, the loan account snapshot, and the reporting marts. `snap_loan_account` captures changes observed across snapshot runs, and `dim_loan_account` exposes those recorded account versions in the analytical layer.

See the [dbt project README](loan_portfolio_dbt/README.md#model-lineage) for model details and instructions for opening the interactive lineage graph.

### Example field trace

The source is the loan balance CSV. SSIS publishes its rows to the raw balance table. dbt stages the balances and builds `fact_loan_balance`. In SSAS, `fact_loan_balance.balance_date_key` links to `dim_date.date_key`. The Power BI closing balance visual uses the model's date hierarchy and closing balance measure. The dbt graph shows model-level dependencies. For individual column mappings, inspect the SSIS load definitions, dbt model SQL, and Tabular model.

## Business Logic

### SSAS Tabular model

The deployed `LoanPortfolioTabular` model reads four dbt marts.

| Table | Role |
| --- | --- |
| `dim_date` | Shared date dimension with a Calendar hierarchy from year to date |
| `dim_loan_account` | Loan account dimension with historical account versions |
| `fact_loan_balance` | Loan balances by reporting date |
| `fact_loan_transaction` | Individual loan transactions |

The balance fact joins to the date dimension through `fact_loan_balance.balance_date_key` and `dim_date.date_key`. The model exposes DAX measures for transaction amount, transaction count, and closing loan balance in SEK. Closing balance uses the last available balance date in the selected period.

### Power BI report

![Loan Portfolio Power BI report](docs/images/power-bi-report.png)

The report uses a live connection to `LoanPortfolioTabular`. It shows closing loan balances over time, positive and negative transaction amounts, and transaction counts. The Calendar hierarchy supports analysis by year, quarter, month, and date.

On another machine, the report viewer needs access to the target SSAS instance and permission to query the deployed model.

### Review status

The dbt project contains the transformation SQL, and the Tabular project contains the DAX measure definitions. Formal domain-owner sign-off is not recorded here.

## Operations

### Prerequisites

- Windows with SQL Server Database Engine and a SQL Server Analysis Services instance running in Tabular mode.
- Visual Studio with the Integration Services Projects extension to open and run the SSIS package. The Analysis Services Projects extension is needed to edit or build the Tabular project.
- Docker Desktop running Linux containers. The published dbt image uses `linux/amd64`.
- Analysis Services Deployment Utility (`Microsoft.AnalysisServices.Deployment.exe`) and the SSAS project’s deployment files.
- Power BI Desktop to open the report and SSMS to verify the SQL Server and SSAS results.
- The three CSV extracts in a folder accessible to SQL Server.

### Configure the environment

#### SQL Server and Windows accounts

Enable TCP/IP for SQL Server and verify that it listens on the port in the dbt configuration. This project uses port `1433`. If SQL Server and Docker Desktop run on the same Windows machine, set `LOAN_DBT_HOST=host.docker.internal` in `dbt.env`. If SQL Server runs elsewhere, use an address reachable from the container.

Check the service identities in Windows Services (`services.msc`) under **Properties → Log On**, or in the **Log On As** column.

| Identity | Required access |
| --- | --- |
| **SSIS execution account** | Runs the package from Visual Studio or the chosen runtime. It needs access to Docker, the local `dbt.env`, and the SSAS deployment files. The identities used by its connection managers need permission to perform the configured SQL setup, permission changes, SSAS deployment, and processing. |
| **SQL Server Database Engine service account** | Check this service’s **Log On As** when troubleshooting CSV access. `BULK INSERT` reads files from the Database Engine side. The effective Windows identity depends on the authentication used by the load connection and needs read access to the CSV folder. |
| **dbt SQL login** | Create a SQL Server login on the target Database Engine instance before running the package. Set `LOAN_DBT_USER` in `dbt.env` to that login name. After creating `LoanPortfolio`, SSIS maps the login to a database user and grants the permissions required by dbt. |
| **SSAS data source identity** | Needs `SELECT` on the dbt objects used by the Tabular model. With service-account impersonation, use the SSAS service’s actual **Log On As** identity. This project used `NT SERVICE\MSSQLServerOLAPService` for its local default instance. |

`Grant SSAS Read Access` runs after dbt succeeds. It maps the configured SSAS identity to a SQL Server login and database user as needed, then grants `SELECT` on the `dbt` schema. On another machine, check that the task uses the identity configured for that SSAS instance.

#### Docker and dbt

Create a local `dbt.env` file with the following settings.

```dotenv
LOAN_DBT_HOST=host.docker.internal
LOAN_DBT_USER=replace_me
LOAN_DBT_PASSWORD=replace_me
```

Use `host.docker.internal` when Docker Desktop and SQL Server run on the same Windows machine. If SQL Server runs elsewhere, use its hostname or IP address as seen from the container.

Replace both `replace_me` values with the SQL Server login name and password.
Use the format `LOAN_DBT_USER=your_login` for the user entry. SSIS reads
that entry for database setup, and Docker receives the same file when it runs
dbt. Keep `dbt.env` outside version control.

In `ELT.dtsx` under **Parameters**, set `DbtEnvFile` to the full path of your local `dbt.env`. To find the path for `DockerExecutable`, run this in PowerShell.

```powershell
(Get-Command docker.exe).Source
```

To troubleshoot the container connection after the package has created
`LoanPortfolio` and granted dbt access, run the following command using
the same path you entered in `DbtEnvFile`.

```powershell
docker run --pull=missing --rm --env-file "C:\LoanPortfolio\dbt.env" cloverxin/loan-portfolio-dbt:1.0 debug
```

The example runs `dbt debug` to check the connection. The SSIS package uses the same image and environment file to run `dbt build` after the raw load and dbt access setup succeed.

#### SSAS deployment

Build the `LoanPortfolioTabular` project to generate `Model.asdatabase` and its companion deployment target, options, and configuration files. Keep those files together in the folder referenced by the SSIS deployment task.

Check the deployment files for the actual SSAS server, the target database `LoanPortfolioTabular`, and the SQL Server data source. Use **Do Not Process** for deployment when the following SSIS task handles processing. `Deploy SSAS Model` calls the Deployment Utility in silent mode using `/s`.

#### SSIS package parameters and variables

Open `ELT.dtsx` in Visual Studio and select the **Parameters** tab.
Update the **Value** column for each parameter to match the Windows
machine running the package. All five parameters are strings.
Enter the full paths without surrounding quotation marks.

| Parameter | Value to enter | Example |
| --- | --- | --- |
| `CsvFolder` | Folder containing the Loan Account, Loan Balance, and Loan Transaction CSV files. | `C:\LoanPortfolio\data` |
| `DbtEnvFile` | Full path to the local environment file read by `Read dbt Login` and passed to Docker. The file contains the dbt connection settings and credentials. | `C:\LoanPortfolio\dbt.env` |
| `DockerExecutable` | Full path to `docker.exe`. In PowerShell, use `(Get-Command docker.exe).Source` to find it. | `C:\Program Files\Docker\Docker\resources\bin\docker.exe` |
| `SsasDatabaseFilePath` | Full path to the built `.asdatabase` file. Keep its companion deployment files in the same folder. | `C:\LoanPortfolio\ssas-deploy\Model.asdatabase` |
| `SsasDeploymentExePath` | Full path to `Microsoft.AnalysisServices.Deployment.exe` in the local SSMS installation. | `<SSMS install folder>\Common7\IDE\Microsoft.AnalysisServices.Deployment.exe` |

Keep `dbt.env` outside version control.

Project-level parameters are stored in `Project.params`. The package-level
parameters listed above and the variables below are stored in `ELT.dtsx`.

Open `ELT.dtsx` in Visual Studio and select **SSIS → Variables** to view the
package variables. Both variables have `ELT` scope and are available to tasks
throughout the package.

| Variable | Data type | Purpose |
| --- | --- | --- |
| `User::DbtLogin` | `String` | Holds the SQL Server login name used by dbt. |
| `User::LoadingLogId` | `Int32` | Holds the ID of the current `dbo.LoadingLog` entry so the package can update that row when the raw load succeeds or fails. The design-time value is `0`. |

#### SSIS connection managers

All connection managers are defined at package scope in `ELT.dtsx`,
the project's only SSIS package. Open `ELT.dtsx` in Visual Studio
and find them in the **Connection Managers** pane at the bottom of the designer.

| Type | Connections | Setup |
| --- | --- | --- |
| Flat File | `Account Connection`, `Balance Connection`, `transaction Connection` | Set the `CsvFolder` package parameter. Each connection appends its CSV filename through an expression. |
| OLE DB | `localhost.master`, `localhost.LoanPortfolio` | Update the SQL Server instance and authentication as needed. Keep `master` and `LoanPortfolio` as the respective databases. |
| Analysis Services | `SSAS_LoanPortfoli Tabular` | Point the connection to the same SSAS Tabular instance used by `Deploy SSAS Model`. |

### Run the pipeline

1. Start SQL Server, SSAS, and Docker Desktop.
2. Open the `LoanPortfolio` solution in Visual Studio and run the full SSIS package.
3. Check that the run reaches `Process SSAS Model` successfully.
4. Open the report in `power_bi/`. If running on a different machine, point its live connection to the deployed `LoanPortfolioTabular` model on that machine’s SSAS instance.

One SSIS package run loads the source data, builds and tests the dbt models, and deploys and processes the Tabular model. The saved Power BI report queries that model when opened or refreshed.

### SSIS Control Flow

![SSIS Control Flow](docs/images/ssis-control-flow.png)

The package creates the `LoanPortfolio` database and the required tables, then starts a load log entry in `dbo.LoadingLog`. Inside `Load Raw Batch`, it clears the landing tables, loads the three CSV files, and publishes the batch to `raw` after all three loads succeed.

After a successful raw load, `Mark Load Succeeded` records the result.
`Read dbt Login` reads `LOAN_DBT_USER` from the file configured in
`DbtEnvFile`. `Grant dbt Access` maps that login to a database user in
`LoanPortfolio` and grants read access to `raw`, permissions to build
objects in `dbt`, and access to the dependency metadata required by dbt.
`Build dbt Models` then runs `dbt build` in the Docker container.

If the raw load fails, the package follows `Mark Load Failed`. After dbt
succeeds, SSIS grants the SSAS data source identity read access to the
marts, deploys the model, and runs a full refresh through `Process SSAS Model`.

`dbo.LoadingLog` records the raw-load outcome. Use the SSIS execution result to confirm that dbt and SSAS also completed.

### Verify the run

| Where | What to check |
| --- | --- |
| SSIS execution output | `Read dbt Login`, `Grant dbt Access`, `Build dbt Models`, `Deploy SSAS Model`, and `Process SSAS Model` completed successfully. |
| SSMS → Database Engine | `LoanPortfolio` contains the expected raw data and dbt marts. The latest row in `dbo.LoadingLog` shows a successful raw load. |
| SSMS → Analysis Services | `LoanPortfolioTabular` is deployed and responds to a DAX query after processing. |
| Power BI Desktop | The report opens through its live connection. For a month with multiple balance dates, the closing balance matches the balance on the latest available reporting date in that month. |

### Troubleshooting

1. Identify the first failed task in the SSIS execution output.
2. For a raw load failure, check the latest `dbo.LoadingLog` entry, the CSV paths, and file access from SQL Server.
3. For an access or dbt failure, check `DbtEnvFile`, the SQL Server login named in `LOAN_DBT_USER`, and the success of `Read dbt Login` and `Grant dbt Access`. Use the Docker troubleshooting command above to check connectivity. If the connection works, inspect the first failing model or test in the dbt output.
4. For an SSAS or report failure, check the deployment target, the processing result, and the report's live connection.
5. After correcting the failure, rerun the package and follow **Verify the run** above.

## Automation

SSIS automates database setup, CSV loading, dbt access grants, the containerized dbt build and tests, and SSAS deployment and processing. The dbt lineage documentation is available through the dbt project. Automatic publication to a central data catalog or searchable knowledge base is not configured.
